import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

/**
 * Send a push notification to a specific user via FCM.
 */
async function sendNotification(
  userId: string,
  title: string,
  body: string,
  data?: Record<string, string>
): Promise<number> {
  // Fetch all FCM tokens for the user
  const tokensSnap = await db
    .collection("users")
    .doc(userId)
    .collection("fcmTokens")
    .get();

  if (tokensSnap.empty) return 0;

  const tokens = tokensSnap.docs.map((doc) => doc.data().token as string);
  const invalidTokenIds: string[] = [];

  const message: admin.messaging.MulticastMessage = {
    tokens,
    notification: { title, body },
    data: data ?? {},
  };

  const response = await admin.messaging().sendEachForMulticast(message);

  // Clean up invalid tokens
  response.responses.forEach((resp, idx) => {
    if (
      !resp.success &&
      (resp.error?.code === "messaging/invalid-registration-token" ||
        resp.error?.code === "messaging/registration-token-not-registered")
    ) {
      invalidTokenIds.push(tokensSnap.docs[idx].id);
    }
  });

  // Delete invalid tokens
  const batch = db.batch();
  for (const tokenId of invalidTokenIds) {
    batch.delete(
      db.collection("users").doc(userId).collection("fcmTokens").doc(tokenId)
    );
  }
  if (invalidTokenIds.length > 0) {
    await batch.commit();
  }

  return response.successCount;
}

/**
 * Register an FCM token for the current user.
 */
export const registerFcmToken = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  if (!request.data || typeof request.data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const { token } = request.data as Record<string, unknown>;
  if (!token || typeof token !== "string") {
    throw new HttpsError("invalid-argument", "token (string) is required.");
  }

  // Check if token already exists
  const existingSnap = await db
    .collection("users")
    .doc(userId)
    .collection("fcmTokens")
    .where("token", "==", token)
    .limit(1)
    .get();

  if (existingSnap.empty) {
    await db.collection("users").doc(userId).collection("fcmTokens").add({
      token,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  } else {
    // Update timestamp to keep token fresh
    await existingSnap.docs[0].ref.update({
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  return { registered: true };
});

/**
 * Update notification preferences for the current user.
 */
export const updateNotificationSettings = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  if (!request.data || typeof request.data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const settings = request.data as Record<string, unknown>;

  const validKeys = [
    "cardSold",
    "tradeOffer",
    "eventStart",
    "weeklyLeaderboard",
    "dailyReminder",
  ];

  const updates: Record<string, boolean> = {};
  for (const key of validKeys) {
    if (typeof settings[key] === "boolean") {
      updates[`notificationSettings.${key}`] = settings[key] as boolean;
    }
  }

  if (Object.keys(updates).length === 0) {
    throw new HttpsError("invalid-argument", "No valid settings provided.");
  }

  await db.collection("users").doc(userId).update({
    ...updates,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { updated: true };
});

/**
 * Send notification when a card is sold on the marketplace.
 */
export async function notifyCardSold(
  sellerId: string,
  cardName: string,
  price: number
): Promise<void> {
  // Check user notification preferences
  const userSnap = await db.collection("users").doc(sellerId).get();
  const prefs = (userSnap.data()?.notificationSettings as Record<string, boolean>) ?? {};
  if (prefs.cardSold === false) return;

  await sendNotification(
    sellerId,
    "Card Sold!",
    `Your ${cardName} sold for ${price} coins!`,
    { type: "card_sold" }
  );
}

/**
 * Send notification for a trade offer.
 */
export async function notifyTradeOffer(
  receiverId: string,
  senderName: string
): Promise<void> {
  const userSnap = await db.collection("users").doc(receiverId).get();
  const prefs = (userSnap.data()?.notificationSettings as Record<string, boolean>) ?? {};
  if (prefs.tradeOffer === false) return;

  await sendNotification(
    receiverId,
    "Trade Offer",
    `${senderName} wants to trade with you!`,
    { type: "trade_offer" }
  );
}

/**
 * Send notification when an event starts.
 */
export async function notifyEventStart(
  eventName: string
): Promise<void> {
  // Send to all users who have event notifications enabled
  const usersSnap = await db.collection("users").limit(500).get();

  for (const userDoc of usersSnap.docs) {
    const prefs = (userDoc.data().notificationSettings as Record<string, boolean>) ?? {};
    if (prefs.eventStart === false) continue;

    await sendNotification(
      userDoc.id,
      "New Event!",
      `${eventName} starts now!`,
      { type: "event_start" }
    );
  }
}

/**
 * Scheduled daily reminder for unclaimed daily rewards.
 * Runs every day at 18:00 UTC.
 */
export const scheduleDailyReminder = onSchedule(
  { schedule: "0 18 * * *", timeZone: "UTC" },
  async () => {
    const now = new Date();
    const todayStart = new Date(
      now.getFullYear(),
      now.getMonth(),
      now.getDate()
    );

    // Find users who haven't claimed today
    const usersSnap = await db
      .collection("users")
      .where("dailyRewardLastClaimed", "<", todayStart)
      .limit(500)
      .get();

    for (const userDoc of usersSnap.docs) {
      const prefs = (userDoc.data().notificationSettings as Record<string, boolean>) ?? {};
      if (prefs.dailyReminder === false) continue;

      await sendNotification(
        userDoc.id,
        "Daily Reward",
        "Your daily reward is waiting!",
        { type: "daily_reminder" }
      );
    }
  }
);
