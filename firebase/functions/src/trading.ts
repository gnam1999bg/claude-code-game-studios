import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

/**
 * Create a trade offer between two players.
 */
export const createTradeOffer = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }

  const receiverId = data.receiverId;
  const myCardIds = data.myCardIds;
  const theirCardIds = data.theirCardIds;

  if (!receiverId || typeof receiverId !== "string") {
    throw new HttpsError("invalid-argument", "receiverId (string) is required.");
  }
  if (!Array.isArray(myCardIds) || myCardIds.length === 0) {
    throw new HttpsError("invalid-argument", "myCardIds (non-empty array) is required.");
  }
  if (!Array.isArray(theirCardIds) || theirCardIds.length === 0) {
    throw new HttpsError("invalid-argument", "theirCardIds (non-empty array) is required.");
  }
  if (receiverId === userId) {
    throw new HttpsError("invalid-argument", "Cannot trade with yourself.");
  }

  const offerId = await db.runTransaction(async (txn) => {
    const senderRef = db.collection("users").doc(userId);
    const receiverRef = db.collection("users").doc(receiverId);

    const [senderSnap, receiverSnap] = await Promise.all([
      txn.get(senderRef),
      txn.get(receiverRef),
    ]);

    if (!senderSnap.exists) {
      throw new HttpsError("not-found", "Sender not found.");
    }
    if (!receiverSnap.exists) {
      throw new HttpsError("not-found", "Receiver not found.", {
        code: "RECEIVER_NOT_FOUND",
      });
    }

    const senderData = senderSnap.data()!;
    if (senderData.isBanned) {
      throw new HttpsError("permission-denied", "Account is banned.", {
        code: "USER_BANNED",
      });
    }

    // Validate sender owns all offered cards and they are not locked
    for (const cardId of myCardIds) {
      if (typeof cardId !== "string") {
        throw new HttpsError("invalid-argument", "All card IDs must be strings.");
      }
      const cardRef = senderRef.collection("cards").doc(cardId);
      const cardSnap = await txn.get(cardRef);
      if (!cardSnap.exists) {
        throw new HttpsError("not-found", `Card ${cardId} not found in your collection.`);
      }
      const cardData = cardSnap.data()!;
      if (cardData.isLocked) {
        throw new HttpsError("failed-precondition", `Card ${cardId} is locked.`, {
          code: "CARD_LOCKED",
        });
      }
    }

    // Validate receiver owns all requested cards
    for (const cardId of theirCardIds) {
      if (typeof cardId !== "string") {
        throw new HttpsError("invalid-argument", "All card IDs must be strings.");
      }
      const cardRef = receiverRef.collection("cards").doc(cardId);
      const cardSnap = await txn.get(cardRef);
      if (!cardSnap.exists) {
        throw new HttpsError("not-found", `Requested card ${cardId} not found in receiver's collection.`);
      }
      const cardData = cardSnap.data()!;
      if (cardData.isLocked) {
        throw new HttpsError("failed-precondition", `Requested card ${cardId} is locked.`, {
          code: "CARD_LOCKED",
        });
      }
    }

    // Lock sender's cards
    for (const cardId of myCardIds) {
      const cardRef = senderRef.collection("cards").doc(cardId as string);
      txn.update(cardRef, { isLocked: true });
    }

    // Create trade offer
    const offerRef = db.collection("tradeOffers").doc();
    const expiresAt = new Date();
    expiresAt.setHours(expiresAt.getHours() + 24);

    txn.set(offerRef, {
      senderId: userId,
      senderName: senderData.displayName ?? "Unknown",
      receiverId,
      receiverName: receiverSnap.data()!.displayName ?? "Unknown",
      senderCardIds: myCardIds,
      receiverCardIds: theirCardIds,
      status: "pending",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
    });

    return offerRef.id;
  });

  return { offerId };
});

/**
 * Respond to a trade offer (accept or reject).
 */
export const respondToTrade = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const offerId = data.offerId;
  const accept = data.accept;
  if (!offerId || typeof offerId !== "string") {
    throw new HttpsError("invalid-argument", "offerId (string) is required.");
  }
  if (typeof accept !== "boolean") {
    throw new HttpsError("invalid-argument", "accept (boolean) is required.");
  }

  await db.runTransaction(async (txn) => {
    const offerRef = db.collection("tradeOffers").doc(offerId);
    const offerSnap = await txn.get(offerRef);

    if (!offerSnap.exists) {
      throw new HttpsError("not-found", "Trade offer not found.", {
        code: "OFFER_NOT_FOUND",
      });
    }

    const offer = offerSnap.data()!;

    if (offer.status !== "pending") {
      throw new HttpsError("failed-precondition", "Trade offer is no longer pending.");
    }

    if (offer.receiverId !== userId) {
      throw new HttpsError("permission-denied", "Only the receiver can respond to this trade.");
    }

    // Check expiry
    const expiresAt = offer.expiresAt?.toDate?.() ?? new Date(0);
    if (new Date() > expiresAt) {
      // Expired — unlock sender's cards and mark expired
      const senderRef = db.collection("users").doc(offer.senderId);
      for (const cardId of offer.senderCardIds) {
        txn.update(senderRef.collection("cards").doc(cardId), { isLocked: false });
      }
      txn.update(offerRef, { status: "expired" });
      throw new HttpsError("failed-precondition", "Trade offer has expired.", {
        code: "OFFER_EXPIRED",
      });
    }

    if (!accept) {
      // Reject: unlock sender's cards
      const senderRef = db.collection("users").doc(offer.senderId);
      for (const cardId of offer.senderCardIds) {
        txn.update(senderRef.collection("cards").doc(cardId), { isLocked: false });
      }
      txn.update(offerRef, { status: "rejected" });
      return;
    }

    // Accept: swap cards
    const senderRef = db.collection("users").doc(offer.senderId);
    const receiverRef = db.collection("users").doc(userId);

    // Move sender's cards to receiver
    for (const cardId of offer.senderCardIds) {
      const senderCardRef = senderRef.collection("cards").doc(cardId);
      const cardSnap = await txn.get(senderCardRef);
      if (!cardSnap.exists) {
        throw new HttpsError("internal", `Sender card ${cardId} no longer exists.`);
      }
      const cardData = cardSnap.data()!;

      txn.delete(senderCardRef);
      txn.set(receiverRef.collection("cards").doc(cardId), {
        ...cardData,
        isLocked: false,
        obtainedFrom: "trade",
        obtainedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    // Move receiver's cards to sender
    for (const cardId of offer.receiverCardIds) {
      const receiverCardRef = receiverRef.collection("cards").doc(cardId);
      const cardSnap = await txn.get(receiverCardRef);
      if (!cardSnap.exists) {
        throw new HttpsError("internal", `Receiver card ${cardId} no longer exists.`);
      }
      const cardData = cardSnap.data()!;

      txn.delete(receiverCardRef);
      txn.set(senderRef.collection("cards").doc(cardId), {
        ...cardData,
        isLocked: false,
        obtainedFrom: "trade",
        obtainedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    txn.update(offerRef, {
      status: "accepted",
      completedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});

/**
 * Cancel a trade offer (sender only).
 */
export const cancelTrade = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const offerId = data.offerId;
  if (!offerId || typeof offerId !== "string") {
    throw new HttpsError("invalid-argument", "offerId (string) is required.");
  }

  await db.runTransaction(async (txn) => {
    const offerRef = db.collection("tradeOffers").doc(offerId);
    const offerSnap = await txn.get(offerRef);

    if (!offerSnap.exists) {
      throw new HttpsError("not-found", "Trade offer not found.", {
        code: "OFFER_NOT_FOUND",
      });
    }

    const offer = offerSnap.data()!;

    if (offer.senderId !== userId) {
      throw new HttpsError("permission-denied", "Only the sender can cancel this trade.");
    }

    if (offer.status !== "pending") {
      throw new HttpsError("failed-precondition", "Trade offer is no longer pending.");
    }

    // Unlock sender's cards
    const senderRef = db.collection("users").doc(userId);
    for (const cardId of offer.senderCardIds) {
      txn.update(senderRef.collection("cards").doc(cardId), { isLocked: false });
    }

    txn.update(offerRef, { status: "cancelled" });
  });

  return { success: true };
});
