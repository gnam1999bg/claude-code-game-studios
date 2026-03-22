import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

/**
 * Purchase a card frame with diamonds.
 */
export const purchaseFrame = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const frameId = data.frameId;
  if (!frameId || typeof frameId !== "string") {
    throw new HttpsError("invalid-argument", "frameId (string) is required.");
  }

  await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const frameRef = db.collection("cardFrames").doc(frameId);

    const [userSnap, frameSnap] = await Promise.all([
      txn.get(userRef),
      txn.get(frameRef),
    ]);

    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }

    const userData = userSnap.data()!;

    if (userData.isBanned) {
      throw new HttpsError("permission-denied", "Account is banned.", {
        code: "USER_BANNED",
      });
    }

    if (!frameSnap.exists) {
      throw new HttpsError("not-found", "Frame not found.", {
        code: "FRAME_NOT_FOUND",
      });
    }

    const frameData = frameSnap.data()!;
    const price = frameData.price as { amount: number; currency: string };

    if (!price || typeof price.amount !== "number") {
      throw new HttpsError("internal", "Frame has invalid price configuration.");
    }

    // Check if already owned
    const ownedRef = userRef.collection("ownedFrames").doc(frameId);
    const ownedSnap = await txn.get(ownedRef);

    if (ownedSnap.exists) {
      throw new HttpsError("already-exists", "You already own this frame.", {
        code: "ALREADY_OWNED",
      });
    }

    // Check currency and deduct
    const currency = price.currency ?? "diamonds";
    const currentBalance: number = userData[currency] ?? 0;

    if (currentBalance < price.amount) {
      throw new HttpsError(
        "failed-precondition",
        `Not enough ${currency}. Need ${price.amount}, have ${currentBalance}.`,
        { code: "INSUFFICIENT_FUNDS" }
      );
    }

    txn.update(userRef, {
      [currency]: admin.firestore.FieldValue.increment(-price.amount),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Add to owned frames
    txn.set(ownedRef, {
      acquiredAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});

/**
 * Apply a frame to a card.
 */
export const applyFrame = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const cardId = data.cardId;
  const frameId = data.frameId; // null to remove frame
  if (!cardId || typeof cardId !== "string") {
    throw new HttpsError("invalid-argument", "cardId (string) is required.");
  }
  if (frameId !== null && typeof frameId !== "string") {
    throw new HttpsError("invalid-argument", "frameId must be a string or null.");
  }

  await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const cardRef = userRef.collection("cards").doc(cardId);

    const cardSnap = await txn.get(cardRef);
    if (!cardSnap.exists) {
      throw new HttpsError("not-found", "Card not found.", {
        code: "CARD_NOT_FOUND",
      });
    }

    if (frameId) {
      // Verify user owns the frame
      const ownedRef = userRef.collection("ownedFrames").doc(frameId);
      const ownedSnap = await txn.get(ownedRef);

      if (!ownedSnap.exists) {
        throw new HttpsError("failed-precondition", "You do not own this frame.", {
          code: "FRAME_NOT_OWNED",
        });
      }
    }

    txn.update(cardRef, {
      frameId: frameId ?? admin.firestore.FieldValue.delete(),
    });
  });

  return { success: true };
});
