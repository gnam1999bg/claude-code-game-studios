import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

const PREMIUM_COST_DIAMONDS = 500;
const XP_PER_LEVEL = 100;
const MAX_TIER = 30;

interface TierReward {
  coins?: number;
  diamonds?: number;
  freePack?: boolean;
}

interface TierDef {
  level: number;
  freeReward: TierReward;
  premiumReward: TierReward;
}

function buildTiers(): TierDef[] {
  const tiers: TierDef[] = [];
  for (let i = 1; i <= MAX_TIER; i++) {
    const freeReward: TierReward = {};
    const premiumReward: TierReward = {};

    // Free track: coins every level, free pack every 5 levels
    freeReward.coins = 50 + i * 10;
    if (i % 5 === 0) {
      freeReward.freePack = true;
    }

    // Premium track: diamonds + bonus coins, extra rewards every 5 levels
    premiumReward.diamonds = 5 + Math.floor(i / 3);
    premiumReward.coins = 100 + i * 15;
    if (i % 5 === 0) {
      premiumReward.diamonds! += 20;
    }
    if (i === MAX_TIER) {
      premiumReward.diamonds! += 50;
    }

    tiers.push({ level: i, freeReward, premiumReward });
  }
  return tiers;
}

const TIERS = buildTiers();

/**
 * Claim a battle pass tier reward.
 */
export const claimBattlePassTier = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  if (!request.data || typeof request.data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const { tierId } = request.data as Record<string, unknown>;
  if (typeof tierId !== "number" || tierId < 1 || tierId > MAX_TIER) {
    throw new HttpsError("invalid-argument", "tierId must be a number between 1 and 30.");
  }

  const tierDef = TIERS.find((t) => t.level === tierId);
  if (!tierDef) {
    throw new HttpsError("not-found", "Tier not found.");
  }

  const result = await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }
    const userData = userSnap.data()!;

    const battlePassXp: number = userData.battlePassXp ?? 0;
    const currentLevel = Math.min(Math.floor(battlePassXp / XP_PER_LEVEL) + 1, MAX_TIER);
    const isPremium: boolean = userData.battlePassPremium ?? false;
    const tiersClaimed: number[] = userData.battlePassTiersClaimed ?? [];

    // Check level reached
    if (currentLevel < tierId) {
      throw new HttpsError("failed-precondition", `Level ${tierId} not reached. Current level: ${currentLevel}.`, {
        code: "LEVEL_NOT_REACHED",
      });
    }

    // Check not already claimed
    if (tiersClaimed.includes(tierId)) {
      throw new HttpsError("already-exists", "Tier reward already claimed.", {
        code: "ALREADY_CLAIMED",
      });
    }

    // Calculate reward (free track always, premium track if premium)
    const reward: TierReward = { ...tierDef.freeReward };
    if (isPremium) {
      reward.coins = (reward.coins ?? 0) + (tierDef.premiumReward.coins ?? 0);
      reward.diamonds = (reward.diamonds ?? 0) + (tierDef.premiumReward.diamonds ?? 0);
    }

    // Grant rewards
    const updates: Record<string, unknown> = {
      battlePassTiersClaimed: admin.firestore.FieldValue.arrayUnion(tierId),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    if (reward.coins && reward.coins > 0) {
      updates.coins = admin.firestore.FieldValue.increment(reward.coins);
    }
    if (reward.diamonds && reward.diamonds > 0) {
      updates.diamonds = admin.firestore.FieldValue.increment(reward.diamonds);
    }
    txn.update(userRef, updates);

    return { reward, isPremium };
  });

  return result;
});

/**
 * Purchase the premium battle pass.
 */
export const purchaseBattlePass = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const result = await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }
    const userData = userSnap.data()!;

    if (userData.battlePassPremium) {
      throw new HttpsError("already-exists", "Already have premium battle pass.", {
        code: "ALREADY_PREMIUM",
      });
    }

    const diamonds: number = userData.diamonds ?? 0;
    if (diamonds < PREMIUM_COST_DIAMONDS) {
      throw new HttpsError("failed-precondition", `Not enough diamonds. Need ${PREMIUM_COST_DIAMONDS}, have ${diamonds}.`, {
        code: "INSUFFICIENT_FUNDS",
      });
    }

    txn.update(userRef, {
      diamonds: admin.firestore.FieldValue.increment(-PREMIUM_COST_DIAMONDS),
      battlePassPremium: true,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true, cost: PREMIUM_COST_DIAMONDS };
  });

  return result;
});
