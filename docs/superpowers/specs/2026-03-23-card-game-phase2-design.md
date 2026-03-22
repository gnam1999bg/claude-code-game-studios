# Card Game — Phase 2 Design Spec

## Overview

Phase 2 adds user-generated content (UGC) and a peer-to-peer marketplace. Players can create custom cards that go through admin approval, and trade cards with other players through a marketplace.

**Depends on:** Phase 1 (complete)

---

## 1. User-Created Cards (UGC)

### Flow

```
Player creates card
  → Upload image + name + description
  → Card created with status "pending"
  → Admin reviews in admin panel
  → Approve: set rarity + power → card goes to player
  → Reject: player notified with reason
```

### Cloud Function: `createCard`

**Request:** `{ name: string, description: string, imageBase64: string }`

**Flow:**
1. Validate: name 3-50 chars, description 10-200 chars, image < 2MB
2. Charge creation fee: 10 diamonds
3. Upload image to Firebase Storage: `cards/user-created/{userId}/{cardId}.png`
4. Create document in `pendingCards/{cardId}`:
   - name, description, imageUrl, creatorId, creatorName
   - status: "pending"
   - createdAt: timestamp
5. Return cardId

**Response:** `{ cardId: string }`
**Errors:** `INSUFFICIENT_DIAMONDS`, `INVALID_INPUT`, `IMAGE_TOO_LARGE`

### Data Model: pendingCards/{cardId}

| Field | Type | Description |
|-------|------|-------------|
| name | string | Card name (3-50 chars) |
| description | string | Card description (10-200 chars) |
| imageUrl | string | Firebase Storage path |
| creatorId | string | User who created it |
| creatorName | string | Creator's display name |
| status | string | "pending", "approved", "rejected" |
| rejectionReason | string? | Why it was rejected |
| rarity | string? | Set by admin on approval |
| power | number? | Set by admin on approval |
| reviewedBy | string? | Admin who reviewed |
| reviewedAt | timestamp? | When reviewed |
| createdAt | timestamp | When created |

### Admin Approval

Cloud Function: `reviewCard` (admin only)

**Request:** `{ cardId: string, action: "approve" | "reject", rarity?: string, power?: number, reason?: string }`

**On approve:**
1. Create cardTemplate from pendingCard data (with admin-set rarity + power)
2. Create card instance in creator's collection
3. Update pendingCard status to "approved"
4. Card template becomes available in special "Community Pack"

**On reject:**
1. Update pendingCard status to "rejected" with reason
2. Refund 5 diamonds (half) to creator

### UGC Screen

- Form: name input, description textarea, image picker (camera + gallery)
- Image preview with crop
- Fee display: "10 diamonds"
- Submit button
- "My Submissions" tab showing pending/approved/rejected cards with status badges

---

## 2. Admin Panel

### Access Control

- Admin role stored in `users/{userId}` as `role: "admin"`
- Cloud Functions check `role === "admin"` via custom claims or Firestore lookup
- Admin panel accessible via /admin route (hidden from regular nav)

### Admin Screens

**Card Review Queue:**
- List of pending cards with image preview, name, creator
- Tap → review screen:
  - Full image, name, description, creator info
  - Rarity dropdown (common/vip/diamond/legendary)
  - Power input (number, guided by rarity range)
  - [Approve] [Reject] buttons
  - Rejection reason textarea (required for reject)

**User Management:**
- Search users by name/ID
- View user stats: cards, coins, diamonds, transactions
- Ban/unban user (sets `isBanned: true` on user doc)
- Banned users cannot: open packs, upgrade, trade, create cards

**Transaction Log:**
- List all marketplace transactions
- Filter by date, user, amount
- Shows: buyer, seller, card, price, fee, timestamp

### Data Model Addition: users/{userId}

| Field | Type | Description |
|-------|------|-------------|
| role | string | "player" or "admin" (default: "player") |
| isBanned | boolean | If true, all actions blocked |

---

## 3. Marketplace

### Flow

```
Seller lists card
  → Set price (coins)
  → Card locked, listing created
  → Other players browse/search
  → Buyer purchases
  → Coins transferred (minus 5% fee)
  → Card transferred to buyer
```

### Data Model: marketplace/{listingId}

| Field | Type | Description |
|-------|------|-------------|
| cardId | string | Card being sold |
| cardTemplateId | string | For display without loading card |
| cardName | string | Denormalized for search |
| cardRarity | string | Denormalized for filtering |
| cardPower | number | Denormalized for sorting |
| cardImageUrl | string | Denormalized for display |
| sellerId | string | Who's selling |
| sellerName | string | Seller display name |
| price | number | Price in coins |
| fee | number | Platform fee (5% of price, min 10 coins) |
| status | string | "active", "sold", "cancelled" |
| listedAt | timestamp | When listed |
| soldAt | timestamp? | When sold |
| buyerId | string? | Who bought |

### Cloud Functions

**`listCard`**
- Request: `{ cardId: string, price: number }`
- Validate: card exists, owned, not locked, price 10-1000000
- Lock card (`isLocked: true`)
- Create marketplace listing
- Response: `{ listingId: string }`
- Errors: `CARD_NOT_FOUND`, `CARD_LOCKED`, `INVALID_PRICE`, `USER_BANNED`

**`buyCard`**
- Request: `{ listingId: string }`
- Validate: listing active, buyer has funds, buyer != seller
- Atomic transaction:
  1. Deduct coins from buyer (price)
  2. Add coins to seller (price - fee)
  3. Transfer card: delete from seller's cards, create in buyer's cards
  4. Update listing status to "sold"
- Response: `{ cardId: string, pricePaid: number }`
- Errors: `LISTING_NOT_FOUND`, `INSUFFICIENT_FUNDS`, `CANNOT_BUY_OWN`, `USER_BANNED`

**`cancelListing`**
- Request: `{ listingId: string }`
- Validate: listing active, caller is seller
- Unlock card, update listing to "cancelled"
- Response: `{ success: true }`

### Marketplace Screen

- Search bar (by card name)
- Filter: rarity tabs (All/Common/VIP/Diamond/Legendary)
- Sort: Price Low→High, Price High→Low, Power, Recent
- Grid of listing cards showing: image, name, rarity badge, power, price, seller name
- Tap → listing detail:
  - Full card display
  - Seller info
  - Price + fee breakdown
  - [Buy Now] button with confirmation dialog
- "My Listings" tab: active listings with [Cancel] option

### Marketplace Fee

- 5% of sale price
- Minimum fee: 10 coins
- Fee goes to platform (not tracked per-user, just deducted)

---

## 4. Firestore Security Rules Update

Add rules for new collections:
```
pendingCards/{cardId}: read if authenticated, write false
marketplace/{listingId}: read if authenticated, write false
```

All writes through Cloud Functions only.

---

## 5. Navigation Update

Add to bottom nav or drawer:
- Marketplace tab (replace Profile in bottom nav, move Profile to drawer/settings)
- "Create Card" button on collection screen
- Admin panel: accessible via profile menu (admin only)

### Updated Bottom Navigation

```
[Home] [Packs] [Collection] [Market] [More]
                                       └→ Profile, Create Card, Admin (if admin)
```

---

## 6. Community Pack

- Auto-generated pack containing approved user-created cards
- Price: 300 coins
- 3 cards per pack
- Drop rates: same as Standard (70/20/9/1)
- Template pool: all approved UGC cards
- Shows creator name on card display
