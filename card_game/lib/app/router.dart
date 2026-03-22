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
