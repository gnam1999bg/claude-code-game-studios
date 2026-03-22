import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

interface AchievementDef {
  id: string;
  name: string;
  description: string;
  category: "collection" | "battle" | "social" | "economy";
  target: number;
  reward: { coins?: number; diamonds?: number };
}

const ACHIEVEMENTS: AchievementDef[] = [
  { id: "packs_10", name: "Pack Opener", description: "Open 10 packs", category: "collection", target: 10, reward: { coins: 200 } },
  { id: "packs_100", name: "Pack Master", description: "Open 100 packs", category: "collection", target: 100, reward: { coins: 1000, diamonds: 20 } },
  { id: "legendary_1", name: "First Legend", description: "Own 1 legendary card", category: "collection", target: 1, reward: { coins: 500 } },
  { id: "legendary_5", name: "Legend Collector", description: "Own 5 legendary cards", category: "collection", target: 5, reward: { diamonds: 50 } },
  { id: "battle_10", name: "Fighter", description: "Win 10 battles", category: "battle", target: 10, reward: { coins: 300 } },
  { id: "battle_100", name: "Champion", description: "Win 100 battles", category: "battle", target: 100, reward: { diamonds: 100 } },
  { id: "upgrade_10", name: "Upgrader", description: "10 successful upgrades", category: "economy", target: 10, reward: { coins: 500 } },
  { id: "collection_50", name: "Collector", description: "Own 50 cards", category: "collection", target: 50, reward: { diamonds: 20 } },
  { id: "market_sell_5", name: "Merchant", description: "Sell 5 cards on market", category: "economy", target: 5, reward: { coins: 300 } },
  { id: "streak_7", name: "Dedicated", description: "7-day login streak", category: "social", target: 7, reward: { diamonds: 10 } },
  { id: "fusion_5", name: "Alchemist", description: "Fuse 5 times", category: "economy", target: 5, reward: { coins: 500 } },
  { id: "guild_join", name: "Team Player", description: "Join a guild", category: "social", target: 1, reward: { coins: 200 } },
  { id: "trade_5", name: "Trader", description: "Complete 5 trades", category: "social", target: 5, reward: { coins: 500 } },
  { id: "power_5000", name: "Powerhouse", description: "Reach 5000 total power", category: "battle", target: 5000, reward: { diamonds: 30 } },
];

/**
 * Check and update all achievement progress for a user.
 */
export const checkAchievements = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const userRef = db.collection("users").doc(userId);
  const userSnap = await userRef.get();
  if (!userSnap.exists) {
    throw new HttpsError("not-found", "User not found.");
  }
  const userData = userSnap.data()!;

  // Gather stats for progress calculation
  const cardsSnap = await userRef.collection("cards").get();
  let totalCards = 0;
  let legendaryCount = 0;
  let totalPower = 0;
  for (const doc of cardsSnap.docs) {
    const card = doc.data();
    totalCards++;
    if (card.rarity === "legendary") legendaryCount++;
    totalPower += (card.power as number) ?? 0;
  }

  const stats: Record<string, number> = {
    packs_10: userData.packsOpened ?? 0,
    packs_100: userData.packsOpened ?? 0,
    legendary_1: legendaryCount,
    legendary_5: legendaryCount,
    battle_10: userData.battleWins ?? 0,
    battle_100: userData.battleWins ?? 0,
    upgrade_10: userData.upgradeSuccesses ?? 0,
    collection_50: totalCards,
    market_sell_5: userData.marketSells ?? 0,
    streak_7: userData.dailyRewardStreak ?? 0,
    fusion_5: userData.fusionCount ?? 0,
    guild_join: userData.guildId ? 1 : 0,
    trade_5: userData.tradeCount ?? 0,
    power_5000: totalPower,
  };

  const batch = db.batch();
  let updated = 0;

  for (const achievement of ACHIEVEMENTS) {
    const achievementRef = userRef.collection("achievements").doc(achievement.id);
    const achievementSnap = await achievementRef.get();
    const progress = Math.min(stats[achievement.id] ?? 0, achievement.target);
    const completed = progress >= achievement.target;

    if (achievementSnap.exists) {
      const existing = achievementSnap.data()!;
      // Only update if progress changed
      if (existing.progress !== progress || existing.completed !== completed) {
        batch.update(achievementRef, {
          progress,
          completed,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        updated++;
      }
    } else {
      batch.set(achievementRef, {
        achievementId: achievement.id,
        progress,
        completed,
        claimedAt: null,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      updated++;
    }
  }

  if (updated > 0) {
    await batch.commit();
  }

  return { updated };
});

/**
 * Claim reward for a completed achievement.
 */
export const claimAchievementReward = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  if (!request.data || typeof request.data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const { achievementId } = request.data as Record<string, unknown>;
  if (!achievementId || typeof achievementId !== "string") {
    throw new HttpsError("invalid-argument", "achievementId (string) is required.");
  }

  // Find the achievement definition
  const achievementDef = ACHIEVEMENTS.find((a) => a.id === achievementId);
  if (!achievementDef) {
    throw new HttpsError("not-found", "Achievement not found.", {
      code: "ACHIEVEMENT_NOT_FOUND",
    });
  }

  const result = await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const achievementRef = userRef.collection("achievements").doc(achievementId);
    const achievementSnap = await txn.get(achievementRef);

    if (!achievementSnap.exists) {
      throw new HttpsError("not-found", "Achievement not started.", {
        code: "ACHIEVEMENT_NOT_FOUND",
      });
    }

    const achievementData = achievementSnap.data()!;

    if (!achievementData.completed) {
      throw new HttpsError("failed-precondition", "Achievement not completed.", {
        code: "NOT_COMPLETED",
      });
    }

    if (achievementData.claimedAt) {
      throw new HttpsError("already-exists", "Reward already claimed.", {
        code: "ALREADY_CLAIMED",
      });
    }

    // Grant reward
    const updates: Record<string, unknown> = {
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    if (achievementDef.reward.coins) {
      updates.coins = admin.firestore.FieldValue.increment(achievementDef.reward.coins);
    }
    if (achievementDef.reward.diamonds) {
      updates.diamonds = admin.firestore.FieldValue.increment(achievementDef.reward.diamonds);
    }
    txn.update(userRef, updates);

    // Mark as claimed
    txn.update(achievementRef, {
      claimedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { reward: achievementDef.reward };
  });

  return result;
});
