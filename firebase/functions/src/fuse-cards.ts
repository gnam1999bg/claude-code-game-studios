import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import {
  RARITY_ORDER,
  RARITY_MULTIPLIERS,
  calculatePower,
  getNextRarity,
  rarityIndex,
} from "./utils/rng";
import { checkRateLimit } from "./utils/rate-limiter";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

const FUSION_COSTS: Record<string, number> = {
  common: 100,
  vip: 300,
  diamond: 1000,
};

/**
 * fuseCards — combine 3 cards of same rarity into 1 card of next rarity.
 * Request: { cardIds: [id1, id2, id3] }
 */
export const fuseCards = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  const cardIds = data.cardIds;
  if (!Array.isArray(cardIds) || cardIds.length !== 3) {
    throw new HttpsError(
      "invalid-argument",
      "cardIds must be an array of exactly 3 card IDs."
    );
  }
  for (const id of cardIds) {
    if (typeof id !== "string") {
      throw new HttpsError("invalid-argument", "Each card ID must be a string.");
    }
  }

  // Check for duplicates
  if (new Set(cardIds).size !== 3) {
    throw new HttpsError(
      "invalid-argument",
      "All 3 card IDs must be different."
    );
  }

  // Rate limit: 10 fusions per minute
  const allowed = await checkRateLimit(userId, "fuseCards", 10, db);
  if (!allowed) {
    throw new HttpsError("resource-exhausted", "Too many requests.", {
      code: "RATE_LIMITED",
    });
  }

  const result = await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }
    const userData = userSnap.data()!;

    // Fetch all 3 cards
    const cardRefs = cardIds.map((id: string) =>
      userRef.collection("cards").doc(id)
    );
    const cardSnaps = await Promise.all(cardRefs.map((ref) => txn.get(ref)));

    const cards: Array<{
      ref: admin.firestore.DocumentReference;
      data: FirebaseFirestore.DocumentData;
    }> = [];

    for (let i = 0; i < cardSnaps.length; i++) {
      if (!cardSnaps[i].exists) {
        throw new HttpsError("not-found", `Card ${cardIds[i]} not found.`, {
          code: "CARD_NOT_FOUND",
        });
      }
      cards.push({ ref: cardRefs[i], data: cardSnaps[i].data()! });
    }

    // Validate all same rarity
    const rarity = cards[0].data.rarity as string;
    for (const card of cards) {
      if (card.data.rarity !== rarity) {
        throw new HttpsError(
          "failed-precondition",
          "All 3 cards must be the same rarity.",
          { code: "RARITY_MISMATCH" }
        );
      }
    }

    // Validate not locked
    for (const card of cards) {
      if (card.data.isLocked) {
        throw new HttpsError("failed-precondition", "Cannot fuse locked cards.", {
          code: "CARD_LOCKED",
        });
      }
    }

    // Validate not max rarity
    const nextRarity = getNextRarity(rarity);
    if (!nextRarity) {
      throw new HttpsError(
        "failed-precondition",
        "Cannot fuse legendary cards.",
        { code: "MAX_RARITY" }
      );
    }

    // Check cost
    const cost = FUSION_COSTS[rarity];
    if (!cost) {
      throw new HttpsError("internal", "Invalid fusion path.");
    }
    const coins: number = userData.coins ?? 0;
    if (coins < cost) {
      throw new HttpsError(
        "failed-precondition",
        `Not enough coins. Need ${cost}, have ${coins}.`,
        { code: "INSUFFICIENT_FUNDS" }
      );
    }

    // Pick a random template from the fused cards' templates
    const templateIds = [...new Set(cards.map((c) => c.data.cardTemplateId as string))];
    const randomTemplateId =
      templateIds[Math.floor(Math.random() * templateIds.length)];

    // Fetch template for the new card
    const templateSnap = await txn.get(
      db.collection("cardTemplates").doc(randomTemplateId)
    );
    const templateData = templateSnap.exists ? templateSnap.data()! : null;

    // Calculate power: basePower * rarityMultiplier * average powerSeed
    const avgPowerSeed =
      cards.reduce((sum, c) => sum + ((c.data.powerSeed as number) ?? 1.0), 0) / 3;
    const basePower = templateData
      ? (templateData.basePower as number)
      : cards[0].data.power / ((RARITY_MULTIPLIERS[rarity] ?? 1.0) * ((cards[0].data.powerSeed as number) ?? 1.0));
    const newMultiplier = RARITY_MULTIPLIERS[nextRarity] ?? 1.0;
    const { power: newPower } = calculatePower(basePower, newMultiplier, avgPowerSeed);

    // Delete 3 cards
    for (const card of cards) {
      txn.delete(card.ref);
    }

    // Create new card
    const newCardRef = userRef.collection("cards").doc();
    txn.set(newCardRef, {
      cardTemplateId: randomTemplateId,
      rarity: nextRarity,
      power: newPower,
      powerSeed: avgPowerSeed,
      obtainedFrom: "fusion",
      obtainedAt: admin.firestore.FieldValue.serverTimestamp(),
      isLocked: false,
    });

    // Deduct coins
    txn.update(userRef, {
      coins: admin.firestore.FieldValue.increment(-cost),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      cardId: newCardRef.id,
      cardTemplateId: randomTemplateId,
      name: templateData?.name ?? "Unknown",
      imageUrl: templateData?.imageUrl ?? "",
      rarity: nextRarity,
      power: newPower,
    };
  });

  return result;
});
