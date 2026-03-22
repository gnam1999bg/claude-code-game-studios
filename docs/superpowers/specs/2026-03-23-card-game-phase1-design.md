# Card Game — Phase 1 Design Spec

## Overview

A card collecting/trading game app where players collect cards through packs, upgrade them through a risk/reward system, and manage their collection. Phase 1 covers: Pack Opening, Collection, and Upgrade systems.

**Platform:** Flutter (Mobile iOS/Android + Web)
**Backend:** Firebase (Firestore + Auth + Cloud Functions + Storage)
**UI Style:** Modern / Minimalist (Pokemon TCG Pocket inspired)
**Template:** claude-code-game-studios

---

## 1. Architecture

### System Overview

```
Flutter App (Mobile + Web)
  ├── Features: Collection, Pack Opening, Upgrade, Home, Auth
  ├── State Management: Riverpod (listen Firestore real-time)
  └── Firebase SDK
        ├── Firestore (all data)
        ├── Auth (Google + Phone)
        ├── Storage (card images)
        └── Cloud Functions (server-side game logic)
```

### Design Principles

- **Client = UI only.** No critical game logic on client.
- **Cloud Functions** handle all cheat-sensitive operations: pack opening (RNG), upgrades, daily rewards.
- **Firestore Security Rules** enforce read-only for cards/coins — users cannot write directly.
- **Riverpod** manages state, listens to Firestore snapshots for real-time updates.

### Flutter Project Structure

```
lib/
├── main.dart
├── app/                  # App config, routing, theme
├── features/
│   ├── auth/             # Login/register
│   ├── collection/       # Card collection grid + detail
│   ├── pack/             # Pack store + opening animation
│   ├── upgrade/          # Upgrade screen + animation
│   └── home/             # Dashboard, daily reward
├── shared/
│   ├── models/           # Data models (Card, Pack, User, Item)
│   ├── providers/        # Global Riverpod providers
│   ├── services/         # Firebase service wrappers
│   └── widgets/          # Shared UI components (card widget, rarity badge)
```

---

## 2. Data Model (Firestore)

### users/{userId}

| Field | Type | Description |
|-------|------|-------------|
| displayName | string | Player display name |
| authProvider | string | "google" or "phone" |
| coins | number | Free currency |
| diamonds | number | Premium currency |
| dailyUpgradesUsed | number | Resets daily |
| dailyUpgradesResetAt | timestamp | When daily counter resets |
| dailyRewardLastClaimed | timestamp | Last daily reward claim |
| dailyRewardStreak | number | Consecutive days claimed |
| pityCounter | map | `{ "vip": 0, "diamond": 0, "legendary": 0 }` — fail count per upgrade tier |
| dailyExtraUpgradesBought | number | Extra upgrade attempts purchased today (max 5) |
| createdAt | timestamp | Account creation |
| updatedAt | timestamp | Last modification |

### users/{userId}/cards/{cardId}

| Field | Type | Description |
|-------|------|-------------|
| cardTemplateId | string | Reference to cardTemplates collection |
| rarity | string | "common", "vip", "diamond", "legendary" |
| power | number | Card power value |
| obtainedFrom | string | "pack_standard", "pack_premium", "pack_event", "upgrade" |
| powerSeed | number | Random factor 0.9–1.1, preserved on upgrade |
| obtainedAt | timestamp | When card was obtained |
| isLocked | boolean | If true, cannot sell or upgrade |

### cardTemplates/{templateId}

| Field | Type | Description |
|-------|------|-------------|
| name | string | Card name |
| description | string | Card description |
| imageUrl | string | Firebase Storage path |
| baseRarity | string | Default rarity |
| basePower | number | Base power before multiplier |
| category | string | "monster", "spell", "hero" |
| isActive | boolean | Available in packs |
| createdAt | timestamp | Creation time |

### packs/{packId}

| Field | Type | Description |
|-------|------|-------------|
| name | string | Pack display name |
| type | string | "standard", "premium", "event" |
| price | map | `{ amount: N, currency: "coins"/"diamonds" }` |
| cardsPerPack | number | Cards per opening |
| dropRates | map | `{ common: 0.70, vip: 0.20, diamond: 0.09, legendary: 0.01 }` |
| availableFrom | timestamp? | Event pack start (null = always) |
| availableUntil | timestamp? | Event pack end (null = always) |
| isActive | boolean | Currently available |
| templatePool | string[] | Card template IDs that can drop |

### items/{itemId}

| Field | Type | Description |
|-------|------|-------------|
| name | string | Item name |
| type | string | "protection" or "boost" |
| effect | map | Protection: `{ preventDowngrade: true }`, Boost: `{ bonusPercent: N, targetUpgrade: "..." }` |
| price | map | `{ amount: N, currency: "diamonds" }` |
| isActive | boolean | Available for purchase |

### users/{userId}/inventory/{itemId}

| Field | Type | Description |
|-------|------|-------------|
| itemId | string | Reference to items collection |
| quantity | number | How many owned |
| acquiredAt | timestamp | When first acquired |

---

## 3. Pack System

### Pack Types

| Pack | Price | Cards | Drop Rates (C/V/D/L) | Notes |
|------|-------|-------|-----------------------|-------|
| Standard | 500 coins | 5 | 70/20/9/1 | Always available |
| Premium | 50 diamonds | 5 | 50/30/15/5 | Always available, better rates |
| Event | 30 diamonds | 3 | 40/35/20/5 | Time-limited, exclusive template pool |

### Duplicate Cards

Duplicates are allowed. Each pack opening creates new card instances — a player can own multiple copies of the same cardTemplate at different rarities/power levels. This enables:
- Upgrading one copy while keeping another as backup
- Selling duplicates for coins
- Collection completion tracks unique templates owned

### Template-Rarity Mapping

Each cardTemplate has a `baseRarity`, but cards can exist at **any rarity**. When a pack drops a card:
1. Roll rarity first (using pack's dropRates)
2. Filter templatePool to templates where `baseRarity <= rolledRarity`
3. If no templates match the rolled rarity, downgrade to the next available rarity with templates
4. Random select from filtered pool

This means a "common" base template can drop as VIP/Diamond/Legendary with upgraded stats. A "legendary" base template only drops when legendary rarity is rolled.

### Opening Flow (Cloud Function: `openPack`)

1. **Validate:** User has enough currency, pack is active (event packs check time window)
2. **Deduct currency** (atomic transaction)
3. **Generate cards** (server-side RNG):
   - Roll rarity per card using pack's dropRates
   - Filter templatePool by baseRarity <= rolledRarity; fallback to next lower rarity if empty
   - Random select cardTemplate from filtered pool
   - Calculate power: `basePower × rarityMultiplier × (1 ± 10% random)`
   - Store the random factor as `powerSeed` on the card (float 0.9–1.1)
4. **Write cards** to `users/{userId}/cards/`
5. **Return results** to client for animation

### Rarity Power Multipliers

| Rarity | Multiplier | Power Range (base 100) |
|--------|-----------|----------------------|
| Common | 1.0x | 90–110 |
| VIP | 1.5x | 135–165 |
| Diamond | 2.5x | 225–275 |
| Legendary | 4.0x | 360–440 |

### Quick Sell (post-opening)

| Rarity | Sell Price |
|--------|-----------|
| Common | 50 coins |
| VIP | 200 coins |
| Diamond | 800 coins |
| Legendary | 3,000 coins |

### Quick Sell Rules

- Cards can be sold at any time from Collection (not just after pack opening)
- Locked cards (`isLocked: true`) cannot be sold
- Sell prices are the same whether from pack opening or collection
- Quick Sell is processed via Cloud Function `sellCard`: validate ownership + not locked → delete card + add coins

### Anti-Cheat

- RNG runs entirely on Cloud Functions — client receives results only after server commits
- Rate limiting: max 20 packs/minute/user
- Atomic transactions: deduct currency + create cards in single batch; rollback on failure
- Drop rates validation: `dropRates` values must sum to 1.0 (validated on pack creation/update)

---

## 4. Upgrade System

### Rates & Costs

| Upgrade | Base Rate | Cost | Pity Bonus/Fail |
|---------|-----------|------|-----------------|
| Common → VIP | 60% | 200 coins | +5% per fail |
| VIP → Diamond | 40% | 500 coins | +4% per fail |
| Diamond → Legendary | 20% | 1,500 coins | +3% per fail |

### Upgrade Flow (Cloud Function: `upgradeCard`)

1. **Validate:** Check daily limit (base 5 + purchased extras via `dailyExtraUpgradesBought < 5`), enough coins, items exist in inventory. If over base limit, deduct 10 diamonds for extra attempt.
2. **Calculate final rate:** `baseRate + (pityCounter × pityRate) + boostBonus` (capped at 95%)
3. **Roll RNG on server**
4. **On success:**
   - Upgrade card rarity by 1 tier
   - Recalculate power: `basePower × newRarityMultiplier × powerSeed` (powerSeed preserved from original drop, no re-roll)
   - Reset pityCounter for this tier
   - Deduct coins + consume items
5. **On failure:**
   - Roll again: 50% keep current / 50% downgrade
   - If downgrade + Protection item active → keep current instead
   - Increment pityCounter for this tier
   - Deduct coins (lost) + consume items (lost)
6. **Update dailyUpgradesUsed**
7. **Return result** to client for animation

### Pity System

- Each fail increments `pityCounter[targetRarity]`
- Bonus = pityCounter × pityRate per tier
- Example: 5 fails at VIP→Diamond = 40% + (5 × 4%) = **60%**
- Resets to 0 on success
- Hard cap at **95%** — always 5% risk

### Items

| Item | Price | Effect |
|------|-------|--------|
| Shield (Protection) | 20 diamonds | If fail + roll downgrade → keep current instead |
| Lucky Charm (+10%) | 10 diamonds | +10% success rate |
| Super Charm (+20%) | 25 diamonds | +20% success rate |

### Daily Limits

- **5 upgrades/day** (resets at 00:00 UTC)
- Extra attempts: 10 diamonds/attempt, max 5 extra/day

### Anti-Cheat

- All RNG + validation on Cloud Functions
- Rate limit: max 1 upgrade request per 2 seconds per user
- Atomic transaction: deduct coins + consume items + update card in single batch

---

## 5. Daily Reward System

### Streak Rewards

| Day | Reward |
|-----|--------|
| 1 | 100 coins |
| 2 | 150 coins |
| 3 | 200 coins + 1 Lucky Charm |
| 4 | 300 coins |
| 5 | 500 coins |
| 6 | 500 coins + 1 Shield |
| 7 | 1,000 coins + 5 diamonds |

- A "day" is defined as a UTC calendar day (00:00–23:59 UTC)
- Streak resets if a full UTC day passes without claiming
- Cycles back to Day 1 after Day 7
- Processed via Cloud Function `claimDailyReward`:
  1. Validate: not already claimed today (compare `dailyRewardLastClaimed` to current UTC date)
  2. Determine streak day (increment or reset to 1)
  3. Grant rewards: add coins to user, write items to `users/{userId}/inventory/` (create or increment quantity)
  4. Update `dailyRewardLastClaimed` and `dailyRewardStreak`
  5. Also reset `dailyUpgradesUsed` and `dailyExtraUpgradesBought` to 0 if new UTC day

---

## 6. UI/UX Design

### Color Palette

| Element | Color | Hex |
|---------|-------|-----|
| Background | Dark navy | #0F1923 |
| Surface | Card bg | #1A2633 |
| Primary | Light blue | #4FC3F7 |
| Secondary | Gold | #FFD54F |
| Accent | Purple | #E040FB |
| Text Primary | White | #FFFFFF |
| Text Secondary | Muted | #8899AA |
| Success | Green | #66BB6A |
| Error | Red | #EF5350 |

### Rarity Colors

| Rarity | Color | Hex |
|--------|-------|-----|
| Common | Grey | #B0BEC5 |
| VIP | Blue | #4FC3F7 |
| Diamond | Purple | #E040FB |
| Legendary | Gold | #FFD54F |

### Screens

**Navigation:** Bottom tab bar with 4 tabs: Home, Pack Store, Collection, Profile

#### Home Screen
- Top bar: coins + diamonds display
- Daily reward card with streak counter + claim button
- Daily upgrade counter (X/5 remaining)
- Recent cards horizontal scroll
- Featured/event pack banner

#### Pack Store Screen
- Event pack highlighted at top with countdown timer
- Standard + Premium packs in grid below
- Expandable drop rates section (transparency)

#### Pack Opening Animation
- Tap-to-open interaction on 3D pack
- Cards reveal one by one with flip animation
- Rarity-scaled effects: common (simple flip), VIP (blue glow), diamond (purple rays), legendary (full-screen golden explosion)
- Post-reveal: Quick Sell / Keep All buttons

#### Collection Screen
- Header: card count (owned/total)
- Filter tabs: All, Common, VIP, Diamond, Legendary
- Sort dropdown: Power, Rarity, Recent
- 3-column card grid with rarity-colored borders
- Tap card → detail view

#### Card Detail / Upgrade Screen
- Full card art display
- Card stats: name, power, rarity
- Upgrade section: success rate (with pity bonus shown), cost
- Item toggles: Shield, Lucky Charm (with inventory count)
- Action buttons: Upgrade, Quick Sell, Lock Card

### Animations & Polish

- **Page transitions:** Horizontal slide between tabs, slide-up for detail views
- **Card flip:** 3D Transform animation during pack opening
- **Rarity glow:** Animated BoxShadow with rarity color
- **Upgrade result:** Particle shimmer/sparkle effects (lightweight)
- **Haptic feedback:** Light tap for common, heavy for legendary (mobile only)

### Responsive (Web)

- Mobile: single column layout as designed
- Tablet/Web: grid expands to 4-6 columns, pack store uses wider horizontal layout
- Max content width: 600px centered

---

## 7. Authentication

### Supported Providers

- **Google Sign-In** (Firebase Auth)
- **Phone Number** (Firebase Auth with SMS verification)

### Flow

1. App launch → check Firebase Auth state
2. If not logged in → show login screen with Google + Phone options
3. On first login → create user document in Firestore with default values:
   - coins: 500, diamonds: 10 (starter bonus)
   - dailyUpgradesUsed: 0, dailyExtraUpgradesBought: 0
   - dailyUpgradesResetAt: null, dailyRewardLastClaimed: null
   - dailyRewardStreak: 0
   - pityCounter: { "vip": 0, "diamond": 0, "legendary": 0 }
4. Grant 1 free Standard Pack (written to a `users/{userId}/pendingRewards` subcollection, claimed on Home screen)
5. On subsequent logins → load user data from Firestore

### New Player First-Time Experience

1. Account created → receives 500 coins + 10 diamonds + 1 free Standard Pack
2. Tutorial overlay guides player to open their free pack
3. After opening, tutorial points to Collection to view cards
4. 500 coins is enough for 1 more Standard Pack (500 coins), giving immediate engagement

---

## 8. Firestore Security Rules

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users: read own doc, no direct write (Cloud Functions only)
    match /users/{userId} {
      allow read: if request.auth != null && request.auth.uid == userId;
      allow write: if false; // Cloud Functions only

      // Cards: read own, no direct write
      match /cards/{cardId} {
        allow read: if request.auth != null && request.auth.uid == userId;
        allow write: if false;
      }

      // Inventory: read own, no direct write
      match /inventory/{itemId} {
        allow read: if request.auth != null && request.auth.uid == userId;
        allow write: if false;
      }

      // Pending rewards: read own
      match /pendingRewards/{rewardId} {
        allow read: if request.auth != null && request.auth.uid == userId;
        allow write: if false;
      }
    }

    // Card templates: public read
    match /cardTemplates/{templateId} {
      allow read: if request.auth != null;
      allow write: if false; // Admin SDK only
    }

    // Packs: public read
    match /packs/{packId} {
      allow read: if request.auth != null;
      allow write: if false;
    }

    // Items: public read
    match /items/{itemId} {
      allow read: if request.auth != null;
      allow write: if false;
    }
  }
}
```

**Key:** All writes go through Cloud Functions (Admin SDK bypasses rules). Client is read-only.

---

## 9. Cloud Function API Contracts

### `openPack`
- **Request:** `{ packId: string }`
- **Response (success):** `{ cards: [{ cardId, cardTemplateId, name, imageUrl, rarity, power }] }`
- **Errors:** `{ error: string, code: string }`
  - `INSUFFICIENT_FUNDS` — not enough coins/diamonds
  - `PACK_NOT_AVAILABLE` — pack inactive or event expired
  - `RATE_LIMITED` — too many requests

### `upgradeCard`
- **Request:** `{ cardId: string, useProtection?: boolean, useBoost?: string (itemId) }`
- **Response (success):** `{ success: boolean, newRarity?: string, newPower?: number, downgraded?: boolean, protectionUsed?: boolean }`
- **Errors:**
  - `DAILY_LIMIT_REACHED` — no attempts left and no diamonds for extra
  - `INSUFFICIENT_FUNDS` — not enough coins or diamonds
  - `ITEM_NOT_FOUND` — protection/boost item not in inventory
  - `CARD_NOT_FOUND` — card doesn't exist or not owned
  - `CARD_LOCKED` — card is locked
  - `MAX_RARITY` — card already legendary

### `claimDailyReward`
- **Request:** `{}` (userId from auth token)
- **Response:** `{ day: number, rewards: { coins?: number, diamonds?: number, items?: [{ name, quantity }] } }`
- **Errors:**
  - `ALREADY_CLAIMED` — already claimed today

### `sellCard`
- **Request:** `{ cardId: string }`
- **Response:** `{ coinsReceived: number }`
- **Errors:**
  - `CARD_NOT_FOUND` — card doesn't exist
  - `CARD_LOCKED` — card is locked

---

## 10. Profile Screen

### Display
- User avatar (from Google account or default)
- Display name
- Account stats: total cards, highest rarity card, total power
- Currency: coins + diamonds
- Daily reward streak indicator
- Settings button (future: language, notifications)

### Functionality (Phase 1)
- View-only stats dashboard
- Sign out button
- No editing profile in Phase 1

---

## 11. Offline Handling

- Firestore offline persistence enabled for mobile
- Users can browse their collection offline (cached data)
- All actions requiring Cloud Functions (open pack, upgrade, sell, claim reward) require connectivity
- Show "No connection" banner when offline with disabled action buttons

---

## 12. Testing Strategy

### Unit Tests
- Pack drop rate distribution (run 10,000 simulations, verify within expected range)
- Upgrade probability calculation (base + pity + boost)
- Power calculation (multiplier + random range)

### Integration Tests
- Cloud Function: openPack end-to-end (deduct currency → generate cards → verify in Firestore)
- Cloud Function: upgradeCard end-to-end (deduct → roll → update card)
- Daily reward: claim, streak increment, streak reset

### Widget Tests
- Card display widget with different rarities
- Pack opening animation flow
- Collection grid filtering and sorting

### Anti-Cheat Tests
- Verify client cannot write directly to cards collection
- Verify rate limiting works
- Verify atomic transaction rollback on partial failure

---

## 13. Phase 1 Scope Boundaries

### In Scope
- User authentication (Google + Phone)
- Pack store with 3 pack types (Standard, Premium, Event)
- Pack opening with animation
- Card collection with filtering/sorting
- Card upgrade system with pity + protection items
- Daily rewards with streak
- Coin + Diamond currency display
- Basic profile screen

### Out of Scope (Phase 2+)
- User-generated cards + admin approval
- Marketplace (P2P trading)
- In-app purchase (real money → diamonds)
- Leaderboard
- Events system (beyond event packs)
- Social features
- Push notifications
