import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

async function requireAdmin(userId: string): Promise<void> {
  const userSnap = await db.collection("users").doc(userId).get();
  if (!userSnap.exists || userSnap.data()?.role !== "admin") {
    throw new HttpsError(
      "permission-denied",
      "Only admins can perform this action.",
      { code: "NOT_ADMIN" }
    );
  }
}

export const banUser = onCall(async (request) => {
  const adminId = requireAuth(request.auth);
  await requireAdmin(adminId);

  const data = request.data as Record<string, unknown>;
  const targetUserId = data.userId;

  if (!targetUserId || typeof targetUserId !== "string") {
    throw new HttpsError("invalid-argument", "userId (string) is required.");
  }

  if (targetUserId === adminId) {
    throw new HttpsError(
      "invalid-argument",
      "Cannot ban yourself.",
      { code: "CANNOT_BAN_SELF" }
    );
  }

  const targetRef = db.collection("users").doc(targetUserId);
  const targetSnap = await targetRef.get();

  if (!targetSnap.exists) {
    throw new HttpsError("not-found", "User not found.", {
      code: "USER_NOT_FOUND",
    });
  }

  if (targetSnap.data()?.role === "admin") {
    throw new HttpsError(
      "failed-precondition",
      "Cannot ban an admin.",
      { code: "CANNOT_BAN_ADMIN" }
    );
  }

  await targetRef.update({
    isBanned: true,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { success: true, userId: targetUserId };
});

export const unbanUser = onCall(async (request) => {
  const adminId = requireAuth(request.auth);
  await requireAdmin(adminId);

  const data = request.data as Record<string, unknown>;
  const targetUserId = data.userId;

  if (!targetUserId || typeof targetUserId !== "string") {
    throw new HttpsError("invalid-argument", "userId (string) is required.");
  }

  const targetRef = db.collection("users").doc(targetUserId);
  const targetSnap = await targetRef.get();

  if (!targetSnap.exists) {
    throw new HttpsError("not-found", "User not found.", {
      code: "USER_NOT_FOUND",
    });
  }

  await targetRef.update({
    isBanned: false,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { success: true, userId: targetUserId };
});
