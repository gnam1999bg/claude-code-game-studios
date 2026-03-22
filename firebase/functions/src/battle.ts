import * as admin from "firebase-admin";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { RARITY_ORDER } from "./utils/rng";
import { checkRateLimit } from "./utils/rate-limiter";
import { requireAuth } from "./utils/validators";

const db = admin.firestore();

/**
 * Type advantage triangle: monster > spell > hero > monster (+30% power bonus)
 */
const TYPE_ADVANTAGE: Record<string, string> = {
  monster: "spell",
  spell: "hero",
  hero: "monster",
};

function getEffectivePower(
  power: number,
  attackerCategory: string,
  defenderCategory: string
): number {
  if (TYPE_ADVANTAGE[attackerCategory] === defenderCategory) {
    return Math.round(power * 1.3);
  }
  return power;
}

/**
 * findMatch — player submits a deck of 5 cards, gets matched against an opponent
 * with similar total power (±20%), or creates a waiting battle doc.
 */
export const findMatch = onCall(async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  const deckCardIds = data.deckCardIds;
  if (!Array.isArray(deckCardIds) || deckCardIds.length !== 5) {
    throw new HttpsError(
      "invalid-argument",
      "deckCardIds must be an array of exactly 5 card IDs."
    );
  }
  for (const id of deckCardIds) {
    if (typeof id !== "string") {
      throw new HttpsError("invalid-argument", "Each card ID must be a string.");
    }
  }

  // Rate limit: 5 matches per minute
  const allowed = await checkRateLimit(userId, "findMatch", 5, db);
  if (!allowed) {
    throw new HttpsError("resource-exhausted", "Too many requests.", {
      code: "RATE_LIMITED",
    });
  }

  // Validate ownership and fetch card data
  const userRef = db.collection("users").doc(userId);
  const cardDocs = await Promise.all(
    deckCardIds.map((id: string) => userRef.collection("cards").doc(id).get())
  );

  const deckCards: Array<{
    id: string;
    power: number;
    rarity: string;
    cardTemplateId: string;
  }> = [];

  for (let i = 0; i < cardDocs.length; i++) {
    const doc = cardDocs[i];
    if (!doc.exists) {
      throw new HttpsError("not-found", `Card ${deckCardIds[i]} not found.`, {
        code: "CARD_NOT_FOUND",
      });
    }
    const d = doc.data()!;
    deckCards.push({
      id: doc.id,
      power: d.power as number,
      rarity: d.rarity as string,
      cardTemplateId: d.cardTemplateId as string,
    });
  }

  const totalPower = deckCards.reduce((sum, c) => sum + c.power, 0);

  // Fetch card template categories for type advantage
  const templateIds = [...new Set(deckCards.map((c) => c.cardTemplateId))];
  const templateCategories: Record<string, string> = {};
  for (let i = 0; i < templateIds.length; i += 10) {
    const batch = templateIds.slice(i, i + 10);
    const snap = await db
      .collection("cardTemplates")
      .where(admin.firestore.FieldPath.documentId(), "in", batch)
      .get();
    snap.docs.forEach((doc) => {
      templateCategories[doc.id] = (doc.data().category as string) || "monster";
    });
  }

  // Look for a waiting battle with similar power (±20%)
  const minPower = totalPower * 0.8;
  const maxPower = totalPower * 1.2;

  const waitingSnap = await db
    .collection("battles")
    .where("status", "==", "matching")
    .where("player1TotalPower", ">=", minPower)
    .where("player1TotalPower", "<=", maxPower)
    .limit(10)
    .get();

  // Filter out own battles
  const opponent = waitingSnap.docs.find(
    (doc) => doc.data().player1Id !== userId
  );

  if (opponent) {
    // Match found — resolve immediately
    const opponentData = opponent.data();
    const battleRef = opponent.ref;

    // Update battle with player2 data
    await battleRef.update({
      player2Id: userId,
      player2Deck: deckCards.map((c) => ({
        cardId: c.id,
        power: c.power,
        rarity: c.rarity,
        cardTemplateId: c.cardTemplateId,
        category: templateCategories[c.cardTemplateId] || "monster",
      })),
      player2TotalPower: totalPower,
      status: "in_progress",
    });

    // Resolve the battle
    const result = await _resolveBattle(
      battleRef.id,
      opponentData.player1Id,
      userId,
      opponentData.player1Deck,
      deckCards.map((c) => ({
        cardId: c.id,
        power: c.power,
        rarity: c.rarity,
        cardTemplateId: c.cardTemplateId,
        category: templateCategories[c.cardTemplateId] || "monster",
      }))
    );

    return { battleId: battleRef.id, status: "completed", ...result };
  } else {
    // No match found — create a waiting battle
    const battleRef = db.collection("battles").doc();
    await battleRef.set({
      player1Id: userId,
      player1Deck: deckCards.map((c) => ({
        cardId: c.id,
        power: c.power,
        rarity: c.rarity,
        cardTemplateId: c.cardTemplateId,
        category: templateCategories[c.cardTemplateId] || "monster",
      })),
      player1TotalPower: totalPower,
      player2Id: null,
      player2Deck: [],
      player2TotalPower: 0,
      rounds: [],
      winnerId: null,
      status: "matching",
      rewards: {},
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { battleId: battleRef.id, status: "matching" };
  }
});

/**
 * resolveBattle — manually resolve a battle that is in "in_progress" status.
 */
export const resolveBattle = onCall({ minInstances: 1 }, async (request) => {
  const userId = requireAuth(request.auth);

  const data = request.data as Record<string, unknown>;
  const battleId = data.battleId;
  if (!battleId || typeof battleId !== "string") {
    throw new HttpsError(
      "invalid-argument",
      "battleId (string) is required."
    );
  }

  const battleRef = db.collection("battles").doc(battleId);
  const battleSnap = await battleRef.get();
  if (!battleSnap.exists) {
    throw new HttpsError("not-found", "Battle not found.");
  }

  const battle = battleSnap.data()!;
  if (battle.status !== "in_progress") {
    throw new HttpsError(
      "failed-precondition",
      "Battle is not in progress."
    );
  }

  // Verify user is a participant
  if (battle.player1Id !== userId && battle.player2Id !== userId) {
    throw new HttpsError("permission-denied", "Not a participant.");
  }

  const result = await _resolveBattle(
    battleId,
    battle.player1Id,
    battle.player2Id,
    battle.player1Deck,
    battle.player2Deck
  );

  return { battleId, status: "completed", ...result };
});

interface DeckCard {
  cardId: string;
  power: number;
  rarity: string;
  cardTemplateId: string;
  category: string;
}

interface RoundResult {
  round: number;
  p1Card: DeckCard;
  p2Card: DeckCard;
  p1EffectivePower: number;
  p2EffectivePower: number;
  winner: string; // "player1" | "player2" | "draw"
}

async function _resolveBattle(
  battleId: string,
  player1Id: string,
  player2Id: string,
  player1Deck: DeckCard[],
  player2Deck: DeckCard[]
): Promise<{
  rounds: RoundResult[];
  winnerId: string;
  rewards: Record<string, { coins: number; rankPoints: number }>;
}> {
  const rounds: RoundResult[] = [];
  let p1Wins = 0;
  let p2Wins = 0;

  for (let i = 0; i < 5; i++) {
    const p1Card = player1Deck[i];
    const p2Card = player2Deck[i];

    const p1Effective = getEffectivePower(
      p1Card.power,
      p1Card.category,
      p2Card.category
    );
    const p2Effective = getEffectivePower(
      p2Card.power,
      p2Card.category,
      p1Card.category
    );

    let winner: string;
    if (p1Effective > p2Effective) {
      winner = "player1";
      p1Wins++;
    } else if (p2Effective > p1Effective) {
      winner = "player2";
      p2Wins++;
    } else {
      winner = "draw";
    }

    rounds.push({
      round: i + 1,
      p1Card,
      p2Card,
      p1EffectivePower: p1Effective,
      p2EffectivePower: p2Effective,
      winner,
    });
  }

  const winnerId = p1Wins > p2Wins ? player1Id : p2Wins > p1Wins ? player2Id : player1Id; // tie goes to player1
  const loserId = winnerId === player1Id ? player2Id : player1Id;

  const rewards: Record<string, { coins: number; rankPoints: number }> = {
    [winnerId]: { coins: 100, rankPoints: 10 },
    [loserId]: { coins: 20, rankPoints: 2 },
  };

  // Update battle doc and distribute rewards atomically
  const battleRef = db.collection("battles").doc(battleId);
  const winnerRef = db.collection("users").doc(winnerId);
  const loserRef = db.collection("users").doc(loserId);

  await db.runTransaction(async (txn) => {
    txn.update(battleRef, {
      rounds,
      winnerId,
      rewards,
      status: "completed",
    });

    txn.update(winnerRef, {
      coins: admin.firestore.FieldValue.increment(100),
      rankPoints: admin.firestore.FieldValue.increment(10),
      battleWins: admin.firestore.FieldValue.increment(1),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    txn.update(loserRef, {
      coins: admin.firestore.FieldValue.increment(20),
      rankPoints: admin.firestore.FieldValue.increment(2),
      battleLosses: admin.firestore.FieldValue.increment(1),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { rounds, winnerId, rewards };
}
