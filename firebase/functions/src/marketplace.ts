import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

/**
 * List a card for sale on the marketplace.
 */
export const listCard = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const cardId = data.cardId;
  const price = data.price;
  if (!cardId || typeof cardId !== "string") {
    throw new HttpsError("invalid-argument", "cardId (string) is required.");
  }
  if (typeof price !== "number" || price < 10 || price > 1000000) {
    throw new HttpsError(
      "invalid-argument",
      "price must be a number between 10 and 1,000,000.",
      { code: "INVALID_PRICE" }
    );
  }

  const listingId = await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const cardRef = userRef.collection("cards").doc(cardId);

    const [userSnap, cardSnap] = await Promise.all([
      txn.get(userRef),
      txn.get(cardRef),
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

    // Look up card template for denormalized fields
    const templateRef = db.collection("cardTemplates").doc(cardData.cardTemplateId);
    const templateSnap = await txn.get(templateRef);
    const templateData = templateSnap.exists ? templateSnap.data()! : {};

    // Lock the card
    txn.update(cardRef, { isLocked: true });

    // Calculate fee: 5% of price, minimum 10
    const fee = Math.max(Math.round(price * 0.05), 10);

    // Create marketplace listing
    const listingRef = db.collection("marketplace").doc();
    txn.set(listingRef, {
      cardId,
      cardTemplateId: cardData.cardTemplateId,
      cardName: templateData.name ?? "Unknown",
      cardRarity: cardData.rarity,
      cardPower: cardData.power,
      cardImageUrl: templateData.imageUrl ?? "",
      sellerId: userId,
      sellerName: userData.displayName ?? "Unknown",
      price,
      fee,
      status: "active",
      listedAt: admin.firestore.FieldValue.serverTimestamp(),
      soldAt: null,
      buyerId: null,
    });

    return listingRef.id;
  });

  return { listingId };
});

/**
 * Buy a card from the marketplace.
 */
export const buyCard = onCall(async (request) => {
  const buyerId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const listingId = data.listingId;
  if (!listingId || typeof listingId !== "string") {
    throw new HttpsError("invalid-argument", "listingId (string) is required.");
  }

  const result = await db.runTransaction(async (txn) => {
    const listingRef = db.collection("marketplace").doc(listingId);
    const listingSnap = await txn.get(listingRef);

    if (!listingSnap.exists) {
      throw new HttpsError("not-found", "Listing not found.", {
        code: "LISTING_NOT_FOUND",
      });
    }

    const listing = listingSnap.data()!;

    if (listing.status !== "active") {
      throw new HttpsError("failed-precondition", "Listing is no longer active.", {
        code: "LISTING_NOT_FOUND",
      });
    }

    if (listing.sellerId === buyerId) {
      throw new HttpsError("failed-precondition", "Cannot buy your own card.", {
        code: "CANNOT_BUY_OWN",
      });
    }

    const buyerRef = db.collection("users").doc(buyerId);
    const sellerRef = db.collection("users").doc(listing.sellerId);

    const [buyerSnap, sellerSnap] = await Promise.all([
      txn.get(buyerRef),
      txn.get(sellerRef),
    ]);

    if (!buyerSnap.exists) {
      throw new HttpsError("not-found", "Buyer not found.");
    }

    const buyerData = buyerSnap.data()!;

    if (buyerData.isBanned) {
      throw new HttpsError("permission-denied", "Account is banned.", {
        code: "USER_BANNED",
      });
    }

    const buyerCoins: number = buyerData.coins ?? 0;
    const price: number = listing.price;
    const fee: number = listing.fee;

    if (buyerCoins < price) {
      throw new HttpsError(
        "failed-precondition",
        `Not enough coins. Need ${price}, have ${buyerCoins}.`,
        { code: "INSUFFICIENT_FUNDS" }
      );
    }

    // Deduct coins from buyer
    txn.update(buyerRef, {
      coins: admin.firestore.FieldValue.increment(-price),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Add coins to seller (price minus fee)
    const sellerReceives = price - fee;
    if (sellerSnap.exists) {
      txn.update(sellerRef, {
        coins: admin.firestore.FieldValue.increment(sellerReceives),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    // Transfer card: delete from seller, create in buyer's collection
    const sellerCardRef = sellerRef.collection("cards").doc(listing.cardId);
    const sellerCardSnap = await txn.get(sellerCardRef);

    if (!sellerCardSnap.exists) {
      throw new HttpsError("internal", "Card no longer exists in seller's collection.");
    }

    const cardData = sellerCardSnap.data()!;

    // Delete from seller
    txn.delete(sellerCardRef);

    // Create in buyer's collection
    const buyerCardRef = buyerRef.collection("cards").doc(listing.cardId);
    txn.set(buyerCardRef, {
      ...cardData,
      isLocked: false,
      obtainedFrom: "marketplace",
      obtainedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Update listing
    txn.update(listingRef, {
      status: "sold",
      soldAt: admin.firestore.FieldValue.serverTimestamp(),
      buyerId,
    });

    return { cardId: listing.cardId, pricePaid: price };
  });

  return result;
});

/**
 * Cancel a marketplace listing.
 */
export const cancelListing = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const listingId = data.listingId;
  if (!listingId || typeof listingId !== "string") {
    throw new HttpsError("invalid-argument", "listingId (string) is required.");
  }

  await db.runTransaction(async (txn) => {
    const listingRef = db.collection("marketplace").doc(listingId);
    const listingSnap = await txn.get(listingRef);

    if (!listingSnap.exists) {
      throw new HttpsError("not-found", "Listing not found.", {
        code: "LISTING_NOT_FOUND",
      });
    }

    const listing = listingSnap.data()!;

    if (listing.status !== "active") {
      throw new HttpsError("failed-precondition", "Listing is no longer active.");
    }

    if (listing.sellerId !== userId) {
      throw new HttpsError("permission-denied", "You can only cancel your own listings.");
    }

    // Unlock the card
    const cardRef = db.collection("users").doc(userId).collection("cards").doc(listing.cardId);
    txn.update(cardRef, { isLocked: false });

    // Update listing status
    txn.update(listingRef, { status: "cancelled" });
  });

  return { success: true };
});
