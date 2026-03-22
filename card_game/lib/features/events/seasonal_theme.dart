import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/providers/firebase_providers.dart';

/// Seasonal theme data from Firestore events with a seasonalTheme field.
class SeasonalTheme {
  final String name;
  final Color primaryOverlay;
  final Color accentOverlay;
  final IconData icon;
  final String bannerText;

  const SeasonalTheme({
    required this.name,
    required this.primaryOverlay,
    required this.accentOverlay,
    required this.icon,
    required this.bannerText,
  });

  /// Map theme names to color/icon schemes.
  factory SeasonalTheme.fromName(String themeName, String eventName) {
    switch (themeName.toLowerCase()) {
      case 'winter':
      case 'christmas':
        return SeasonalTheme(
          name: themeName,
          primaryOverlay: const Color(0xFF90CAF9),
          accentOverlay: const Color(0xFFE3F2FD),
          icon: Icons.ac_unit,
          bannerText: eventName,
        );
      case 'halloween':
        return SeasonalTheme(
          name: themeName,
          primaryOverlay: const Color(0xFFFF9800),
          accentOverlay: const Color(0xFF7B1FA2),
          icon: Icons.nights_stay,
          bannerText: eventName,
        );
      case 'spring':
      case 'sakura':
        return SeasonalTheme(
          name: themeName,
          primaryOverlay: const Color(0xFFF8BBD0),
          accentOverlay: const Color(0xFFE91E63),
          icon: Icons.local_florist,
          bannerText: eventName,
        );
      case 'summer':
        return SeasonalTheme(
          name: themeName,
          primaryOverlay: const Color(0xFFFFF176),
          accentOverlay: const Color(0xFFFF7043),
          icon: Icons.wb_sunny,
          bannerText: eventName,
        );
      case 'lunar_new_year':
        return SeasonalTheme(
          name: themeName,
          primaryOverlay: const Color(0xFFD32F2F),
          accentOverlay: const Color(0xFFFFD54F),
          icon: Icons.celebration,
          bannerText: eventName,
        );
      default:
        return SeasonalTheme(
          name: themeName,
          primaryOverlay: AppColors.primary,
          accentOverlay: AppColors.accent,
          icon: Icons.auto_awesome,
          bannerText: eventName,
        );
    }
  }
}

/// Provider that streams the currently active seasonal theme (if any).
final activeSeasonalThemeProvider = StreamProvider<SeasonalTheme?>((ref) {
  final db = ref.watch(firestoreProvider);
  final now = Timestamp.now();

  return db
      .collection('events')
      .where('isActive', isEqualTo: true)
      .where('seasonalTheme', isNull: false)
      .snapshots()
      .map((snap) {
    for (final doc in snap.docs) {
      final data = doc.data();
      final endAt = data['endAt'] as Timestamp?;
      if (endAt != null && endAt.toMillis() < now.toMillis()) continue;

      final themeName = data['seasonalTheme'] as String?;
      if (themeName == null || themeName.isEmpty) continue;

      return SeasonalTheme.fromName(
        themeName,
        data['name'] as String? ?? themeName,
      );
    }
    return null;
  });
});

/// A banner widget to display on the home screen when a seasonal theme is active.
class SeasonalBanner extends ConsumerWidget {
  const SeasonalBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeAsync = ref.watch(activeSeasonalThemeProvider);

    return themeAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (theme) {
        if (theme == null) return const SizedBox.shrink();

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.primaryOverlay.withValues(alpha: 0.3),
                theme.accentOverlay.withValues(alpha: 0.3),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.primaryOverlay.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              Icon(theme.icon, color: theme.primaryOverlay, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      theme.bannerText,
                      style: TextStyle(
                        color: theme.primaryOverlay,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Seasonal event is live!',
                      style: TextStyle(
                        color: theme.primaryOverlay.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.primaryOverlay.withValues(alpha: 0.7),
              ),
            ],
          ),
        );
      },
    );
  }
}
