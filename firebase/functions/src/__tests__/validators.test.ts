import {
  requireAuth,
  validateOpenPackRequest,
  validateUpgradeCardRequest,
  validateSellCardRequest,
  isToday,
  isYesterday,
} from "../utils/validators";

// Mock HttpsError since we're not in a Firebase environment
jest.mock("firebase-functions/v2/https", () => ({
  HttpsError: class HttpsError extends Error {
    code: string;
    constructor(code: string, message: string) {
      super(message);
      this.code = code;
    }
  },
}));

describe("requireAuth", () => {
  it("should return uid when auth is present", () => {
    expect(requireAuth({ uid: "user123" })).toBe("user123");
  });

  it("should throw when auth is undefined", () => {
    expect(() => requireAuth(undefined)).toThrow("Authentication required.");
  });
});

describe("validateOpenPackRequest", () => {
  it("should return packId for valid input", () => {
    expect(validateOpenPackRequest({ packId: "pack1" })).toEqual({
      packId: "pack1",
    });
  });

  it("should throw for missing packId", () => {
    expect(() => validateOpenPackRequest({})).toThrow();
    expect(() => validateOpenPackRequest({ packId: 123 })).toThrow();
    expect(() => validateOpenPackRequest(null)).toThrow();
  });
});

describe("validateUpgradeCardRequest", () => {
  it("should parse valid input with all options", () => {
    const result = validateUpgradeCardRequest({
      cardId: "card1",
      useProtection: true,
      useBoost: "lucky_charm",
    });
    expect(result).toEqual({
      cardId: "card1",
      useProtection: true,
      useBoost: "lucky_charm",
    });
  });

  it("should default optional fields", () => {
    const result = validateUpgradeCardRequest({ cardId: "card1" });
    expect(result).toEqual({
      cardId: "card1",
      useProtection: false,
      useBoost: null,
    });
  });

  it("should throw for missing cardId", () => {
    expect(() => validateUpgradeCardRequest({})).toThrow();
  });
});

describe("validateSellCardRequest", () => {
  it("should return cardId for valid input", () => {
    expect(validateSellCardRequest({ cardId: "card1" })).toEqual({
      cardId: "card1",
    });
  });

  it("should throw for invalid input", () => {
    expect(() => validateSellCardRequest({})).toThrow();
  });
});

describe("isToday / isYesterday", () => {
  // Create a mock Firestore Timestamp
  const makeTimestamp = (date: Date) => ({
    toDate: () => date,
    toMillis: () => date.getTime(),
  });

  it("isToday should return true for today", () => {
    const now = new Date();
    expect(isToday(makeTimestamp(now) as any)).toBe(true);
  });

  it("isToday should return false for yesterday", () => {
    const yesterday = new Date();
    yesterday.setUTCDate(yesterday.getUTCDate() - 1);
    expect(isToday(makeTimestamp(yesterday) as any)).toBe(false);
  });

  it("isToday should return false for null", () => {
    expect(isToday(null)).toBe(false);
  });

  it("isYesterday should return true for yesterday", () => {
    const yesterday = new Date();
    yesterday.setUTCDate(yesterday.getUTCDate() - 1);
    expect(isYesterday(makeTimestamp(yesterday) as any)).toBe(true);
  });

  it("isYesterday should return false for today", () => {
    const now = new Date();
    expect(isYesterday(makeTimestamp(now) as any)).toBe(false);
  });

  it("isYesterday should return false for null", () => {
    expect(isYesterday(null)).toBe(false);
  });
});
