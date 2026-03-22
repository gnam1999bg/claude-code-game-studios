import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

/**
 * Join an active event.
 */
export const joinEvent = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  if (!request.data || typeof request.data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const { eventId } = request.data as Record<string, unknown>;
  if (!eventId || typeof eventId !== "string") {
    throw new HttpsError("invalid-argument", "eventId (string) is required.");
  }

  // Validate event exists and is active
  const eventSnap = await db.collection("events").doc(eventId).get();
  if (!eventSnap.exists) {
    throw new HttpsError("not-found", "Event not found.", { code: "EVENT_NOT_FOUND" });
  }
  const event = eventSnap.data()!;
  if (!event.isActive) {
    throw new HttpsError("failed-precondition", "Event is not active.", {
      code: "EVENT_NOT_ACTIVE",
    });
  }

  const now = admin.firestore.Timestamp.now();
  if (event.endAt && now.toMillis() > event.endAt.toMillis()) {
    throw new HttpsError("failed-precondition", "Event has ended.", {
      code: "EVENT_ENDED",
    });
  }

  // Check if already joined
  const participantRef = db
    .collection("events")
    .doc(eventId)
    .collection("participants")
    .doc(userId);

  const existingSnap = await participantRef.get();
  if (existingSnap.exists) {
    throw new HttpsError("already-exists", "Already joined this event.", {
      code: "ALREADY_JOINED",
    });
  }

  await participantRef.set({
    userId,
    progress: 0,
    rewardsClaimed: [],
    joinedAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { joined: true };
});

/**
 * Claim a reward for reaching an event threshold.
 */
export const claimEventReward = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  if (!request.data || typeof request.data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const { eventId, threshold } = request.data as Record<string, unknown>;
  if (!eventId || typeof eventId !== "string") {
    throw new HttpsError("invalid-argument", "eventId (string) is required.");
  }
  if (typeof threshold !== "number") {
    throw new HttpsError("invalid-argument", "threshold (number) is required.");
  }

  const result = await db.runTransaction(async (txn) => {
    // Fetch event
    const eventRef = db.collection("events").doc(eventId);
    const eventSnap = await txn.get(eventRef);
    if (!eventSnap.exists) {
      throw new HttpsError("not-found", "Event not found.", { code: "EVENT_NOT_FOUND" });
    }
    const event = eventSnap.data()!;

    // Find the reward for this threshold
    const rewards = (event.rewards as Array<{ threshold: number; reward: Record<string, unknown> }>) ?? [];
    const rewardEntry = rewards.find((r) => r.threshold === threshold);
    if (!rewardEntry) {
      throw new HttpsError("not-found", "No reward at this threshold.", {
        code: "REWARD_NOT_FOUND",
      });
    }

    // Fetch participant
    const participantRef = eventRef.collection("participants").doc(userId);
    const participantSnap = await txn.get(participantRef);
    if (!participantSnap.exists) {
      throw new HttpsError("failed-precondition", "Not a participant.", {
        code: "NOT_PARTICIPANT",
      });
    }
    const participant = participantSnap.data()!;

    // Validate progress
    if ((participant.progress ?? 0) < threshold) {
      throw new HttpsError("failed-precondition", "Progress not reached.", {
        code: "PROGRESS_NOT_REACHED",
      });
    }

    // Check not already claimed
    const claimed: number[] = participant.rewardsClaimed ?? [];
    if (claimed.includes(threshold)) {
      throw new HttpsError("already-exists", "Reward already claimed.", {
        code: "ALREADY_CLAIMED",
      });
    }

    // Grant reward to user
    const userRef = db.collection("users").doc(userId);
    const reward = rewardEntry.reward;
    const updates: Record<string, unknown> = {
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    if (typeof reward.coins === "number" && reward.coins > 0) {
      updates.coins = admin.firestore.FieldValue.increment(reward.coins as number);
    }
    if (typeof reward.diamonds === "number" && reward.diamonds > 0) {
      updates.diamonds = admin.firestore.FieldValue.increment(reward.diamonds as number);
    }
    txn.update(userRef, updates);

    // Mark threshold as claimed
    txn.update(participantRef, {
      rewardsClaimed: admin.firestore.FieldValue.arrayUnion(threshold),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { reward: rewardEntry.reward };
  });

  return result;
});

/**
 * Update a participant's event progress.
 * Called on card acquisition or power change.
 */
export const updateEventProgress = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  // Fetch all active events
  const eventsSnap = await db
    .collection("events")
    .where("isActive", "==", true)
    .get();

  if (eventsSnap.empty) return { updated: 0 };

  // Fetch user's cards for progress calculation
  const cardsSnap = await db
    .collection("users")
    .doc(userId)
    .collection("cards")
    .get();

  let totalPower = 0;
  let totalCards = 0;
  const rarityCounts: Record<string, number> = {};

  for (const doc of cardsSnap.docs) {
    const card = doc.data();
    totalPower += (card.power as number) ?? 0;
    totalCards++;
    const rarity = card.rarity as string;
    rarityCounts[rarity] = (rarityCounts[rarity] ?? 0) + 1;
  }

  let updated = 0;
  const batch = db.batch();

  for (const eventDoc of eventsSnap.docs) {
    const event = eventDoc.data();
    const participantRef = eventDoc.ref.collection("participants").doc(userId);
    const participantSnap = await participantRef.get();

    if (!participantSnap.exists) continue;

    let progress = 0;
    const eventType = event.type as string;
    const config = (event.config as Record<string, unknown>) ?? {};

    switch (eventType) {
      case "collection_challenge": {
        const targetRarity = config.targetRarity as string | undefined;
        if (targetRarity) {
          progress = rarityCounts[targetRarity] ?? 0;
        } else {
          progress = totalCards;
        }
        break;
      }
      case "power_race":
        progress = totalPower;
        break;
      default:
        continue;
    }

    batch.update(participantRef, {
      progress,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    updated++;
  }

  if (updated > 0) {
    await batch.commit();
  }

  return { updated };
});
