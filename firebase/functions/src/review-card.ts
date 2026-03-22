import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";
import { calculatePower, RARITY_MULTIPLIERS } from "./utils/rng";

const db = admin.firestore();

const VALID_RARITIES = ["common", "vip", "diamond", "legendary"];
const REFUND_DIAMONDS = 5;

export const reviewCard = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  // Validate request
  const data = request.data as Record<string, unknown>;
  const cardId = data.cardId;
  const action = data.action;

  if (!cardId || typeof cardId !== "string") {
    throw new HttpsError("invalid-argument", "cardId (string) is required.");
  }
  if (action !== "approve" && action !== "reject") {
    throw new HttpsError(
      "invalid-argument",
      'action must be "approve" or "reject".'
    );
  }

  // Check caller is admin
  const callerSnap = await db.collection("users").doc(userId).get();
  if (!callerSnap.exists || callerSnap.data()?.role !== "admin") {
    throw new HttpsError(
      "permission-denied",
      "Only admins can review cards.",
      { code: "NOT_ADMIN" }
    );
  }

  const pendingRef = db.collection("pendingCards").doc(cardId);
  const pendingSnap = await pendingRef.get();

  if (!pendingSnap.exists) {
    throw new HttpsError("not-found", "Pending card not found.", {
      code: "CARD_NOT_FOUND",
    });
  }

  const pendingData = pendingSnap.data()!;

  if (pendingData.status !== "pending") {
    throw new HttpsError(
      "failed-precondition",
      "Card has already been reviewed.",
      { code: "ALREADY_REVIEWED" }
    );
  }

  if (action === "approve") {
    const rarity = data.rarity as string | undefined;
    const power = data.power as number | undefined;

    if (!rarity || !VALID_RARITIES.includes(rarity)) {
      throw new HttpsError(
        "invalid-argument",
        "Valid rarity is required for approval."
      );
    }
    if (power == null || typeof power !== "number" || power <= 0) {
      throw new HttpsError(
        "invalid-argument",
        "Positive power value is required for approval."
      );
    }

    const creatorId: string = pendingData.creatorId;
    const multiplier = RARITY_MULTIPLIERS[rarity] ?? 1.0;
    const basePower = power / multiplier;
    const powerSeed = 1.0;
    const { power: finalPower } = calculatePower(basePower, multiplier, powerSeed);

    await db.runTransaction(async (txn) => {
      // Create card template
      const templateRef = db.collection("cardTemplates").doc();
      txn.set(templateRef, {
        name: pendingData.name,
        description: pendingData.description,
        imageUrl: pendingData.imageUrl,
        baseRarity: rarity,
        basePower: basePower,
        category: "community",
        isActive: true,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Create card in creator's collection
      const cardRef = db
        .collection("users")
        .doc(creatorId)
        .collection("cards")
        .doc();
      txn.set(cardRef, {
        cardTemplateId: templateRef.id,
        rarity: rarity,
        power: finalPower,
        powerSeed: powerSeed,
        obtainedFrom: "created",
        obtainedAt: admin.firestore.FieldValue.serverTimestamp(),
        isLocked: false,
      });

      // Update pending card
      txn.update(pendingRef, {
        status: "approved",
        rarity: rarity,
        power: finalPower,
        reviewedBy: userId,
        reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    });

    return { success: true, action: "approved", cardId };
  } else {
    // Reject
    const reason = data.reason as string | undefined;
    if (!reason || typeof reason !== "string" || reason.trim().length === 0) {
      throw new HttpsError(
        "invalid-argument",
        "Rejection reason is required."
      );
    }

    const creatorId: string = pendingData.creatorId;

    await db.runTransaction(async (txn) => {
      // Update pending card
      txn.update(pendingRef, {
        status: "rejected",
        rejectionReason: reason.trim(),
        reviewedBy: userId,
        reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Refund half the diamonds
      const creatorRef = db.collection("users").doc(creatorId);
      txn.update(creatorRef, {
        diamonds: admin.firestore.FieldValue.increment(REFUND_DIAMONDS),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    });

    return { success: true, action: "rejected", cardId };
  }
});
