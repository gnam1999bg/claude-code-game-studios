import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import {
  rollRarity,
  calculatePower,
  RARITY_MULTIPLIERS,
  rarityIndex,
  RARITY_ORDER,
} from "./utils/rng";
import { checkRateLimit } from "./utils/rate-limiter";
import { requireAuth, validateOpenPackRequest } from "./utils/validators";
import { getCachedTemplates } from "./utils/cache";

const db = admin.firestore();

export const openPack = onCall({ minInstances: 1 }, async (request) => {
  const userId = requireAuth(request.auth);
  const { packId } = validateOpenPackRequest(request.data);

  // Rate limit: 20 packs/minute
  const allowed = await checkRateLimit(userId, "openPack", 20, db);
  if (!allowed) {
    throw new HttpsError("resource-exhausted", "Too many requests.", {
      code: "RATE_LIMITED",
    });
  }

  // Fetch pack config
  const packSnap = await db.collection("packs").doc(packId).get();
  if (!packSnap.exists) {
    throw new HttpsError("not-found", "Pack not found.", {
      code: "PACK_NOT_AVAILABLE",
    });
  }
  const pack = packSnap.data()!;

  // Validate pack availability
  if (!pack.isActive) {
    throw new HttpsError("failed-precondition", "Pack is not available.", {
      code: "PACK_NOT_AVAILABLE",
    });
  }
  const now = admin.firestore.Timestamp.now();
  if (pack.availableFrom && now.toMillis() < pack.availableFrom.toMillis()) {
    throw new HttpsError("failed-precondition", "Pack is not yet available.", {
      code: "PACK_NOT_AVAILABLE",
    });
  }
  if (pack.availableUntil && now.toMillis() > pack.availableUntil.toMillis()) {
    throw new HttpsError("failed-precondition", "Pack has expired.", {
      code: "PACK_NOT_AVAILABLE",
    });
  }

  // Fetch all card templates from cache, then filter by pool
  const allTemplates = await getCachedTemplates(db);
  const poolIds: Set<string> = new Set(pack.templatePool ?? []);
  const templatePool = poolIds.size > 0
    ? allTemplates.filter((t) => poolIds.has(t.id))
    : allTemplates;

  if (templatePool.length === 0) {
    throw new HttpsError(
      "internal",
      "No templates available for this pack."
    );
  }

  // Fetch user's pack pity counter for legendary rate boosting
  const userRef = db.collection("users").doc(userId);
  const userPitySnap = await userRef.get();
  const currentPityCounter: number =
    (userPitySnap.data()?.packPityCounter as number) ?? 0;

  // Generate cards (pre-compute outside transaction for determinism)
  const cardsPerPack: number = pack.cardsPerPack;
  const dropRates: Record<string, number> = { ...pack.dropRates };
  const generatedCards: Array<{
    cardTemplateId: string;
    name: string;
    imageUrl: string;
    rarity: string;
    power: number;
    powerSeed: number;
  }> = [];

  // Apply pity system: at 90+ packs, boost legendary rate by 5% per pack over 90
  const pityThreshold = 90;
  const pityGuarantee = 100;
  let forceLegendary = false;

  if (currentPityCounter >= pityGuarantee) {
    forceLegendary = true;
  } else if (currentPityCounter >= pityThreshold) {
    const pityBoost = (currentPityCounter - pityThreshold) * 0.05;
    dropRates["legendary"] = (dropRates["legendary"] ?? 0.01) + pityBoost;
    // Reduce common rate to compensate
    dropRates["common"] = Math.max(
      0,
      (dropRates["common"] ?? 0.7) - pityBoost
    );
  }

  for (let i = 0; i < cardsPerPack; i++) {
    // Step 1: Roll rarity (force legendary on first card if pity guarantee)
    let rolledRarity: string;
    if (forceLegendary && i === 0) {
      rolledRarity = "legendary";
    } else {
      rolledRarity = rollRarity(dropRates);
    }

    // Step 2: Filter templates where baseRarity <= rolledRarity
    let eligible = templatePool.filter(
      (t) => rarityIndex(t.baseRarity) <= rarityIndex(rolledRarity)
    );

    // Step 3: If no templates match, downgrade to next available rarity
    if (eligible.length === 0) {
      for (let r = rarityIndex(rolledRarity) - 1; r >= 0; r--) {
        eligible = templatePool.filter(
          (t) => rarityIndex(t.baseRarity) <= rarityIndex(RARITY_ORDER[r])
        );
        if (eligible.length > 0) {
          rolledRarity = RARITY_ORDER[r];
          break;
        }
      }
    }

    // If still nothing, use common with any template
    if (eligible.length === 0) {
      eligible = templatePool;
      rolledRarity = "common";
    }

    // Step 4: Random select
    const template = eligible[Math.floor(Math.random() * eligible.length)];

    // Step 5: Calculate power
    const multiplier = RARITY_MULTIPLIERS[rolledRarity] ?? 1.0;
    const { power, powerSeed } = calculatePower(template.basePower, multiplier);

    generatedCards.push({
      cardTemplateId: template.id,
      name: template.name,
      imageUrl: template.imageUrl,
      rarity: rolledRarity,
      power,
      powerSeed,
    });
  }

  // Atomic transaction: deduct currency + write cards
  const currency: string = pack.price.currency;
  const amount: number = pack.price.amount;
  const obtainedFrom = `pack_${pack.type}`;

  const cardResults = await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }
    const userData = userSnap.data()!;

    // Check funds
    const balance: number = userData[currency] ?? 0;
    if (balance < amount) {
      throw new HttpsError(
        "failed-precondition",
        `Not enough ${currency}. Need ${amount}, have ${balance}.`,
        { code: "INSUFFICIENT_FUNDS" }
      );
    }

    // Check if any generated card is legendary
    const gotLegendary = generatedCards.some((c) => c.rarity === "legendary");

    // Deduct currency and update pity counter
    txn.update(userRef, {
      [currency]: admin.firestore.FieldValue.increment(-amount),
      // Reset pity counter on legendary drop, otherwise increment
      packPityCounter: gotLegendary
        ? 0
        : admin.firestore.FieldValue.increment(1),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Write cards
    const results: Array<{
      cardId: string;
      cardTemplateId: string;
      name: string;
      imageUrl: string;
      rarity: string;
      power: number;
    }> = [];

    for (const card of generatedCards) {
      const cardRef = userRef.collection("cards").doc();
      txn.set(cardRef, {
        cardTemplateId: card.cardTemplateId,
        rarity: card.rarity,
        power: card.power,
        powerSeed: card.powerSeed,
        obtainedFrom,
        obtainedAt: admin.firestore.FieldValue.serverTimestamp(),
        isLocked: false,
      });
      results.push({
        cardId: cardRef.id,
        cardTemplateId: card.cardTemplateId,
        name: card.name,
        imageUrl: card.imageUrl,
        rarity: card.rarity,
        power: card.power,
      });
    }

    return results;
  });

  // Return pity counter info for UI
  const gotLegendary = generatedCards.some((c) => c.rarity === "legendary");
  const newPityCounter = gotLegendary ? 0 : currentPityCounter + 1;

  return { cards: cardResults, packPityCounter: newPityCounter };
});
