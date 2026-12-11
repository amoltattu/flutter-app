import 'package:flutter/material.dart';

/// Semantic color palette tuned for dense financial data readability.
abstract final class AppColors {
  static const Color scaffoldBg = Color(0xFF0B0F14);
  static const Color surface = Color(0xFF121821);
  static const Color surfaceElevated = Color(0xFF1A2230);
  static const Color border = Color(0xFF253041);

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const Color accent = Color(0xFF3B82F6);
  static const Color gain = Color(0xFF10B981);
  static const Color loss = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  static Color gainTint([int alpha = 36]) => gain.withAlpha(alpha);
  static Color lossTint([int alpha = 36]) => loss.withAlpha(alpha);
  static Color accentTint([int alpha = 32]) => accent.withAlpha(alpha);

  static Color pnlColor(int value) {
    if (value > 0) return gain;
    if (value < 0) return loss;
    return textSecondary;
  }
}

/// Shared text styles enforcing tabular numerals for non-jittering live prices.
abstract final class AppTextStyles {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static const TextStyle priceLarge = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: tabular,
    letterSpacing: -0.3,
  );

  static const TextStyle priceRow = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabular,
  );

  static const TextStyle numericSub = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    fontFeatures: tabular,
  );

  static const TextStyle symbol = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: 0.2,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );
}

abstract final class AppTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.gain,
      surface: AppColors.surface,
      error: AppColors.loss,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: AppColors.textPrimary,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.scaffoldBg,
      dividerColor: AppColors.border,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.scaffoldBg,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          letterSpacing: -0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.accentTint(40),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: TextStyle(color: AppColors.textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
