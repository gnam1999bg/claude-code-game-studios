import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

/**
 * Create a new guild. Costs 500 diamonds.
 */
export const createGuild = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const name = data.name;
  const description = data.description;
  if (!name || typeof name !== "string" || name.trim().length < 3) {
    throw new HttpsError("invalid-argument", "Guild name must be at least 3 characters.");
  }
  if (typeof description !== "string") {
    throw new HttpsError("invalid-argument", "description (string) is required.");
  }

  const guildId = await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);

    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }

    const userData = userSnap.data()!;

    if (userData.isBanned) {
      throw new HttpsError("permission-denied", "Account is banned.", {
        code: "USER_BANNED",
      });
    }

    if (userData.guildId) {
      throw new HttpsError("failed-precondition", "You are already in a guild.", {
        code: "ALREADY_IN_GUILD",
      });
    }

    const diamonds: number = userData.diamonds ?? 0;
    if (diamonds < 500) {
      throw new HttpsError(
        "failed-precondition",
        `Not enough diamonds. Need 500, have ${diamonds}.`,
        { code: "INSUFFICIENT_DIAMONDS" }
      );
    }

    // Check for duplicate guild name
    const existingGuild = await db
      .collection("guilds")
      .where("name", "==", name.trim())
      .limit(1)
      .get();

    if (!existingGuild.empty) {
      throw new HttpsError("already-exists", "A guild with this name already exists.", {
        code: "GUILD_NAME_TAKEN",
      });
    }

    // Deduct diamonds
    txn.update(userRef, {
      diamonds: admin.firestore.FieldValue.increment(-500),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Create guild
    const guildRef = db.collection("guilds").doc();
    txn.set(guildRef, {
      name: name.trim(),
      description: description.trim(),
      leaderId: userId,
      memberIds: [userId],
      maxMembers: 30,
      totalPower: 0,
      level: 1,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Update user's guildId
    txn.update(userRef, {
      guildId: guildRef.id,
    });

    return guildRef.id;
  });

  return { guildId };
});

/**
 * Join an existing guild.
 */
export const joinGuild = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const guildId = data.guildId;
  if (!guildId || typeof guildId !== "string") {
    throw new HttpsError("invalid-argument", "guildId (string) is required.");
  }

  await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const guildRef = db.collection("guilds").doc(guildId);

    const [userSnap, guildSnap] = await Promise.all([
      txn.get(userRef),
      txn.get(guildRef),
    ]);

    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }

    const userData = userSnap.data()!;

    if (userData.guildId) {
      throw new HttpsError("failed-precondition", "You are already in a guild.", {
        code: "ALREADY_IN_GUILD",
      });
    }

    if (!guildSnap.exists) {
      throw new HttpsError("not-found", "Guild not found.", {
        code: "GUILD_NOT_FOUND",
      });
    }

    const guildData = guildSnap.data()!;
    const memberIds: string[] = guildData.memberIds ?? [];
    const maxMembers: number = guildData.maxMembers ?? 30;

    if (memberIds.length >= maxMembers) {
      throw new HttpsError("failed-precondition", "Guild is full.", {
        code: "GUILD_FULL",
      });
    }

    txn.update(guildRef, {
      memberIds: admin.firestore.FieldValue.arrayUnion([userId]),
    });

    txn.update(userRef, {
      guildId: guildId,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});

/**
 * Leave current guild.
 */
export const leaveGuild = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);

    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }

    const userData = userSnap.data()!;
    const guildId = userData.guildId;

    if (!guildId) {
      throw new HttpsError("failed-precondition", "You are not in a guild.", {
        code: "NOT_IN_GUILD",
      });
    }

    const guildRef = db.collection("guilds").doc(guildId);
    const guildSnap = await txn.get(guildRef);

    if (!guildSnap.exists) {
      // Guild was deleted, just clear user's guildId
      txn.update(userRef, {
        guildId: admin.firestore.FieldValue.delete(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return;
    }

    const guildData = guildSnap.data()!;

    if (guildData.leaderId === userId) {
      throw new HttpsError(
        "failed-precondition",
        "Guild leader cannot leave. Transfer leadership or disband the guild.",
        { code: "LEADER_CANNOT_LEAVE" }
      );
    }

    txn.update(guildRef, {
      memberIds: admin.firestore.FieldValue.arrayRemove([userId]),
    });

    txn.update(userRef, {
      guildId: admin.firestore.FieldValue.delete(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});

/**
 * Send a message to the guild chat.
 */
export const sendGuildMessage = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const message = data.message;
  if (!message || typeof message !== "string" || message.trim().length === 0) {
    throw new HttpsError("invalid-argument", "message (string) is required.");
  }
  if (message.length > 500) {
    throw new HttpsError("invalid-argument", "Message must be 500 characters or less.");
  }

  const userRef = db.collection("users").doc(userId);
  const userSnap = await userRef.get();

  if (!userSnap.exists) {
    throw new HttpsError("not-found", "User not found.");
  }

  const userData = userSnap.data()!;
  const guildId = userData.guildId;

  if (!guildId) {
    throw new HttpsError("failed-precondition", "You are not in a guild.", {
      code: "NOT_IN_GUILD",
    });
  }

  const chatRef = db
    .collection("guilds")
    .doc(guildId)
    .collection("chat")
    .doc();

  await chatRef.set({
    senderId: userId,
    senderName: userData.displayName ?? "Unknown",
    message: message.trim(),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { messageId: chatRef.id };
});

/**
 * Kick a member from the guild. Leader only.
 */
export const kickMember = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const targetUserId = data.userId;
  if (!targetUserId || typeof targetUserId !== "string") {
    throw new HttpsError("invalid-argument", "userId (string) is required.");
  }

  if (targetUserId === userId) {
    throw new HttpsError("invalid-argument", "Cannot kick yourself.");
  }

  await db.runTransaction(async (txn) => {
    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);

    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }

    const userData = userSnap.data()!;
    const guildId = userData.guildId;

    if (!guildId) {
      throw new HttpsError("failed-precondition", "You are not in a guild.", {
        code: "NOT_IN_GUILD",
      });
    }

    const guildRef = db.collection("guilds").doc(guildId);
    const guildSnap = await txn.get(guildRef);

    if (!guildSnap.exists) {
      throw new HttpsError("not-found", "Guild not found.");
    }

    const guildData = guildSnap.data()!;

    if (guildData.leaderId !== userId) {
      throw new HttpsError("permission-denied", "Only the guild leader can kick members.", {
        code: "NOT_LEADER",
      });
    }

    const memberIds: string[] = guildData.memberIds ?? [];
    if (!memberIds.includes(targetUserId)) {
      throw new HttpsError("not-found", "User is not a member of this guild.");
    }

    // Remove from guild
    txn.update(guildRef, {
      memberIds: admin.firestore.FieldValue.arrayRemove([targetUserId]),
    });

    // Clear target user's guildId
    const targetRef = db.collection("users").doc(targetUserId);
    txn.update(targetRef, {
      guildId: admin.firestore.FieldValue.delete(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});
