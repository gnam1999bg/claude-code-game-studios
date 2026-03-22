import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

const REFERRAL_REWARD_COINS = 500;
const MAX_REFERRALS = 20;

function generateReferralCode(): string {
  const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  let code = "";
  for (let i = 0; i < 6; i++) {
    code += chars.charAt(Math.floor(Math.random() * chars.length));
  }
  return code;
}

/**
 * Apply a referral code. Called by a new user during onboarding.
 */
export const applyReferral = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  if (!request.data || typeof request.data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const { referralCode } = request.data as Record<string, unknown>;
  if (!referralCode || typeof referralCode !== "string") {
    throw new HttpsError("invalid-argument", "referralCode (string) is required.");
  }

  const code = (referralCode as string).toUpperCase().trim();
  if (code.length !== 6) {
    throw new HttpsError("invalid-argument", "Referral code must be 6 characters.");
  }

  const result = await db.runTransaction(async (txn) => {
    // Check the current user hasn't already been referred
    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }
    const userData = userSnap.data()!;

    if (userData.referredBy) {
      throw new HttpsError("already-exists", "Already used a referral code.", {
        code: "ALREADY_REFERRED",
      });
    }

    // Can't refer yourself
    if (userData.referralCode === code) {
      throw new HttpsError("invalid-argument", "Cannot use your own referral code.", {
        code: "SELF_REFERRAL",
      });
    }

    // Find the referrer by code
    const referrerQuery = await db
      .collection("users")
      .where("referralCode", "==", code)
      .limit(1)
      .get();

    if (referrerQuery.empty) {
      throw new HttpsError("not-found", "Referral code not found.", {
        code: "CODE_NOT_FOUND",
      });
    }

    const referrerDoc = referrerQuery.docs[0];
    const referrerRef = referrerDoc.ref;
    const referrerData = referrerDoc.data();
    const referrerCount: number = referrerData.referralCount ?? 0;

    if (referrerCount >= MAX_REFERRALS) {
      throw new HttpsError("failed-precondition", "Referrer has reached maximum referrals.", {
        code: "MAX_REFERRALS",
      });
    }

    // Re-read referrer within transaction for consistency
    const referrerSnap = await txn.get(referrerRef);
    if (!referrerSnap.exists) {
      throw new HttpsError("not-found", "Referrer not found.");
    }

    // Reward the new user
    txn.update(userRef, {
      referredBy: referrerDoc.id,
      coins: admin.firestore.FieldValue.increment(REFERRAL_REWARD_COINS),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Reward the referrer
    txn.update(referrerRef, {
      referralCount: admin.firestore.FieldValue.increment(1),
      coins: admin.firestore.FieldValue.increment(REFERRAL_REWARD_COINS),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      referrerId: referrerDoc.id,
      reward: { coins: REFERRAL_REWARD_COINS },
    };
  });

  return result;
});

/**
 * Generate a referral code for a user if they don't have one.
 * Typically called on user creation or first visit to referral screen.
 */
export const generateUserReferralCode = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const userRef = db.collection("users").doc(userId);

  const result = await db.runTransaction(async (txn) => {
    const userSnap = await txn.get(userRef);
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }
    const userData = userSnap.data()!;

    if (userData.referralCode) {
      return { referralCode: userData.referralCode };
    }

    // Generate a unique code
    let code = generateReferralCode();
    let attempts = 0;
    while (attempts < 10) {
      const existing = await db
        .collection("users")
        .where("referralCode", "==", code)
        .limit(1)
        .get();
      if (existing.empty) break;
      code = generateReferralCode();
      attempts++;
    }

    txn.update(userRef, {
      referralCode: code,
      referralCount: userData.referralCount ?? 0,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { referralCode: code };
  });

  return result;
});
