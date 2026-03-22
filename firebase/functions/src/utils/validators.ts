import { HttpsError } from "firebase-functions/v2/https";

/**
 * Ensure the user is authenticated.
 */
export function requireAuth(auth: { uid: string } | undefined): string {
  if (!auth?.uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  return auth.uid;
}

/**
 * Validate openPack request data.
 */
export function validateOpenPackRequest(data: unknown): { packId: string } {
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const { packId } = data as Record<string, unknown>;
  if (!packId || typeof packId !== "string") {
    throw new HttpsError("invalid-argument", "packId (string) is required.");
  }
  return { packId };
}

/**
 * Validate upgradeCard request data.
 */
export function validateUpgradeCardRequest(data: unknown): {
  cardId: string;
  useProtection: boolean;
  useBoost: string | null;
} {
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const d = data as Record<string, unknown>;
  if (!d.cardId || typeof d.cardId !== "string") {
    throw new HttpsError("invalid-argument", "cardId (string) is required.");
  }
  return {
    cardId: d.cardId,
    useProtection: d.useProtection === true,
    useBoost: typeof d.useBoost === "string" ? d.useBoost : null,
  };
}

/**
 * Validate sellCard request data.
 */
export function validateSellCardRequest(data: unknown): { cardId: string } {
  if (!data || typeof data !== "object") {
    throw new HttpsError("invalid-argument", "Request body required.");
  }
  const { cardId } = data as Record<string, unknown>;
  if (!cardId || typeof cardId !== "string") {
    throw new HttpsError("invalid-argument", "cardId (string) is required.");
  }
  return { cardId };
}

/**
 * Check if a timestamp represents today (UTC).
 */
export function isToday(timestamp: FirebaseFirestore.Timestamp | null): boolean {
  if (!timestamp) return false;
  const claimDate = timestamp.toDate();
  const now = new Date();
  return (
    claimDate.getUTCFullYear() === now.getUTCFullYear() &&
    claimDate.getUTCMonth() === now.getUTCMonth() &&
    claimDate.getUTCDate() === now.getUTCDate()
  );
}

/**
 * Check if a timestamp was yesterday (UTC).
 */
export function isYesterday(
  timestamp: FirebaseFirestore.Timestamp | null
): boolean {
  if (!timestamp) return false;
  const claimDate = timestamp.toDate();
  const yesterday = new Date();
  yesterday.setUTCDate(yesterday.getUTCDate() - 1);
  return (
    claimDate.getUTCFullYear() === yesterday.getUTCFullYear() &&
    claimDate.getUTCMonth() === yesterday.getUTCMonth() &&
    claimDate.getUTCDate() === yesterday.getUTCDate()
  );
}
