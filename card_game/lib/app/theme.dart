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
