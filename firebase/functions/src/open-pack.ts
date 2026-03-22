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

const db = admin.firestore();

export const openPack = onCall(async (request) => {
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

  // Fetch all card templates in the pool
  const templatePool: Array<{
    id: string;
    name: string;
    imageUrl: string;
    baseRarity: string;
    basePower: number;
  }> = [];
  const poolIds: string[] = pack.templatePool ?? [];
  // Fetch in batches of 10 (Firestore 'in' query limit)
  for (let i = 0; i < poolIds.length; i += 10) {
    const batch = poolIds.slice(i, i + 10);
    const snap = await db
      .collection("cardTemplates")
      .where(admin.firestore.FieldPath.documentId(), "in", batch)
      .where("isActive", "==", true)
      .get();
    snap.docs.forEach((doc) => {
      const d = doc.data();
      templatePool.push({
        id: doc.id,
        name: d.name,
        imageUrl: d.imageUrl,
        baseRarity: d.baseRarity,
        basePower: d.basePower,
      });
    });
  }

  if (templatePool.length === 0) {
    throw new HttpsError(
      "internal",
      "No templates available for this pack."
    );
  }

  // Generate cards (pre-compute outside transaction for determinism)
  const cardsPerPack: number = pack.cardsPerPack;
  const dropRates: Record<string, number> = pack.dropRates;
  const generatedCards: Array<{
    cardTemplateId: string;
    name: string;
    imageUrl: string;
    rarity: string;
    power: number;
    powerSeed: number;
  }> = [];

  for (let i = 0; i < cardsPerPack; i++) {
    // Step 1: Roll rarity
    let rolledRarity = rollRarity(dropRates);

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

    // Deduct currency
    txn.update(userRef, {
      [currency]: admin.firestore.FieldValue.increment(-amount),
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

  return { cards: cardResults };
});
