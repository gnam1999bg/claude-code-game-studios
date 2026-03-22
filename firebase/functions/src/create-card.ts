import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();
const storage = admin.storage();

const CREATION_FEE_DIAMONDS = 10;
const MAX_IMAGE_SIZE_BYTES = 2 * 1024 * 1024; // 2MB

interface CreateCardRequest {
  name: string;
  description: string;
  imageBase64: string;
}

function validateCreateCardRequest(data: unknown): CreateCardRequest {
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const d = data as Record<string, unknown>;

  // Validate name
  if (!d.name || typeof d.name !== "string") {
    throw new HttpsError("invalid-argument", "name (string) is required.", {
      code: "INVALID_INPUT",
    });
  }
  const name = d.name.trim();
  if (name.length < 3 || name.length > 50) {
    throw new HttpsError(
      "invalid-argument",
      "Card name must be 3-50 characters.",
      { code: "INVALID_INPUT" }
    );
  }

  // Validate description
  if (!d.description || typeof d.description !== "string") {
    throw new HttpsError(
      "invalid-argument",
      "description (string) is required.",
      { code: "INVALID_INPUT" }
    );
  }
  const description = d.description.trim();
  if (description.length < 10 || description.length > 200) {
    throw new HttpsError(
      "invalid-argument",
      "Card description must be 10-200 characters.",
      { code: "INVALID_INPUT" }
    );
  }

  // Validate image
  if (!d.imageBase64 || typeof d.imageBase64 !== "string") {
    throw new HttpsError(
      "invalid-argument",
      "imageBase64 (string) is required.",
      { code: "INVALID_INPUT" }
    );
  }
  const imageBuffer = Buffer.from(d.imageBase64, "base64");
  if (imageBuffer.length > MAX_IMAGE_SIZE_BYTES) {
    throw new HttpsError(
      "invalid-argument",
      "Image must be less than 2MB.",
      { code: "IMAGE_TOO_LARGE" }
    );
  }

  return { name, description, imageBase64: d.imageBase64 };
}

export const createCard = onCall(async (request) => {
  const userId = requireAuth(request.auth);
  const { name, description, imageBase64 } = validateCreateCardRequest(
    request.data
  );

  // Generate card ID ahead of time
  const cardRef = db.collection("pendingCards").doc();
  const cardId = cardRef.id;

  // Charge diamonds in a transaction
  const userRef = db.collection("users").doc(userId);
  const userData = await db.runTransaction(async (txn) => {
    const userSnap = await txn.get(userRef);
    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }
    const data = userSnap.data()!;

    const diamonds: number = data.diamonds ?? 0;
    if (diamonds < CREATION_FEE_DIAMONDS) {
      throw new HttpsError(
        "failed-precondition",
        `Not enough diamonds. Need ${CREATION_FEE_DIAMONDS}, have ${diamonds}.`,
        { code: "INSUFFICIENT_DIAMONDS" }
      );
    }

    txn.update(userRef, {
      diamonds: admin.firestore.FieldValue.increment(-CREATION_FEE_DIAMONDS),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return data;
  });

  // Upload image to Firebase Storage
  const storagePath = `cards/user-created/${userId}/${cardId}.png`;
  const bucket = storage.bucket();
  const file = bucket.file(storagePath);
  const imageBuffer = Buffer.from(imageBase64, "base64");

  await file.save(imageBuffer, {
    metadata: {
      contentType: "image/png",
    },
  });

  // Make the file publicly accessible and get the URL
  await file.makePublic();
  const imageUrl = `https://storage.googleapis.com/${bucket.name}/${storagePath}`;

  // Create pending card document
  await cardRef.set({
    name,
    description,
    imageUrl,
    creatorId: userId,
    creatorName: userData.displayName ?? "Unknown",
    status: "pending",
    rejectionReason: null,
    rarity: null,
    power: null,
    reviewedBy: null,
    reviewedAt: null,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { cardId };
});
