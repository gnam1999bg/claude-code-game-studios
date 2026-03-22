import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

const PRODUCTS: Record<string, { diamonds: number; price: number }> = {
  "diamonds_50": { diamonds: 50, price: 0.99 },
  "diamonds_300": { diamonds: 320, price: 4.99 },
  "diamonds_700": { diamonds: 800, price: 9.99 },
  "diamonds_1500": { diamonds: 1800, price: 19.99 },
  "diamonds_4000": { diamonds: 5000, price: 49.99 },
};

interface VerifyPurchaseRequest {
  productId: string;
  receipt: string;
  platform: "android" | "ios";
}

function validateVerifyPurchaseRequest(data: unknown): VerifyPurchaseRequest {
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const d = data as Record<string, unknown>;

  if (!d.productId || typeof d.productId !== "string") {
    throw new HttpsError("invalid-argument", "productId (string) is required.");
  }
  if (!d.receipt || typeof d.receipt !== "string") {
    throw new HttpsError("invalid-argument", "receipt (string) is required.");
  }
  if (d.platform !== "android" && d.platform !== "ios") {
    throw new HttpsError(
      "invalid-argument",
      'platform must be "android" or "ios".'
    );
  }
  if (!PRODUCTS[d.productId]) {
    throw new HttpsError("invalid-argument", "Unknown productId.", {
      code: "INVALID_RECEIPT",
    });
  }

  return {
    productId: d.productId,
    receipt: d.receipt,
    platform: d.platform,
  };
}

/**
 * Stub receipt verification.
 * In production, this should call Google Play Developer API / App Store Server API.
 * Returns a transactionId extracted from the receipt.
 */
function verifyReceipt(
  receipt: string,
  platform: string
): { valid: boolean; transactionId: string } {
  // Stub: log receipt and derive a transaction ID
  console.log(`Verifying ${platform} receipt: ${receipt.substring(0, 50)}...`);

  // In a real implementation, parse the receipt and validate with the platform API.
  // For now, treat the receipt itself as containing the transaction ID.
  const transactionId = `${platform}_${Buffer.from(receipt).toString("base64url").substring(0, 32)}`;

  return { valid: true, transactionId };
}

export const verifyPurchase = onCall(async (request) => {
  const userId = requireAuth(request.auth);
  const { productId, receipt, platform } = validateVerifyPurchaseRequest(
    request.data
  );

  const product = PRODUCTS[productId];

  // Verify receipt with platform (stub)
  const verification = verifyReceipt(receipt, platform);
  if (!verification.valid) {
    throw new HttpsError("failed-precondition", "Invalid receipt.", {
      code: "INVALID_RECEIPT",
    });
  }

  const { transactionId } = verification;
  const purchaseRef = db.collection("purchases").doc(transactionId);

  const result = await db.runTransaction(async (txn) => {
    // Check if already processed
    const purchaseSnap = await txn.get(purchaseRef);
    if (purchaseSnap.exists) {
      throw new HttpsError(
        "already-exists",
        "This purchase has already been processed.",
        { code: "ALREADY_PROCESSED" }
      );
    }

    const userRef = db.collection("users").doc(userId);
    const userSnap = await txn.get(userRef);

    if (!userSnap.exists) {
      throw new HttpsError("not-found", "User not found.");
    }

    const userData = userSnap.data()!;
    const currentDiamonds = (userData.diamonds as number) || 0;
    const newBalance = currentDiamonds + product.diamonds;

    // Store purchase record
    txn.set(purchaseRef, {
      userId,
      productId,
      diamonds: product.diamonds,
      price: product.price,
      platform,
      receipt,
      status: "completed",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Grant diamonds to user
    txn.update(userRef, {
      diamonds: admin.firestore.FieldValue.increment(product.diamonds),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { diamonds: product.diamonds, newBalance };
  });

  return result;
});
