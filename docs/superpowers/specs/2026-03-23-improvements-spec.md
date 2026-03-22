# Card Game — Improvements Spec (All 17 Features)

---

## 1. Gacha Pity System for Packs

### Data Model Addition: users/{userId}
| Field | Type | Description |
|-------|------|-------------|
| packPityCounter | number | Packs opened since last legendary (resets on legendary drop) |

### Logic (update openPack Cloud Function)
- Every pack opened increments `packPityCounter`
- At 90+ packs: legendary rate increases by 5% per pack over 90
- At 100 packs: guaranteed legendary (force one card to legendary)
- Reset counter when legendary drops naturally or via pity
- Display pity counter in pack store UI: "Pity: X/100"

---

## 2. Battle/Duel System

### Data Model: battles/{battleId}
| Field | Type | Description |
|-------|------|-------------|
| player1Id | string | Challenger |
| player2Id | string | Opponent |
| player1Deck | array | 5 cardIds |
| player2Deck | array | 5 cardIds |
| rounds | array | `[{ p1Card, p2Card, winner, damage }]` |
| winnerId | string | Winner userId |
| status | string | "matching", "in_progress", "completed" |
| rewards | map | `{ winnerId: { coins, rankPoints }, loserId: { coins } }` |
| createdAt | timestamp |

### Battle Mechanics
- Each player selects 5 cards from collection
- Auto-battle: cards fight 1v1 in sequence (5 rounds)
- **Type advantage triangle:** Monster > Spell > Hero > Monster (+30% power bonus)
- Higher effective power wins the round
- Best of 5 rounds wins the battle
- Winner: 100 coins + 10 rank points. Loser: 20 coins + 2 rank points
- Matchmaking: pair players with similar total deck power (±20%)

### Cloud Functions
- `findMatch(deckCardIds)` — queue player, find opponent, create battle
- `resolveBattle(battleId)` — auto-resolve all 5 rounds, distribute rewards

### Battle Screen
- Deck selection: pick 5 cards from collection
- [Find Match] button
- Battle animation: cards slide in from sides, clash, loser fades
- Results screen: round-by-round breakdown, rewards

### Ranking: users/{userId}
| Field | Type |
|-------|------|
| rankPoints | number |
| battleWins | number |
| battleLosses | number |

---

## 3. Card Trading (Direct Swap)

### Data Model: tradeOffers/{offerId}
| Field | Type | Description |
|-------|------|-------------|
| senderId | string | Who proposed |
| receiverId | string | Who receives |
| senderCardIds | array | Cards offered |
| receiverCardIds | array | Cards requested |
| status | string | "pending", "accepted", "rejected", "cancelled" |
| createdAt | timestamp |
| expiresAt | timestamp | 24h expiry |

### Cloud Functions
- `createTradeOffer(receiverId, myCardIds, theirCardIds)` — lock cards, create offer
- `respondToTrade(offerId, accept: boolean)` — swap cards or unlock
- `cancelTrade(offerId)` — sender cancels, unlock cards

### Trade Screen
- Search player by name
- Select cards to offer / request
- Pending trades list with accept/reject

---

## 4. VIP / Battle Pass

### Data Model: battlePass/{seasonId}
| Field | Type |
|-------|------|
| name | string |
| startAt | timestamp |
| endAt | timestamp |
| tiers | array | `[{ level, freeReward, premiumReward }]` |

### Data Model: users/{userId}
| Field | Type |
|-------|------|
| battlePassPremium | boolean |
| battlePassXp | number |
| battlePassTiersClaimed | array |

### Tiers (30 levels)
- Free track: coins, common/vip packs every 5 levels
- Premium track ($4.99/month): diamonds, exclusive cards, card backs, 2x daily rewards
- XP earned from: opening packs (+10), winning battles (+20), daily login (+5), upgrading (+5)

### Battle Pass Screen
- Horizontal scrolling tier track (free + premium rows)
- Current level + XP progress bar
- [Unlock Premium] button
- Claim buttons per tier

---

## 5. Card Fusion

### Mechanic
- Combine 3 cards of **same rarity** → 1 card of **next rarity** (guaranteed)
- Common×3 → VIP, VIP×3 → Diamond, Diamond×3 → Legendary
- Random card template from the combined cards' category
- Power = basePower × rarityMultiplier × average powerSeed of 3 cards
- Cost: 100/300/1000 coins per fusion

### Cloud Function: `fuseCards`
- Request: `{ cardIds: [id1, id2, id3] }`
- Validate: all same rarity, all owned, not locked, not max rarity
- Delete 3 cards, create 1 new card of next rarity
- Response: new card data

### Fusion Screen
- Select 3 cards of same rarity
- Preview: shows rarity upgrade + estimated power
- [Fuse] button with animation (3 cards merge into 1)

---

## 6. Guilds/Clans

### Data Model: guilds/{guildId}
| Field | Type |
|-------|------|
| name | string |
| description | string |
| leaderId | string |
| memberIds | array |
| maxMembers | number (default 30) |
| totalPower | number |
| level | number |
| createdAt | timestamp |

### Data Model: guilds/{guildId}/chat/{messageId}
| Field | Type |
|-------|------|
| senderId | string |
| senderName | string |
| message | string |
| createdAt | timestamp |

### users/{userId} addition
| Field | Type |
|-------|------|
| guildId | string? |

### Cloud Functions
- `createGuild(name, description)` — costs 500 diamonds
- `joinGuild(guildId)` / `leaveGuild()`
- `sendGuildMessage(message)`
- `kickMember(userId)` (leader only)
- Guild power = sum of all members' total card power

### Guild Screens
- Guild list: search, sorted by power
- Guild detail: members, total power, chat
- Create guild screen
- Guild leaderboard

---

## 7. Achievement System

### Data Model: users/{userId}/achievements/{achievementId}
| Field | Type |
|-------|------|
| achievementId | string |
| progress | number |
| completed | boolean |
| claimedAt | timestamp? |

### Achievements List
| ID | Name | Target | Reward |
|----|------|--------|--------|
| packs_10 | Pack Opener | Open 10 packs | 200 coins |
| packs_100 | Pack Master | Open 100 packs | 1000 coins + 20 diamonds |
| legendary_1 | First Legend | Own 1 legendary | 500 coins |
| legendary_5 | Legend Collector | Own 5 legendaries | 50 diamonds |
| battle_10 | Fighter | Win 10 battles | 300 coins |
| battle_100 | Champion | Win 100 battles | 100 diamonds |
| upgrade_10 | Upgrader | 10 successful upgrades | 500 coins |
| collection_50 | Collector | Own 50 cards | 20 diamonds |
| market_sell_5 | Merchant | Sell 5 cards on market | 300 coins |
| streak_7 | Dedicated | 7-day login streak | 10 diamonds |
| fusion_5 | Alchemist | Fuse 5 times | 500 coins |
| guild_join | Team Player | Join a guild | 200 coins |
| trade_5 | Trader | Complete 5 trades | 500 coins |
| power_5000 | Powerhouse | Reach 5000 total power | 30 diamonds |

### Cloud Function: `checkAchievements`
- Triggered after relevant actions (pack open, battle win, etc.)
- Updates progress, marks completed

### Achievements Screen
- Grid of achievement cards with progress bars
- [Claim] button for completed ones
- Categories: Collection, Battle, Social, Economy

---

## 8. Card Skins/Frames

### Data Model: cardFrames/{frameId}
| Field | Type |
|-------|------|
| name | string |
| imageUrl | string |
| type | string | "border", "animated", "seasonal" |
| price | map | `{ amount, currency }` |
| isLimited | boolean |

### users/{userId}/ownedFrames/{frameId}
| Field | Type |
|-------|------|
| acquiredAt | timestamp |

### users/{userId}/cards/{cardId} addition
| Field | Type |
|-------|------|
| frameId | string? |

### Frames Store
- List of available frames with preview
- Purchase with diamonds
- Apply to any card from card detail screen

---

## 9. Push Notifications

### Implementation (Firebase Cloud Messaging)

Store FCM tokens: `users/{userId}/fcmTokens/{tokenId}`

### Scheduled Notifications
| Trigger | Message | Time |
|---------|---------|------|
| Daily reward unclaimed | "Your daily reward is waiting!" | 18:00 local |
| Card sold on market | "Your [card] sold for [X] coins!" | Immediate |
| Trade offer received | "[Player] wants to trade with you!" | Immediate |
| Event starting | "New event: [name] starts now!" | Immediate |
| Battle pass tier reached | "You reached tier [X]! Claim rewards." | Immediate |
| Weekly leaderboard results | "You placed #[X] this week!" | Monday 01:00 |
| Guild message | "[Player]: [message]" | Immediate |

### Flutter: `firebase_messaging` package
- Request permission on first login
- Background + foreground handling
- Notification settings screen (toggle each type)

---

## 10. Sound & Haptics

### Sound Effects (Web Audio API for demo, audioplayers for Flutter)
| Action | Sound |
|--------|-------|
| Pack tap | Crinkle/rustle |
| Card flip | Swoosh |
| Common reveal | Soft chime |
| VIP reveal | Crystal ding |
| Diamond reveal | Magic sparkle |
| Legendary reveal | Epic fanfare |
| Upgrade success | Ascending chime + explosion |
| Upgrade fail | Descending buzz |
| Button tap | Click |
| Coin gain | Coin jingle |
| Battle hit | Impact thud |

### Background Music
- Home: Calm ambient loop
- Pack opening: Tension building
- Battle: Energetic combat music
- Volume control in settings

### Haptics (Flutter)
- Light: button taps, common cards
- Medium: VIP/Diamond reveals, upgrade attempt
- Heavy: Legendary reveal, upgrade success

---

## 11. Card Lore & Flavor Text

### cardTemplates/{templateId} additions
| Field | Type |
|-------|------|
| lore | string | Flavor text (1-2 sentences) |
| origin | string | "Ancient lands", "Shadow realm", etc. |
| artist | string | Credit (for UGC: creator name) |

### Lore Discovery
- Lore revealed when you own the card
- "Lore" tab in card detail showing flavor text
- Collection completion shows all lore for a category

---

## 12. Seasonal Themes

### Event types addition
- **Seasonal Pack:** Holiday-themed cards (Halloween, Christmas, Lunar New Year)
- **Seasonal Frame:** Limited card border
- **Seasonal UI:** Theme colors change (snow for winter, sakura for spring)

### Admin: Create Seasonal Event
- Set theme name, date range, special pack, frame reward
- Toggle UI theme overlay

---

## 13. Referral System

### Data Model: users/{userId} additions
| Field | Type |
|-------|------|
| referralCode | string | Unique 6-char code |
| referredBy | string? | Who referred them |
| referralCount | number | How many referred |

### Cloud Function: `applyReferral`
- New user enters referral code during onboarding
- Both users get: 500 coins + 1 free premium pack
- Max 20 referrals per user

### Referral Screen
- Your referral code (tap to copy)
- Share button (native share)
- Referral count + rewards earned

---

## 14. Analytics Dashboard (Admin)

### Admin Screen: Analytics
- **DAU/MAU** chart (line graph, 30 days)
- **Revenue:** diamond purchases by day
- **Engagement:** packs opened, upgrades attempted, battles played
- **Economy:** coins/diamonds in circulation, market transaction volume
- **Retention:** Day 1/7/30 retention %
- **Top cards:** most traded, most upgraded

### Data: analytics/{dateString}
| Field | Type |
|-------|------|
| dau | number |
| packsOpened | number |
| upgradesAttempted | number |
| upgradesSucceeded | number |
| battlesPlayed | number |
| marketTransactions | number |
| revenue | number |

### Cloud Function: `recordAnalytics`
- Scheduled daily, aggregates from user activity

---

## 15. Offline Queue

### Implementation
- Queue actions in local storage (Hive/SharedPreferences) when offline
- Actions: upgrade, sell, claim daily reward
- Sync queue on reconnect
- Show pending actions indicator
- Conflict resolution: server wins

---

## 16. Firestore Pagination

### Collection Screen
- Load 20 cards at a time
- Infinite scroll with `startAfter` cursor
- Cache loaded pages in Riverpod state

### Marketplace
- Load 15 listings at a time
- Search uses Firestore query with `where` + `orderBy` + `limit`

### Leaderboard
- Load top 50, then lazy-load more
- User's own rank fetched separately

---

## 17. Cloud Function Optimization

### Consolidation
- Group related functions: `pack-functions` (openPack), `card-functions` (upgrade, sell, fuse), `social-functions` (battle, trade, guild)
- Reduces cold starts by keeping related functions warm together

### Min Instances
- `openPack`: 1 min instance (most called)
- `resolveBattle`: 1 min instance (latency-sensitive)
- Others: 0 (scale to zero)

### Caching
- Cache card templates in function memory (read once, refresh every 5 min)
- Cache pack definitions similarly
