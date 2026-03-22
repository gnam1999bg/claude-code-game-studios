# Card Game — Phase 3 Design Spec

## Overview

Phase 3 adds monetization (in-app purchase), competitive features (leaderboard), and engagement systems (events). This completes the full game loop.

**Depends on:** Phase 1 + 2 (complete)

---

## 1. In-App Purchase (Diamond Store)

### Packages

| Package | Diamonds | Price (USD) | Bonus |
|---------|----------|-------------|-------|
| Starter | 50 | $0.99 | — |
| Popular | 300 | $4.99 | +20 bonus |
| Best Value | 700 | $9.99 | +100 bonus |
| Mega | 1500 | $19.99 | +300 bonus |
| Ultimate | 4000 | $49.99 | +1000 bonus |

### Implementation

- Use `in_app_purchase` Flutter package
- Products configured in App Store Connect / Google Play Console
- Cloud Function: `verifyPurchase` validates receipt server-side
  - Google: verify with Google Play Developer API
  - Apple: verify with App Store Server API
  - On valid: grant diamonds to user
  - On invalid: reject, log suspicious activity

### Cloud Function: `verifyPurchase`

**Request:** `{ productId: string, receipt: string, platform: "android" | "ios" }`

**Flow:**
1. Verify receipt with platform API
2. Check not already processed (store transaction IDs in `purchases/{transactionId}`)
3. Grant diamonds to user
4. Log purchase in `purchases/` collection

**Response:** `{ diamonds: number, newBalance: number }`
**Errors:** `INVALID_RECEIPT`, `ALREADY_PROCESSED`, `PLATFORM_ERROR`

### Data Model: purchases/{transactionId}

| Field | Type | Description |
|-------|------|-------------|
| userId | string | Buyer |
| productId | string | Which package |
| diamonds | number | Amount granted |
| price | number | USD price |
| platform | string | "android" or "ios" |
| receipt | string | Platform receipt data |
| status | string | "completed", "refunded" |
| createdAt | timestamp | Purchase time |

### Diamond Store Screen

- List of packages with price, diamond amount, bonus badge
- "Best Value" / "Most Popular" highlight tags
- Purchase button per package
- Purchase flow: native IAP dialog → verify → grant → success animation
- Transaction history (expandable section)

---

## 2. Leaderboard

### Leaderboard Types

| Board | Metric | Reset |
|-------|--------|-------|
| Total Power | Sum of all card powers | Never |
| Collection | Unique card templates owned | Never |
| Legendary Count | Number of legendary cards | Never |
| Weekly Power | Power gained this week | Weekly (Monday 00:00 UTC) |

### Data Model: leaderboards/{boardId}/entries/{userId}

| Field | Type | Description |
|-------|------|-------------|
| userId | string | Player |
| displayName | string | Player name |
| score | number | Metric value |
| rank | number | Calculated rank |
| updatedAt | timestamp | Last update |

### Cloud Function: `updateLeaderboard`

- Triggered by Firestore write triggers (on card change, on upgrade, on pack open)
- Recalculates affected user's scores
- Updates rank (can use Firestore ordering for top 100)

### Cloud Function: `getLeaderboard`

- Request: `{ boardId: string, limit: number, offset: number }`
- Returns top N entries + user's own rank/score
- Response: `{ entries: [...], myRank: number, myScore: number }`

### Weekly Reset

- Scheduled Cloud Function (pub/sub cron): runs Monday 00:00 UTC
- Archives weekly board to `leaderboardArchives/{weekId}`
- Resets weekly entries
- Grants rewards to top players:
  - #1: 100 diamonds + exclusive border effect
  - #2-10: 50 diamonds
  - #11-50: 20 diamonds
  - #51-100: 5 diamonds

### Leaderboard Screen

- Tab bar: Total Power, Collection, Legendaries, Weekly
- Top 3 displayed with podium (gold/silver/bronze)
- Scrollable list below with rank, avatar, name, score
- "My Rank" sticky footer showing user's position
- Tap player → mini profile (cards, power, join date)
- Weekly tab shows countdown to reset + current rewards

---

## 3. Events System

### Event Types

**Limited Pack Event:**
- Special pack with exclusive cards (time-limited)
- Already supported by Phase 1 event pack system
- Just need admin tool to create/manage events

**Collection Challenge:**
- "Collect X cards of type Y within Z days"
- Reward: coins, diamonds, exclusive card
- Progress tracked per user

**Power Race:**
- "Reach total power X by date"
- Global progress bar
- Rewards at milestones

### Data Model: events/{eventId}

| Field | Type | Description |
|-------|------|-------------|
| name | string | Event name |
| description | string | Event description |
| type | string | "limited_pack", "collection_challenge", "power_race" |
| startAt | timestamp | Event start |
| endAt | timestamp | Event end |
| config | map | Event-specific config (targets, thresholds) |
| rewards | array | `[{ threshold: N, reward: { coins, diamonds, cardTemplateId } }]` |
| isActive | boolean | Currently running |
| bannerImageUrl | string? | Promotional image |

### Data Model: events/{eventId}/participants/{userId}

| Field | Type | Description |
|-------|------|-------------|
| userId | string | Participant |
| progress | number | Current progress value |
| rewardsClaimed | array | Threshold IDs already claimed |
| joinedAt | timestamp | When they joined |
| updatedAt | timestamp | Last progress update |

### Cloud Functions

**`joinEvent`**
- Request: `{ eventId: string }`
- Creates participant entry
- Response: `{ joined: true }`

**`claimEventReward`**
- Request: `{ eventId: string, threshold: number }`
- Validates progress >= threshold, not already claimed
- Grants reward
- Response: `{ reward: {...} }`

**`updateEventProgress`**
- Triggered automatically by card acquisition / power changes
- Updates participant progress

### Events Screen

- Active events banner carousel on home screen
- Dedicated events tab (accessible from home or more menu)
- Event detail: description, progress bar, rewards list with claim buttons
- Countdown timer to event end
- Past events archive (collapsed section)

---

## 4. Push Notifications

### Notification Types

| Trigger | Message |
|---------|---------|
| Card approved | "Your card [name] has been approved!" |
| Card rejected | "Your card [name] was not approved: [reason]" |
| Card sold | "Your [name] sold for [price] coins!" |
| Daily reward reminder | "Don't forget your daily reward!" (if not claimed by 18:00) |
| Event starting | "New event: [name] starts now!" |
| Event ending soon | "[name] ends in 24 hours!" |
| Weekly leaderboard results | "You placed #X this week!" |

### Implementation

- Firebase Cloud Messaging (FCM)
- Store FCM tokens in `users/{userId}/tokens/{tokenId}`
- Cloud Functions send notifications on triggers
- Flutter: `firebase_messaging` package
- Notification settings screen in Profile/More

---

## 5. Navigation Update

### Final Bottom Navigation

```
[Home] [Packs] [Collection] [Market] [More]
```

More menu items:
- Profile
- Create Card
- Events
- Leaderboard
- Diamond Store
- Notifications Settings
- Admin Panel (if admin)

### Home Screen Updates

- Add events banner carousel at top
- Add leaderboard preview card (your rank + top 3)
- Add "Diamond Store" promotion banner

---

## 6. Admin Panel Additions

- **Event Management:** Create/edit/delete events, set rewards, view participation
- **Purchase Log:** View all diamond purchases, refund capability
- **Leaderboard Override:** Manual score adjustment if needed
- **Analytics Dashboard:** Daily active users, revenue, packs opened, upgrades done
