import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

const VALID_BOARDS = ["totalPower", "collection", "legendaryCount", "weeklyPower"];

/**
 * Get leaderboard entries for a given board + the caller's own rank.
 */
export const getLeaderboard = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  if (!request.data || typeof request.data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const { boardId, limit: rawLimit } = request.data as Record<string, unknown>;

  if (!boardId || typeof boardId !== "string" || !VALID_BOARDS.includes(boardId)) {
    throw new HttpsError("invalid-argument", "Valid boardId is required.");
  }

  const limit = typeof rawLimit === "number" && rawLimit > 0
    ? Math.min(rawLimit, 100)
    : 50;

  // Fetch top entries ordered by score descending
  const entriesSnap = await db
    .collection("leaderboards")
    .doc(boardId)
    .collection("entries")
    .orderBy("score", "desc")
    .limit(limit)
    .get();

  const entries = entriesSnap.docs.map((doc, index) => ({
    userId: doc.id,
    displayName: doc.data().displayName ?? "",
    score: doc.data().score ?? 0,
    rank: index + 1,
    updatedAt: doc.data().updatedAt?.toMillis() ?? 0,
  }));

  // Find the caller's own entry
  let myRank = 0;
  let myScore = 0;

  const myEntry = entries.find((e) => e.userId === userId);
  if (myEntry) {
    myRank = myEntry.rank;
    myScore = myEntry.score;
  } else {
    // User not in top N — fetch their entry directly
    const mySnap = await db
      .collection("leaderboards")
      .doc(boardId)
      .collection("entries")
      .doc(userId)
      .get();

    if (mySnap.exists) {
      const myData = mySnap.data()!;
      myScore = myData.score ?? 0;

      // Count how many users have a higher score to determine rank
      const higherSnap = await db
        .collection("leaderboards")
        .doc(boardId)
        .collection("entries")
        .where("score", ">", myScore)
        .count()
        .get();

      myRank = (higherSnap.data().count ?? 0) + 1;
    }
  }

  return { entries, myRank, myScore };
});

/**
 * Recalculate a user's scores across all leaderboard boards.
 * Called after card changes (open, upgrade, sell).
 */
export const updateLeaderboard = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  // Fetch user data
  const userSnap = await db.collection("users").doc(userId).get();
  if (!userSnap.exists) {
    throw new HttpsError("not-found", "User not found.");
  }
  const userData = userSnap.data()!;

  // Fetch all user cards
  const cardsSnap = await db
    .collection("users")
    .doc(userId)
    .collection("cards")
    .get();

  let totalPower = 0;
  const templateIds = new Set<string>();
  let legendaryCount = 0;

  for (const doc of cardsSnap.docs) {
    const card = doc.data();
    totalPower += (card.power as number) ?? 0;
    templateIds.add(card.cardTemplateId as string);
    if (card.rarity === "legendary") {
      legendaryCount++;
    }
  }

  const displayName = userData.displayName ?? "";
  const now = admin.firestore.FieldValue.serverTimestamp();

  const batch = db.batch();

  // Total Power board
  batch.set(
    db.collection("leaderboards").doc("totalPower").collection("entries").doc(userId),
    { userId, displayName, score: totalPower, updatedAt: now },
    { merge: true }
  );

  // Collection board (unique templates)
  batch.set(
    db.collection("leaderboards").doc("collection").collection("entries").doc(userId),
    { userId, displayName, score: templateIds.size, updatedAt: now },
    { merge: true }
  );

  // Legendary Count board
  batch.set(
    db.collection("leaderboards").doc("legendaryCount").collection("entries").doc(userId),
    { userId, displayName, score: legendaryCount, updatedAt: now },
    { merge: true }
  );

  // Weekly Power board — increment by the delta if available, or set total
  // For simplicity, we store total power; weekly reset zeros it out
  batch.set(
    db.collection("leaderboards").doc("weeklyPower").collection("entries").doc(userId),
    { userId, displayName, score: totalPower, updatedAt: now },
    { merge: true }
  );

  await batch.commit();

  return { updated: true };
});
