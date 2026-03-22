import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/admin_dashboard_screen.dart';
import '../features/admin/card_review_screen.dart';
import '../features/admin/transaction_log_screen.dart';
import '../features/admin/user_management_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/collection/collection_screen.dart';
import '../features/events/events_screen.dart';
import '../features/home/home_screen.dart';
import '../features/leaderboard/leaderboard_screen.dart';
import '../features/marketplace/create_listing_screen.dart';
import '../features/marketplace/marketplace_screen.dart';
import '../features/marketplace/my_listings_screen.dart';
import '../features/more/more_screen.dart';
import '../features/pack/pack_opening_screen.dart';
import '../features/pack/pack_store_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/store/diamond_store_screen.dart';
import '../features/achievements/achievements_screen.dart';
import '../features/battlepass/battlepass_screen.dart';
import '../features/referral/referral_screen.dart';
import '../features/ugc/create_card_screen.dart';
import '../features/ugc/my_submissions_screen.dart';
import '../shared/providers/firebase_providers.dart';
import '../shared/providers/user_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = ref.watch(userProvider).valueOrNull;

  return GoRouter(
    initialLocation: '/home',
    redirect: (context, state) {
      final isLoggedIn = authState.valueOrNull != null;
      final isLoginRoute = state.matchedLocation == '/login';

      if (!isLoggedIn && !isLoginRoute) return '/login';
      if (isLoggedIn && isLoginRoute) return '/home';

      // Admin guard: redirect non-admins from admin routes
      if (state.matchedLocation.startsWith('/more/admin')) {
        if (user?.role != 'admin') return '/more';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: navigationShell.currentIndex,
              onTap: navigationShell.goBranch,
              type: BottomNavigationBarType.fixed,
              items: const [
                BottomNavigationBarItem(
                    icon: Icon(Icons.home), label: 'Home'),
                BottomNavigationBarItem(
                    icon: Icon(Icons.card_giftcard), label: 'Packs'),
                BottomNavigationBarItem(
                    icon: Icon(Icons.collections), label: 'Collection'),
                BottomNavigationBarItem(
                    icon: Icon(Icons.storefront), label: 'Market'),
                BottomNavigationBarItem(
                    icon: Icon(Icons.more_horiz), label: 'More'),
              ],
            ),
          );
        },
        branches: [
          // 1. Home
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home',
              builder: (_, __) => const HomeScreen(),
            ),
          ]),

          // 2. Packs
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/packs',
              builder: (_, __) => const PackStoreScreen(),
              routes: [
                GoRoute(
                  path: 'open/:packId',
                  builder: (_, state) => PackOpeningScreen(
                    packId: state.pathParameters['packId']!,
                  ),
                ),
              ],
            ),
          ]),

          // 3. Collection
          // Note: Card detail is navigated via Navigator.push with CardModel
          // objects from CollectionScreen, not via GoRouter path params.
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/collection',
              builder: (_, __) => const CollectionScreen(),
            ),
          ]),

          // 4. Market
          // Note: ListingDetailScreen is navigated via Navigator.push with
          // ListingModel objects from MarketplaceScreen.
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/market',
              builder: (_, __) => const MarketplaceScreen(),
              routes: [
                GoRoute(
                  path: 'create',
                  builder: (_, __) => const CreateListingScreen(),
                ),
                GoRoute(
                  path: 'my-listings',
                  builder: (_, __) => const MyListingsScreen(),
                ),
              ],
            ),
          ]),

          // 5. More
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/more',
              builder: (_, __) => const MoreScreen(),
              routes: [
                GoRoute(
                  path: 'profile',
                  builder: (_, __) => const ProfileScreen(),
                ),
                GoRoute(
                  path: 'create-card',
                  builder: (_, __) => const CreateCardScreen(),
                ),
                GoRoute(
                  path: 'submissions',
                  builder: (_, __) => const MySubmissionsScreen(),
                ),
                GoRoute(
                  path: 'events',
                  builder: (_, __) => const EventsScreen(),
                ),
                GoRoute(
                  path: 'leaderboard',
                  builder: (_, __) => const LeaderboardScreen(),
                ),
                GoRoute(
                  path: 'store',
                  builder: (_, __) => const DiamondStoreScreen(),
                ),
                GoRoute(
                  path: 'achievements',
                  builder: (_, __) => const AchievementsScreen(),
                ),
                GoRoute(
                  path: 'battle-pass',
                  builder: (_, __) => const BattlePassScreen(),
                ),
                GoRoute(
                  path: 'referral',
                  builder: (_, __) => const ReferralScreen(),
                ),
                GoRoute(
                  path: 'admin',
                  builder: (_, __) => const AdminDashboardScreen(),
                  routes: [
                    GoRoute(
                      path: 'reviews',
                      builder: (_, __) => const CardReviewScreen(),
                    ),
                    GoRoute(
                      path: 'users',
                      builder: (_, __) => const UserManagementScreen(),
                    ),
                    GoRoute(
                      path: 'transactions',
                      builder: (_, __) => const TransactionLogScreen(),
                    ),
                  ],
                ),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
});
