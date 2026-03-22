# Card Game Phase 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a card collecting game with pack opening, collection management, and card upgrade systems using Flutter + Firebase.

**Architecture:** Flutter multi-platform app (Mobile + Web) with Firebase backend. All game logic (RNG, upgrades, rewards) runs on Cloud Functions. Client is UI-only with Riverpod state management listening to Firestore real-time snapshots.

**Tech Stack:** Flutter 3.x, Dart, Firebase (Firestore, Auth, Cloud Functions, Storage), Riverpod, TypeScript (Cloud Functions)

**Spec:** `docs/superpowers/specs/2026-03-23-card-game-phase1-design.md`

---

## File Structure

```
card_game/                         # Flutter project root
├── pubspec.yaml
├── lib/
│   ├── main.dart                  # App entry point
│   ├── app/
│   │   ├── app.dart               # MaterialApp + GoRouter setup
│   │   ├── theme.dart             # Dark theme, rarity colors
│   │   └── router.dart            # Route definitions
│   ├── features/
│   │   ├── auth/
│   │   │   ├── auth_provider.dart       # Auth state (Riverpod)
│   │   │   └── login_screen.dart        # Google + Phone login UI
│   │   ├── home/
│   │   │   ├── home_screen.dart         # Dashboard
│   │   │   ├── daily_reward_card.dart   # Daily reward widget
│   │   │   └── home_provider.dart       # Home state
│   │   ├── pack/
│   │   │   ├── pack_store_screen.dart   # Pack store UI
│   │   │   ├── pack_opening_screen.dart # Pack opening animation
│   │   │   ├── pack_provider.dart       # Pack state
│   │   │   └── widgets/
│   │   │       ├── pack_card.dart       # Single pack display
│   │   │       └── card_reveal.dart     # Card flip animation
│   │   ├── collection/
│   │   │   ├── collection_screen.dart   # Card grid
│   │   │   ├── card_detail_screen.dart  # Card detail + upgrade
│   │   │   ├── collection_provider.dart # Collection state
│   │   │   └── widgets/
│   │   │       ├── card_tile.dart       # Grid card widget
│   │   │       └── rarity_badge.dart    # Rarity indicator
│   │   ├── upgrade/
│   │   │   ├── upgrade_provider.dart    # Upgrade logic state
│   │   │   └── widgets/
│   │   │       ├── upgrade_panel.dart   # Upgrade UI section
│   │   │       └── upgrade_animation.dart # Success/fail effects
│   │   └── profile/
│   │       └── profile_screen.dart      # Profile + stats
│   └── shared/
│       ├── models/
│       │   ├── user_model.dart          # User data model
│       │   ├── card_model.dart          # Card data model
│       │   ├── pack_model.dart          # Pack data model
│       │   ├── item_model.dart          # Item data model
│       │   └── card_template_model.dart # Card template model
│       ├── providers/
│       │   ├── user_provider.dart       # Global user state
│       │   └── firebase_providers.dart  # Firebase instance providers
│       ├── services/
│       │   ├── auth_service.dart        # Firebase Auth wrapper
│       │   ├── firestore_service.dart   # Firestore CRUD
│       │   └── functions_service.dart   # Cloud Functions caller
│       └── widgets/
│           ├── currency_bar.dart        # Coins + diamonds display
│           ├── loading_overlay.dart     # Loading state
│           └── connectivity_banner.dart # Offline indicator
├── test/
│   ├── models/                    # Model serialization tests
│   ├── providers/                 # Provider logic tests
│   └── widgets/                   # Widget tests
│
firebase/                          # Firebase project
├── firestore.rules                # Security rules
├── firestore.indexes.json         # Composite indexes
└── functions/
    ├── package.json
    ├── tsconfig.json
    └── src/
        ├── index.ts               # Function exports
        ├── open-pack.ts           # openPack function
        ├── upgrade-card.ts        # upgradeCard function
        ├── claim-daily-reward.ts  # claimDailyReward function
        ├── sell-card.ts           # sellCard function
        ├── utils/
        │   ├── rng.ts             # Server-side RNG
        │   ├── rate-limiter.ts    # Rate limiting
        │   └── validators.ts      # Input validation
        └── __tests__/
            ├── open-pack.test.ts
            ├── upgrade-card.test.ts
            └── claim-daily-reward.test.ts
```

---

## Task 1: Flutter Project Scaffold + Theme

**Files:**
- Create: `card_game/pubspec.yaml`
- Create: `card_game/lib/main.dart`
- Create: `card_game/lib/app/app.dart`
- Create: `card_game/lib/app/theme.dart`
- Create: `card_game/lib/app/router.dart`

**Parallel-safe:** Yes — no dependencies on other tasks.

- [ ] **Step 1: Create Flutter project**

```bash
cd F:/Card_game
flutter create card_game --org com.cardgame --platforms android,ios,web
```

- [ ] **Step 2: Add dependencies to pubspec.yaml**

Add to `card_game/pubspec.yaml` dependencies:
```yaml
dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^3.8.0
  firebase_auth: ^5.3.0
  cloud_firestore: ^5.5.0
  cloud_functions: ^5.1.0
  firebase_storage: ^12.3.0
  flutter_riverpod: ^2.6.1
  riverpod_annotation: ^2.6.1
  go_router: ^14.6.0
  google_sign_in: ^6.2.2
  cached_network_image: ^3.4.1
  connectivity_plus: ^6.1.0
  shimmer: ^3.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0
  riverpod_generator: ^2.6.1
  build_runner: ^2.4.13
  mocktail: ^1.0.4
```

- [ ] **Step 3: Create theme.dart**

```dart
// card_game/lib/app/theme.dart
import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF0F1923);
  static const surface = Color(0xFF1A2633);
  static const primary = Color(0xFF4FC3F7);
  static const secondary = Color(0xFFFFD54F);
  static const accent = Color(0xFFE040FB);
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF8899AA);
  static const success = Color(0xFF66BB6A);
  static const error = Color(0xFFEF5350);

  // Rarity colors
  static const common = Color(0xFFB0BEC5);
  static const vip = Color(0xFF4FC3F7);
  static const diamond = Color(0xFFE040FB);
  static const legendary = Color(0xFFFFD54F);

  static Color rarityColor(String rarity) {
    switch (rarity) {
      case 'common': return common;
      case 'vip': return vip;
      case 'diamond': return diamond;
      case 'legendary': return legendary;
      default: return common;
    }
  }
}

ThemeData appTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: AppColors.surface,
      error: AppColors.error,
    ),
    cardTheme: const CardTheme(
      color: AppColors.surface,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      elevation: 0,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
    ),
  );
}
```

- [ ] **Step 4: Create router.dart with placeholder screens**

```dart
// card_game/lib/app/router.dart
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

final appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: navigationShell.currentIndex,
            onTap: navigationShell.goBranch,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
              BottomNavigationBarItem(icon: Icon(Icons.card_giftcard), label: 'Packs'),
              BottomNavigationBarItem(icon: Icon(Icons.collections), label: 'Collection'),
              BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
            ],
          ),
        );
      },
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/home', builder: (_, __) => const Placeholder()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/packs', builder: (_, __) => const Placeholder()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/collection', builder: (_, __) => const Placeholder()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/profile', builder: (_, __) => const Placeholder()),
        ]),
      ],
    ),
  ],
);
```

- [ ] **Step 5: Create app.dart and main.dart**

```dart
// card_game/lib/app/app.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme.dart';
import 'router.dart';

class CardGameApp extends StatelessWidget {
  const CardGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Card Game',
      theme: appTheme(),
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
```

```dart
// card_game/lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const ProviderScope(child: CardGameApp()));
}
```

- [ ] **Step 6: Verify app builds**

```bash
cd F:/Card_game/card_game && flutter pub get && flutter analyze
```

- [ ] **Step 7: Commit**

```bash
git add card_game/
git commit -m "feat: scaffold Flutter project with theme, routing, and dependencies"
```

---

## Task 2: Data Models

**Files:**
- Create: `card_game/lib/shared/models/user_model.dart`
- Create: `card_game/lib/shared/models/card_model.dart`
- Create: `card_game/lib/shared/models/pack_model.dart`
- Create: `card_game/lib/shared/models/item_model.dart`
- Create: `card_game/lib/shared/models/card_template_model.dart`
- Create: `card_game/test/models/` (tests)

**Parallel-safe:** Yes — no dependencies on other tasks.

- [ ] **Step 1: Create UserModel**

```dart
// card_game/lib/shared/models/user_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String displayName;
  final String authProvider;
  final int coins;
  final int diamonds;
  final int dailyUpgradesUsed;
  final int dailyExtraUpgradesBought;
  final DateTime? dailyUpgradesResetAt;
  final DateTime? dailyRewardLastClaimed;
  final int dailyRewardStreak;
  final Map<String, int> pityCounter;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.id,
    required this.displayName,
    required this.authProvider,
    required this.coins,
    required this.diamonds,
    required this.dailyUpgradesUsed,
    required this.dailyExtraUpgradesBought,
    this.dailyUpgradesResetAt,
    this.dailyRewardLastClaimed,
    required this.dailyRewardStreak,
    required this.pityCounter,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      displayName: data['displayName'] ?? '',
      authProvider: data['authProvider'] ?? 'google',
      coins: data['coins'] ?? 0,
      diamonds: data['diamonds'] ?? 0,
      dailyUpgradesUsed: data['dailyUpgradesUsed'] ?? 0,
      dailyExtraUpgradesBought: data['dailyExtraUpgradesBought'] ?? 0,
      dailyUpgradesResetAt: (data['dailyUpgradesResetAt'] as Timestamp?)?.toDate(),
      dailyRewardLastClaimed: (data['dailyRewardLastClaimed'] as Timestamp?)?.toDate(),
      dailyRewardStreak: data['dailyRewardStreak'] ?? 0,
      pityCounter: Map<String, int>.from(data['pityCounter'] ?? {'vip': 0, 'diamond': 0, 'legendary': 0}),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'displayName': displayName,
    'authProvider': authProvider,
    'coins': coins,
    'diamonds': diamonds,
    'dailyUpgradesUsed': dailyUpgradesUsed,
    'dailyExtraUpgradesBought': dailyExtraUpgradesBought,
    'dailyUpgradesResetAt': dailyUpgradesResetAt != null ? Timestamp.fromDate(dailyUpgradesResetAt!) : null,
    'dailyRewardLastClaimed': dailyRewardLastClaimed != null ? Timestamp.fromDate(dailyRewardLastClaimed!) : null,
    'dailyRewardStreak': dailyRewardStreak,
    'pityCounter': pityCounter,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  static UserModel defaultUser(String id, String name, String provider) => UserModel(
    id: id,
    displayName: name,
    authProvider: provider,
    coins: 500,
    diamonds: 10,
    dailyUpgradesUsed: 0,
    dailyExtraUpgradesBought: 0,
    dailyRewardStreak: 0,
    pityCounter: const {'vip': 0, 'diamond': 0, 'legendary': 0},
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
}
```

- [ ] **Step 2: Create CardModel, CardTemplateModel, PackModel, ItemModel**

Similar Firestore serialization pattern for each. See spec Section 2 for fields.

- [ ] **Step 3: Write model tests**

Test `fromFirestore` and `toFirestore` roundtrip for each model.

- [ ] **Step 4: Commit**

```bash
git commit -m "feat: add Firestore data models (User, Card, Pack, Item, CardTemplate)"
```

---

## Task 3: Firebase Services Layer

**Files:**
- Create: `card_game/lib/shared/services/auth_service.dart`
- Create: `card_game/lib/shared/services/firestore_service.dart`
- Create: `card_game/lib/shared/services/functions_service.dart`
- Create: `card_game/lib/shared/providers/firebase_providers.dart`

**Depends on:** Task 2 (models)

- [ ] **Step 1: Create firebase_providers.dart**

Riverpod providers for Firebase instances (FirebaseAuth, FirebaseFirestore, FirebaseFunctions).

- [ ] **Step 2: Create auth_service.dart**

Google Sign-In + Phone auth methods. Returns Firebase User.

- [ ] **Step 3: Create firestore_service.dart**

Read methods: getUserStream, getCardsStream, getPacksStream, getCardTemplates, getInventoryStream.

- [ ] **Step 4: Create functions_service.dart**

Call Cloud Functions: openPack, upgradeCard, claimDailyReward, sellCard.
Parse responses and error codes per API contracts in spec Section 9.

- [ ] **Step 5: Commit**

```bash
git commit -m "feat: add Firebase services (auth, firestore, cloud functions)"
```

---

## Task 4: Cloud Functions (TypeScript)

**Files:**
- Create: `firebase/functions/` (entire directory)

**Parallel-safe:** Yes — independent from Flutter code.

- [ ] **Step 1: Initialize Firebase Functions project**

```bash
cd F:/Card_game
mkdir -p firebase/functions
cd firebase/functions
npm init -y
npm install firebase-admin firebase-functions
npm install -D typescript @types/node jest ts-jest @types/jest
```

- [ ] **Step 2: Create utils (rng.ts, rate-limiter.ts, validators.ts)**

- `rng.ts`: Weighted random rarity selection, power calculation with seed
- `rate-limiter.ts`: Check Firestore timestamps for rate limiting
- `validators.ts`: Input validation helpers

- [ ] **Step 3: Create open-pack.ts**

Implement `openPack` Cloud Function per spec Section 3:
- Validate currency + pack active
- Deduct currency atomically
- Generate cards with server RNG
- Write cards to user subcollection
- Return card results

- [ ] **Step 4: Write open-pack tests**

Test: correct drop rates distribution, currency deduction, rate limiting, event pack time window.

- [ ] **Step 5: Create upgrade-card.ts**

Implement `upgradeCard` per spec Section 4:
- Validate daily limits + currency + items
- Calculate final rate (base + pity + boost, cap 95%)
- Roll success/fail
- On fail: roll keep/downgrade, apply protection
- Update pityCounter

- [ ] **Step 6: Write upgrade-card tests**

- [ ] **Step 7: Create claim-daily-reward.ts and sell-card.ts**

- [ ] **Step 8: Create index.ts exporting all functions**

- [ ] **Step 9: Commit**

```bash
git commit -m "feat: add Cloud Functions (openPack, upgradeCard, claimDailyReward, sellCard)"
```

---

## Task 5: Firestore Security Rules

**Files:**
- Create: `firebase/firestore.rules`
- Create: `firebase/firestore.indexes.json`

**Parallel-safe:** Yes.

- [ ] **Step 1: Write firestore.rules**

Per spec Section 8: all client writes blocked, read-only per user, public read for templates/packs/items.

- [ ] **Step 2: Write firestore.indexes.json**

Composite indexes for: cards by rarity, cards by power, cards by obtainedAt.

- [ ] **Step 3: Commit**

```bash
git commit -m "feat: add Firestore security rules and indexes"
```

---

## Task 6: Auth Feature (Login Screen)

**Files:**
- Create: `card_game/lib/features/auth/auth_provider.dart`
- Create: `card_game/lib/features/auth/login_screen.dart`

**Depends on:** Task 1 (scaffold), Task 3 (auth_service)

- [ ] **Step 1: Create auth_provider.dart**

Riverpod provider watching Firebase Auth state. Redirect to login if not authenticated.

- [ ] **Step 2: Create login_screen.dart**

Minimalist login with Google + Phone buttons on dark background.

- [ ] **Step 3: Update router.dart with auth redirect**

- [ ] **Step 4: Commit**

```bash
git commit -m "feat: add auth feature with Google and Phone login"
```

---

## Task 7: Home Screen + Daily Rewards

**Files:**
- Create: `card_game/lib/features/home/home_screen.dart`
- Create: `card_game/lib/features/home/daily_reward_card.dart`
- Create: `card_game/lib/features/home/home_provider.dart`
- Create: `card_game/lib/shared/widgets/currency_bar.dart`

**Depends on:** Task 1, Task 3

- [ ] **Step 1: Create currency_bar.dart** — coins + diamonds display widget

- [ ] **Step 2: Create daily_reward_card.dart** — streak display, claim button

- [ ] **Step 3: Create home_provider.dart** — user stream, daily reward state

- [ ] **Step 4: Create home_screen.dart** — compose widgets per spec UI Section 6

- [ ] **Step 5: Update router.dart** to point /home to HomeScreen

- [ ] **Step 6: Commit**

```bash
git commit -m "feat: add home screen with daily rewards and currency display"
```

---

## Task 8: Pack Store + Opening Animation

**Files:**
- Create: `card_game/lib/features/pack/pack_store_screen.dart`
- Create: `card_game/lib/features/pack/pack_opening_screen.dart`
- Create: `card_game/lib/features/pack/pack_provider.dart`
- Create: `card_game/lib/features/pack/widgets/pack_card.dart`
- Create: `card_game/lib/features/pack/widgets/card_reveal.dart`

**Depends on:** Task 1, Task 2, Task 3

- [ ] **Step 1: Create pack_provider.dart** — packs stream, openPack action

- [ ] **Step 2: Create pack_card.dart** — single pack display with price, type indicator

- [ ] **Step 3: Create pack_store_screen.dart** — event pack highlight, standard/premium grid

- [ ] **Step 4: Create card_reveal.dart** — 3D flip animation with rarity effects

- [ ] **Step 5: Create pack_opening_screen.dart** — tap-to-open, sequential card reveal, quick sell buttons

- [ ] **Step 6: Update router.dart** to wire /packs and /packs/open/:packId

- [ ] **Step 7: Commit**

```bash
git commit -m "feat: add pack store and pack opening with card reveal animation"
```

---

## Task 9: Collection Screen

**Files:**
- Create: `card_game/lib/features/collection/collection_screen.dart`
- Create: `card_game/lib/features/collection/card_detail_screen.dart`
- Create: `card_game/lib/features/collection/collection_provider.dart`
- Create: `card_game/lib/features/collection/widgets/card_tile.dart`
- Create: `card_game/lib/features/collection/widgets/rarity_badge.dart`

**Depends on:** Task 1, Task 2, Task 3

- [ ] **Step 1: Create collection_provider.dart** — cards stream with filter/sort

- [ ] **Step 2: Create card_tile.dart** — grid card with rarity border, power display

- [ ] **Step 3: Create rarity_badge.dart** — colored badge widget

- [ ] **Step 4: Create collection_screen.dart** — filter tabs, sort dropdown, 3-column grid

- [ ] **Step 5: Create card_detail_screen.dart** — full card art, stats, action buttons

- [ ] **Step 6: Update router.dart** to wire /collection and /collection/:cardId

- [ ] **Step 7: Commit**

```bash
git commit -m "feat: add collection screen with filtering, sorting, and card detail"
```

---

## Task 10: Upgrade Feature

**Files:**
- Create: `card_game/lib/features/upgrade/upgrade_provider.dart`
- Create: `card_game/lib/features/upgrade/widgets/upgrade_panel.dart`
- Create: `card_game/lib/features/upgrade/widgets/upgrade_animation.dart`

**Depends on:** Task 9 (card_detail_screen), Task 3

- [ ] **Step 1: Create upgrade_provider.dart** — calculate displayed rate, call upgradeCard

- [ ] **Step 2: Create upgrade_panel.dart** — rate display, cost, item toggles, upgrade button

- [ ] **Step 3: Create upgrade_animation.dart** — success glow, fail shake, protection shield effect

- [ ] **Step 4: Integrate upgrade_panel into card_detail_screen.dart**

- [ ] **Step 5: Commit**

```bash
git commit -m "feat: add card upgrade with pity system, items, and animations"
```

---

## Task 11: Profile Screen

**Files:**
- Create: `card_game/lib/features/profile/profile_screen.dart`

**Depends on:** Task 1, Task 3

- [ ] **Step 1: Create profile_screen.dart** — avatar, stats, sign out button

- [ ] **Step 2: Update router.dart**

- [ ] **Step 3: Commit**

```bash
git commit -m "feat: add profile screen with stats and sign out"
```

---

## Task 12: Shared Widgets + Connectivity

**Files:**
- Create: `card_game/lib/shared/widgets/loading_overlay.dart`
- Create: `card_game/lib/shared/widgets/connectivity_banner.dart`

**Parallel-safe:** Yes.

- [ ] **Step 1: Create loading_overlay.dart** — semi-transparent overlay with spinner

- [ ] **Step 2: Create connectivity_banner.dart** — offline indicator bar

- [ ] **Step 3: Integrate connectivity_banner into app.dart**

- [ ] **Step 4: Commit**

```bash
git commit -m "feat: add loading overlay and connectivity banner"
```

---

## Parallel Execution Groups

Tasks can be parallelized in these groups:

**Group A (no dependencies — run first, in parallel):**
- Task 1: Flutter Scaffold + Theme
- Task 2: Data Models
- Task 4: Cloud Functions (TypeScript)
- Task 5: Firestore Security Rules
- Task 12: Shared Widgets

**Group B (depends on Group A):**
- Task 3: Firebase Services (depends on Task 2)
- Task 6: Auth Feature (depends on Task 1, 3)

**Group C (depends on Group B):**
- Task 7: Home Screen (depends on Task 1, 3)
- Task 8: Pack Store (depends on Task 1, 2, 3)
- Task 9: Collection (depends on Task 1, 2, 3)
- Task 11: Profile (depends on Task 1, 3)

**Group D (depends on Group C):**
- Task 10: Upgrade Feature (depends on Task 9, 3)
