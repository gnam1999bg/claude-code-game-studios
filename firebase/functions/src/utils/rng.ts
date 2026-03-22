/**
 * RNG utilities for card game. All randomness runs server-side only.
 */

export const RARITY_ORDER: readonly string[] = [
  "common",
  "vip",
  "diamond",
  "legendary",
] as const;

export const RARITY_MULTIPLIERS: Record<string, number> = {
  common: 1.0,
  vip: 1.5,
  diamond: 2.5,
  legendary: 4.0,
};

export const SELL_PRICES: Record<string, number> = {
  common: 50,
  vip: 200,
  diamond: 800,
  legendary: 3000,
};

export const UPGRADE_CONFIG: Record<
  string,
  { baseRate: number; cost: number; pityRate: number }
> = {
  vip: { baseRate: 0.6, cost: 200, pityRate: 0.05 },
  diamond: { baseRate: 0.4, cost: 500, pityRate: 0.04 },
  legendary: { baseRate: 0.2, cost: 1500, pityRate: 0.03 },
};

/**
 * Weighted random selection of a rarity based on drop rates.
 * dropRates: e.g. { common: 0.70, vip: 0.20, diamond: 0.09, legendary: 0.01 }
 */
export function rollRarity(dropRates: Record<string, number>): string {
  const roll = Math.random();
  let cumulative = 0;
  for (const rarity of RARITY_ORDER) {
    cumulative += dropRates[rarity] ?? 0;
    if (roll < cumulative) {
      return rarity;
    }
  }
  // Fallback to last rarity with a rate (handles floating-point edge case)
  for (let i = RARITY_ORDER.length - 1; i >= 0; i--) {
    if ((dropRates[RARITY_ORDER[i]] ?? 0) > 0) {
      return RARITY_ORDER[i];
    }
  }
  return "common";
}

/**
 * Calculate card power from base power, rarity multiplier, and a random seed.
 * Returns { power, powerSeed } where powerSeed is in [0.9, 1.1].
 */
export function calculatePower(
  basePower: number,
  rarityMultiplier: number,
  existingSeed?: number
): { power: number; powerSeed: number } {
  const powerSeed = existingSeed ?? 0.9 + Math.random() * 0.2;
  const power = Math.round(basePower * rarityMultiplier * powerSeed);
  return { power, powerSeed };
}

/**
 * Simple boolean RNG check against a success rate (0-1).
 */
export function rollSuccess(rate: number): boolean {
  return Math.random() < rate;
}

/**
 * Get the next rarity tier above the given one, or null if already max.
 */
export function getNextRarity(rarity: string): string | null {
  const idx = RARITY_ORDER.indexOf(rarity);
  if (idx < 0 || idx >= RARITY_ORDER.length - 1) return null;
  return RARITY_ORDER[idx + 1];
}

/**
 * Get the previous rarity tier below the given one, or null if already min.
 */
export function getPreviousRarity(rarity: string): string | null {
  const idx = RARITY_ORDER.indexOf(rarity);
  if (idx <= 0) return null;
  return RARITY_ORDER[idx - 1];
}

/**
 * Get rarity index for comparison (higher = rarer).
 */
export function rarityIndex(rarity: string): number {
  return RARITY_ORDER.indexOf(rarity);
}
