import * as admin from "firebase-admin";

/**
 * Check if a user has exceeded their rate limit for a given action.
 * Uses a Firestore subcollection to track timestamps.
 */
export async function checkRateLimit(
  userId: string,
  action: string,
  maxPerMinute: number,
  firestore: admin.firestore.Firestore
): Promise<boolean> {
  const now = Date.now();
  const oneMinuteAgo = now - 60_000;

  const ref = firestore
    .collection("rateLimits")
    .doc(userId)
    .collection(action);

  // Clean up old entries and count recent ones
  const recentSnap = await ref
    .where("timestamp", ">", oneMinuteAgo)
    .orderBy("timestamp", "desc")
    .limit(maxPerMinute + 1)
    .get();

  if (recentSnap.size >= maxPerMinute) {
    return false; // Rate limited
  }

  // Record this request
  await ref.add({ timestamp: now });

  // Opportunistically clean up old entries (non-blocking)
  const oldSnap = await ref.where("timestamp", "<=", oneMinuteAgo).get();
  if (!oldSnap.empty) {
    const batch = firestore.batch();
    oldSnap.docs.forEach((doc) => batch.delete(doc.ref));
    batch.commit().catch(() => {
      /* best-effort cleanup */
    });
  }

  return true; // Allowed
}
