import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { SELL_PRICES } from "./utils/rng";
import { requireAuth, validateSellCardRequest } from "./utils/validators";

const db = admin.firestore();

export const sellCard = onCall(async (request) => {
  const userId = requireAuth(request.auth);
  const { cardId } = validateSellCardRequest(request.data);

  const result = await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const cardRef = userRef.collection("cards").doc(cardId);

    const [userSnap, cardSnap] = await Promise.all([
      txn.get(userRef),
      txn.get(cardRef),
    ]);

    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }
    if (!cardSnap.exists) {
      throw new HttpsError("not-found", "Card not found.", {
        code: "CARD_NOT_FOUND",
      });
    }

    const cardData = cardSnap.data()!;

    if (cardData.isLocked) {
      throw new HttpsError("failed-precondition", "Card is locked.", {
        code: "CARD_LOCKED",
      });
    }

    const rarity: string = cardData.rarity;
    const coinsReceived = SELL_PRICES[rarity] ?? SELL_PRICES.common;

    // Delete card and add coins
    txn.delete(cardRef);
    txn.update(userRef, {
      coins: admin.firestore.FieldValue.increment(coinsReceived),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { coinsReceived };
  });

  return result;
});
