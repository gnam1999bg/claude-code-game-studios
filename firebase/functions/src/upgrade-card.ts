import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import {
  RARITY_MULTIPLIERS,
  UPGRADE_CONFIG,
  rollSuccess,
  calculatePower,
  getNextRarity,
  getPreviousRarity,
} from "./utils/rng";
import { checkRateLimit } from "./utils/rate-limiter";
import {
  requireAuth,
  validateUpgradeCardRequest,
  isToday,
} from "./utils/validators";

const db = admin.firestore();

const BASE_DAILY_LIMIT = 5;
const MAX_EXTRA_PURCHASES = 5;
const EXTRA_ATTEMPT_COST = 10; // diamonds

export const upgradeCard = onCall(async (request) => {
  const userId = requireAuth(request.auth);
  const { cardId, useProtection, useBoost } = validateUpgradeCardRequest(
    request.data
  );

  // Rate limit: 1 upgrade per 2 seconds = 30/minute
  const allowed = await checkRateLimit(userId, "upgradeCard", 30, db);
  if (!allowed) {
    throw new HttpsError("resource-exhausted", "Too many requests.", {
      code: "RATE_LIMITED",
    });
  }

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

    const userData = userSnap.data()!;
    const cardData = cardSnap.data()!;

    // Check card isn't locked
    if (cardData.isLocked) {
      throw new HttpsError("failed-precondition", "Card is locked.", {
        code: "CARD_LOCKED",
      });
    }

    // Check not already max rarity
    const currentRarity: string = cardData.rarity;
    const targetRarity = getNextRarity(currentRarity);
    if (!targetRarity) {
      throw new HttpsError(
        "failed-precondition",
        "Card is already legendary.",
        { code: "MAX_RARITY" }
      );
    }

    // Check upgrade config exists
    const config = UPGRADE_CONFIG[targetRarity];
    if (!config) {
      throw new HttpsError("internal", "Invalid upgrade path.");
    }

    // Daily limit check - reset if new day
    const resetAt = userData.dailyUpgradesResetAt as admin.firestore.Timestamp | null;
    const isNewDay = !isToday(resetAt);
    let dailyUsed: number = isNewDay ? 0 : (userData.dailyUpgradesUsed ?? 0);
    let extraBought: number = isNewDay
      ? 0
      : (userData.dailyExtraUpgradesBought ?? 0);

    let diamondCost = 0;
    if (dailyUsed >= BASE_DAILY_LIMIT + extraBought) {
      // Need to buy an extra attempt
      if (extraBought >= MAX_EXTRA_PURCHASES) {
        throw new HttpsError(
          "failed-precondition",
          "Daily upgrade limit reached.",
          { code: "DAILY_LIMIT_REACHED" }
        );
      }
      diamondCost = EXTRA_ATTEMPT_COST;
      extraBought++;
    }

    // Check funds
    const coins: number = userData.coins ?? 0;
    const diamonds: number = userData.diamonds ?? 0;
    if (coins < config.cost) {
      throw new HttpsError(
        "failed-precondition",
        `Not enough coins. Need ${config.cost}, have ${coins}.`,
        { code: "INSUFFICIENT_FUNDS" }
      );
    }
    if (diamonds < diamondCost) {
      throw new HttpsError(
        "failed-precondition",
        `Not enough diamonds. Need ${diamondCost}, have ${diamonds}.`,
        { code: "INSUFFICIENT_FUNDS" }
      );
    }

    // Validate and consume items
    let boostBonus = 0;
    const itemUpdates: Array<{
      ref: admin.firestore.DocumentReference;
      newQty: number;
    }> = [];

    if (useProtection) {
      // Find a protection item in inventory
      const protSnap = await txn.get(
        userRef
          .collection("inventory")
          .where("itemId", "==", "shield")
          .limit(1)
      );
      if (protSnap.empty) {
        throw new HttpsError(
          "failed-precondition",
          "Protection item not in inventory.",
          { code: "ITEM_NOT_FOUND" }
        );
      }
      const protDoc = protSnap.docs[0];
      const protQty: number = protDoc.data().quantity ?? 0;
      if (protQty <= 0) {
        throw new HttpsError(
          "failed-precondition",
          "No protection items remaining.",
          { code: "ITEM_NOT_FOUND" }
        );
      }
      itemUpdates.push({ ref: protDoc.ref, newQty: protQty - 1 });
    }

    if (useBoost) {
      const boostSnap = await txn.get(
        userRef
          .collection("inventory")
          .where("itemId", "==", useBoost)
          .limit(1)
      );
      if (boostSnap.empty) {
        throw new HttpsError(
          "failed-precondition",
          "Boost item not in inventory.",
          { code: "ITEM_NOT_FOUND" }
        );
      }
      const boostDoc = boostSnap.docs[0];
      const boostQty: number = boostDoc.data().quantity ?? 0;
      if (boostQty <= 0) {
        throw new HttpsError(
          "failed-precondition",
          "No boost items remaining.",
          { code: "ITEM_NOT_FOUND" }
        );
      }

      // Get the item definition to find the bonus
      const itemSnap = await txn.get(db.collection("items").doc(useBoost));
      if (itemSnap.exists) {
        const itemData = itemSnap.data()!;
        boostBonus = (itemData.effect?.bonusPercent ?? 0) / 100;
      }

      itemUpdates.push({ ref: boostDoc.ref, newQty: boostQty - 1 });
    }

    // Calculate final success rate
    const pityCounter: Record<string, number> = userData.pityCounter ?? {};
    const pityCount = pityCounter[targetRarity] ?? 0;
    const finalRate = Math.min(
      0.95,
      config.baseRate + pityCount * config.pityRate + boostBonus
    );

    // Roll RNG
    const success = rollSuccess(finalRate);

    // Prepare updates
    const userUpdate: Record<string, unknown> = {
      coins: admin.firestore.FieldValue.increment(-config.cost),
      dailyUpgradesUsed: dailyUsed + 1,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    if (isNewDay) {
      userUpdate.dailyUpgradesResetAt =
        admin.firestore.FieldValue.serverTimestamp();
      userUpdate.dailyUpgradesUsed = 1;
      userUpdate.dailyExtraUpgradesBought = extraBought;
    } else {
      userUpdate.dailyExtraUpgradesBought = extraBought;
    }

    if (diamondCost > 0) {
      userUpdate.diamonds =
        admin.firestore.FieldValue.increment(-diamondCost);
    }

    let resultData: {
      success: boolean;
      newRarity?: string;
      newPower?: number;
      downgraded?: boolean;
      protectionUsed?: boolean;
    };

    if (success) {
      // Upgrade rarity, recalculate power preserving powerSeed
      const newMultiplier = RARITY_MULTIPLIERS[targetRarity] ?? 1.0;
      const { power: newPower } = calculatePower(
        // We need basePower from the template
        // Reverse-engineer: currentPower = basePower * currentMultiplier * powerSeed
        // basePower = currentPower / (currentMultiplier * powerSeed)
        // Actually, we should fetch the template. But we can compute basePower.
        cardData.power /
          ((RARITY_MULTIPLIERS[currentRarity] ?? 1.0) * cardData.powerSeed),
        newMultiplier,
        cardData.powerSeed
      );

      txn.update(cardRef, {
        rarity: targetRarity,
        power: newPower,
      });

      // Reset pity for this tier
      userUpdate[`pityCounter.${targetRarity}`] = 0;

      resultData = {
        success: true,
        newRarity: targetRarity,
        newPower: newPower,
      };
    } else {
      // Failure: 50/50 keep or downgrade
      const downgradeRoll = rollSuccess(0.5);
      let downgraded = false;
      let protectionUsed = false;

      if (downgradeRoll) {
        // Would downgrade
        if (useProtection) {
          // Protection prevents downgrade
          protectionUsed = true;
        } else {
          const prevRarity = getPreviousRarity(currentRarity);
          if (prevRarity) {
            const prevMultiplier = RARITY_MULTIPLIERS[prevRarity] ?? 1.0;
            const basePower =
              cardData.power /
              ((RARITY_MULTIPLIERS[currentRarity] ?? 1.0) *
                cardData.powerSeed);
            const { power: newPower } = calculatePower(
              basePower,
              prevMultiplier,
              cardData.powerSeed
            );
            txn.update(cardRef, {
              rarity: prevRarity,
              power: newPower,
            });
            downgraded = true;
          }
        }
      }

      // Increment pity counter
      userUpdate[`pityCounter.${targetRarity}`] = pityCount + 1;

      resultData = {
        success: false,
        downgraded,
        protectionUsed,
        newRarity: downgraded
          ? getPreviousRarity(currentRarity) ?? currentRarity
          : currentRarity,
        newPower: downgraded
          ? Math.round(
              (cardData.power /
                ((RARITY_MULTIPLIERS[currentRarity] ?? 1.0) *
                  cardData.powerSeed)) *
                (RARITY_MULTIPLIERS[
                  getPreviousRarity(currentRarity) ?? currentRarity
                ] ?? 1.0) *
                cardData.powerSeed
            )
          : cardData.power,
      };
    }

    // Consume items
    for (const update of itemUpdates) {
      if (update.newQty <= 0) {
        txn.delete(update.ref);
      } else {
        txn.update(update.ref, { quantity: update.newQty });
      }
    }

    txn.update(userRef, userUpdate);

    return resultData;
  });

  return result;
});
