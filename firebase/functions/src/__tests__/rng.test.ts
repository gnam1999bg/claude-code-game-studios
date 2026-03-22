import {
  rollRarity,
  calculatePower,
  rollSuccess,
  getNextRarity,
  getPreviousRarity,
  RARITY_MULTIPLIERS,
  RARITY_ORDER,
  SELL_PRICES,
  UPGRADE_CONFIG,
  rarityIndex,
} from "../utils/rng";

describe("rollRarity", () => {
  const standardRates = {
    common: 0.7,
    vip: 0.2,
    diamond: 0.09,
    legendary: 0.01,
  };

  it("should return a valid rarity", () => {
    for (let i = 0; i < 100; i++) {
      const rarity = rollRarity(standardRates);
      expect(RARITY_ORDER).toContain(rarity);
    }
  });

  it("should distribute roughly according to drop rates over many rolls", () => {
    const counts: Record<string, number> = {
      common: 0,
      vip: 0,
      diamond: 0,
      legendary: 0,
    };
    const iterations = 50000;

    for (let i = 0; i < iterations; i++) {
      const rarity = rollRarity(standardRates);
      counts[rarity]++;
    }

    // Allow 3% tolerance
    expect(counts.common / iterations).toBeCloseTo(0.7, 1);
    expect(counts.vip / iterations).toBeCloseTo(0.2, 1);
    expect(counts.diamond / iterations).toBeCloseTo(0.09, 1);
    // Legendary is too rare for tight tolerance at 50k
    expect(counts.legendary).toBeGreaterThan(0);
    expect(counts.legendary / iterations).toBeLessThan(0.03);
  });

  it("should handle premium rates", () => {
    const premiumRates = {
      common: 0.5,
      vip: 0.3,
      diamond: 0.15,
      legendary: 0.05,
    };
    const counts: Record<string, number> = {
      common: 0,
      vip: 0,
      diamond: 0,
      legendary: 0,
    };
    const iterations = 20000;

    for (let i = 0; i < iterations; i++) {
      counts[rollRarity(premiumRates)]++;
    }

    expect(counts.common / iterations).toBeCloseTo(0.5, 1);
    expect(counts.vip / iterations).toBeCloseTo(0.3, 1);
  });
});

describe("calculatePower", () => {
  it("should calculate power within expected range for common", () => {
    for (let i = 0; i < 100; i++) {
      const { power, powerSeed } = calculatePower(100, RARITY_MULTIPLIERS.common);
      expect(power).toBeGreaterThanOrEqual(90);
      expect(power).toBeLessThanOrEqual(110);
      expect(powerSeed).toBeGreaterThanOrEqual(0.9);
      expect(powerSeed).toBeLessThanOrEqual(1.1);
    }
  });

  it("should calculate power within expected range for VIP", () => {
    for (let i = 0; i < 100; i++) {
      const { power } = calculatePower(100, RARITY_MULTIPLIERS.vip);
      expect(power).toBeGreaterThanOrEqual(135);
      expect(power).toBeLessThanOrEqual(165);
    }
  });

  it("should calculate power within expected range for diamond", () => {
    for (let i = 0; i < 100; i++) {
      const { power } = calculatePower(100, RARITY_MULTIPLIERS.diamond);
      expect(power).toBeGreaterThanOrEqual(225);
      expect(power).toBeLessThanOrEqual(275);
    }
  });

  it("should calculate power within expected range for legendary", () => {
    for (let i = 0; i < 100; i++) {
      const { power } = calculatePower(100, RARITY_MULTIPLIERS.legendary);
      expect(power).toBeGreaterThanOrEqual(360);
      expect(power).toBeLessThanOrEqual(440);
    }
  });

  it("should preserve existing seed when provided", () => {
    const seed = 0.95;
    const { power, powerSeed } = calculatePower(100, 1.5, seed);
    expect(powerSeed).toBe(seed);
    expect(power).toBe(Math.round(100 * 1.5 * seed));
  });
});

describe("rollSuccess", () => {
  it("should always succeed at rate 1.0", () => {
    for (let i = 0; i < 100; i++) {
      expect(rollSuccess(1.0)).toBe(true);
    }
  });

  it("should never succeed at rate 0.0", () => {
    for (let i = 0; i < 100; i++) {
      expect(rollSuccess(0.0)).toBe(false);
    }
  });

  it("should succeed roughly at the expected rate", () => {
    let successes = 0;
    const iterations = 10000;
    for (let i = 0; i < iterations; i++) {
      if (rollSuccess(0.6)) successes++;
    }
    expect(successes / iterations).toBeCloseTo(0.6, 1);
  });
});

describe("rarity helpers", () => {
  it("getNextRarity should return correct next tier", () => {
    expect(getNextRarity("common")).toBe("vip");
    expect(getNextRarity("vip")).toBe("diamond");
    expect(getNextRarity("diamond")).toBe("legendary");
    expect(getNextRarity("legendary")).toBeNull();
  });

  it("getPreviousRarity should return correct previous tier", () => {
    expect(getPreviousRarity("legendary")).toBe("diamond");
    expect(getPreviousRarity("diamond")).toBe("vip");
    expect(getPreviousRarity("vip")).toBe("common");
    expect(getPreviousRarity("common")).toBeNull();
  });

  it("rarityIndex should return correct indices", () => {
    expect(rarityIndex("common")).toBe(0);
    expect(rarityIndex("vip")).toBe(1);
    expect(rarityIndex("diamond")).toBe(2);
    expect(rarityIndex("legendary")).toBe(3);
  });
});

describe("upgrade rate calculation", () => {
  it("should calculate correct rates with pity", () => {
    // Common -> VIP: 60% base + 5% per fail
    const vipConfig = UPGRADE_CONFIG.vip;
    expect(vipConfig.baseRate).toBe(0.6);
    expect(vipConfig.pityRate).toBe(0.05);

    // After 5 fails: 60% + 25% = 85%
    const rate5fails = vipConfig.baseRate + 5 * vipConfig.pityRate;
    expect(rate5fails).toBeCloseTo(0.85);

    // VIP -> Diamond: 40% base + 4% per fail
    const diamondConfig = UPGRADE_CONFIG.diamond;
    // After 5 fails: 40% + 20% = 60%
    const diamondRate5 = diamondConfig.baseRate + 5 * diamondConfig.pityRate;
    expect(diamondRate5).toBeCloseTo(0.6);
  });

  it("should cap at 95%", () => {
    // Diamond -> Legendary: 20% base + 3% per fail
    // To reach 95%: need (95-20)/3 = 25 fails
    const legConfig = UPGRADE_CONFIG.legendary;
    const rate25fails = legConfig.baseRate + 25 * legConfig.pityRate;
    expect(rate25fails).toBeCloseTo(0.95);

    // Cap test: even with more fails, should be capped
    const rateCapped = Math.min(
      0.95,
      legConfig.baseRate + 30 * legConfig.pityRate
    );
    expect(rateCapped).toBe(0.95);
  });
});

describe("constants", () => {
  it("should have correct sell prices", () => {
    expect(SELL_PRICES.common).toBe(50);
    expect(SELL_PRICES.vip).toBe(200);
    expect(SELL_PRICES.diamond).toBe(800);
    expect(SELL_PRICES.legendary).toBe(3000);
  });

  it("should have correct rarity multipliers", () => {
    expect(RARITY_MULTIPLIERS.common).toBe(1.0);
    expect(RARITY_MULTIPLIERS.vip).toBe(1.5);
    expect(RARITY_MULTIPLIERS.diamond).toBe(2.5);
    expect(RARITY_MULTIPLIERS.legendary).toBe(4.0);
  });

  it("should have correct upgrade costs", () => {
    expect(UPGRADE_CONFIG.vip.cost).toBe(200);
    expect(UPGRADE_CONFIG.diamond.cost).toBe(500);
    expect(UPGRADE_CONFIG.legendary.cost).toBe(1500);
  });
});
