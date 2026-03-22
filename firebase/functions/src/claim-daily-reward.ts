import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth, isToday, isYesterday } from "./utils/validators";

const db = admin.firestore();

interface DailyReward {
  coins: number;
  diamonds?: number;
  items?: Array<{ itemId: string; name: string; quantity: number }>;
}

const STREAK_REWARDS: Record<number, DailyReward> = {
  1: { coins: 100 },
  2: { coins: 150 },
  3: { coins: 200, items: [{ itemId: "lucky_charm", name: "Lucky Charm", quantity: 1 }] },
  4: { coins: 300 },
  5: { coins: 500 },
  6: { coins: 500, items: [{ itemId: "shield", name: "Shield", quantity: 1 }] },
  7: { coins: 1000, diamonds: 5 },
};

export const claimDailyReward = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const result = await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);

    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }

    const userData = userSnap.data()!;
    const lastClaimed = userData.dailyRewardLastClaimed as admin.firestore.Timestamp | null;

    // Check if already claimed today
    if (isToday(lastClaimed)) {
      throw new HttpsError(
        "failed-precondition",
        "Daily reward already claimed today.",
        { code: "ALREADY_CLAIMED" }
      );
    }

    // Calculate streak
    let streak: number;
    if (isYesterday(lastClaimed)) {
      // Consecutive day - increment streak (cycle after 7)
      streak = ((userData.dailyRewardStreak ?? 0) % 7) + 1;
    } else {
      // Missed a day or first claim - reset to 1
      streak = 1;
    }

    // Get rewards for this streak day
    const reward = STREAK_REWARDS[streak] ?? STREAK_REWARDS[1]!;

    // Apply rewards
    const userUpdate: Record<string, unknown> = {
      coins: admin.firestore.FieldValue.increment(reward.coins),
      dailyRewardLastClaimed: admin.firestore.FieldValue.serverTimestamp(),
      dailyRewardStreak: streak,
      // Reset daily upgrade counters
      dailyUpgradesUsed: 0,
      dailyExtraUpgradesBought: 0,
      dailyUpgradesResetAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    if (reward.diamonds) {
      userUpdate.diamonds = admin.firestore.FieldValue.increment(
        reward.diamonds
      );
    }

    txn.update(userRef, userUpdate);

    // Grant items to inventory
    if (reward.items) {
      for (const item of reward.items) {
        const invRef = userRef.collection("inventory").doc(item.itemId);
        const invSnap = await txn.get(invRef);
        if (invSnap.exists) {
          txn.update(invRef, {
            quantity: admin.firestore.FieldValue.increment(item.quantity),
          });
        } else {
          txn.set(invRef, {
            itemId: item.itemId,
            quantity: item.quantity,
            acquiredAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        }
      }
    }

    // Build response
    const responseRewards: {
      coins?: number;
      diamonds?: number;
      items?: Array<{ name: string; quantity: number }>;
    } = { coins: reward.coins };
    if (reward.diamonds) {
      responseRewards.diamonds = reward.diamonds;
    }
    if (reward.items) {
      responseRewards.items = reward.items.map((i) => ({
        name: i.name,
        quantity: i.quantity,
      }));
    }

    return { day: streak, rewards: responseRewards };
  });

  return result;
});
