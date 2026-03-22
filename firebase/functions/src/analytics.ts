import * as admin from "firebase-admin";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

/**
 * Scheduled daily analytics aggregation.
 * Runs at 01:00 UTC every day, aggregating the previous day's activity.
 */
export const recordDailyAnalytics = onSchedule(
  { schedule: "0 1 * * *", timeZone: "UTC" },
  async () => {
    const now = new Date();
    const yesterday = new Date(now);
    yesterday.setDate(yesterday.getDate() - 1);

    const dateString = yesterday.toISOString().split("T")[0]; // YYYY-MM-DD
    const dayStart = new Date(
      yesterday.getFullYear(),
      yesterday.getMonth(),
      yesterday.getDate()
    );
    const dayEnd = new Date(
      now.getFullYear(),
      now.getMonth(),
      now.getDate()
    );

    const startTs = admin.firestore.Timestamp.fromDate(dayStart);
    const endTs = admin.firestore.Timestamp.fromDate(dayEnd);

    // DAU: count users who were active (updatedAt within the day)
    const dauSnap = await db
      .collection("users")
      .where("updatedAt", ">=", startTs)
      .where("updatedAt", "<", endTs)
      .count()
      .get();
    const dau = dauSnap.count ?? 0;

    // Packs opened: count cards obtained from packs during the day
    // We approximate by checking marketplace transactions and user card additions
    // For a more accurate count, we'd need an activity log
    // Using a simple approach: count marketplace sold transactions
    const marketSnap = await db
      .collection("marketplace")
      .where("status", "==", "sold")
      .where("soldAt", ">=", startTs)
      .where("soldAt", "<", endTs)
      .count()
      .get();
    const marketTransactions = marketSnap.count ?? 0;

    // Revenue: sum of diamond purchases (from transactions collection if exists)
    // Placeholder: count verify-purchase results
    let revenue = 0;
    const purchaseSnap = await db
      .collection("purchases")
      .where("verifiedAt", ">=", startTs)
      .where("verifiedAt", "<", endTs)
      .get();
    for (const doc of purchaseSnap.docs) {
      revenue += (doc.data().amount as number) ?? 0;
    }

    // Store analytics document
    await db.collection("analytics").doc(dateString).set({
      date: dateString,
      dau,
      packsOpened: 0, // Will be accurate once activity logging is added
      upgradesAttempted: 0,
      upgradesSucceeded: 0,
      battlesPlayed: 0,
      marketTransactions,
      revenue,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
);

/**
 * Get analytics data for admin dashboard.
 * Requires admin role.
 */
export const getAnalytics = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  // Verify admin role
  const userSnap = await db.collection("users").doc(userId).get();
  if (!userSnap.exists || userSnap.data()?.role !== "admin") {
    throw new Error("Admin access required.");
  }

  const { startDate, endDate } = (request.data ?? {}) as Record<
    string,
    unknown
  >;

  let query: admin.firestore.Query = db
    .collection("analytics")
    .orderBy("date", "desc");

  if (typeof startDate === "string") {
    query = query.where("date", ">=", startDate);
  }
  if (typeof endDate === "string") {
    query = query.where("date", "<=", endDate);
  }

  const snap = await query.limit(30).get();
  const data = snap.docs.map((doc) => doc.data());

  return { analytics: data };
});
