import 'package:flutter/material.dart';
import '../models/tile.dart';

class AppColors {
  static const background = Color(0xFFF3F6FB);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSubtle = Color(0xFFEAF0F8);
  static const border = Color(0xFFE2E8F0);
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF64748B);
  static const textMuted = Color(0xFF94A3B8);

  // Brand / Interactive
  static const primary = Color(0xFF4F46E5); // Indigo
  static const primaryDark = Color(0xFF3730A3);
  static const primarySoft = Color(0xFFEEF2FF);

  static const success = Color(0xFF10B981); // Emerald
  static const successDark = Color(0xFF047857);
  static const successSoft = Color(0xFFD1FAE5);

  static const gold = Color(0xFFF59E0B);
  static const goldDark = Color(0xFFB45309);
  static const goldSoft = Color(0xFFFEF3C7);

  static const sapphire = Color(0xFF0284C7);
  static const sapphireDark = Color(0xFF0369A1);
  static const sapphireSoft = Color(0xFFE0F2FE);

  static const diamond = Color(0xFF8B5CF6);
  static const diamondDark = Color(0xFF6D28D9);
  static const diamondSoft = Color(0xFFEDE9FE);

  static const fire = Color(0xFFEF4444);
  static const fireDark = Color(0xFFB91C1C);
  static const fireSoft = Color(0xFFFEE2E2);
}

class TileVisualStyle {
  final Color fill;
  final Color border;
  final Color bottomLip;
  final Color letterColor;
  final Color pointsColor;
  final Color? badgeBg;
  final Color? badgeFg;

  const TileVisualStyle({
    required this.fill,
    required this.border,
    required this.bottomLip,
    required this.letterColor,
    required this.pointsColor,
    this.badgeBg,
    this.badgeFg,
  });

  static TileVisualStyle resolve({
    required TileKind kind,
    required bool isSelected,
    required bool isDangerBottom,
  }) {
    if (isSelected) {
      if (kind == TileKind.burning) {
        return const TileVisualStyle(
          fill: Color(0xFFE11D48),
          border: Color(0xFF9F1239),
          bottomLip: Color(0xFF881337),
          letterColor: Colors.white,
          pointsColor: Color(0xFFFFE4E6),
          badgeBg: Color(0xFFFFF1F2),
          badgeFg: Color(0xFFBE123C),
        );
      }
      return const TileVisualStyle(
        fill: AppColors.primary,
        border: AppColors.primaryDark,
        bottomLip: Color(0xFF312E81),
        letterColor: Colors.white,
        pointsColor: Color(0xFFC7D2FE),
        badgeBg: Colors.white,
        badgeFg: AppColors.primaryDark,
      );
    }

    switch (kind) {
      case TileKind.normal:
        return const TileVisualStyle(
          fill: Color(0xFFFFFFFF),
          border: Color(0xFFD5DFEC),
          bottomLip: Color(0xFFCBD5E1),
          letterColor: AppColors.textPrimary,
          pointsColor: AppColors.textSecondary,
        );
      case TileKind.green:
        return const TileVisualStyle(
          fill: Color(0xFFD1FAE5),
          border: Color(0xFF34D399),
          bottomLip: Color(0xFF059669),
          letterColor: Color(0xFF065F46),
          pointsColor: Color(0xFF047857),
          badgeBg: Color(0xFF10B981),
          badgeFg: Colors.white,
        );
      case TileKind.gold:
        return const TileVisualStyle(
          fill: Color(0xFFFEF3C7),
          border: Color(0xFFFBBF24),
          bottomLip: Color(0xFFD97706),
          letterColor: Color(0xFF78350F),
          pointsColor: Color(0xFFB45309),
          badgeBg: Color(0xFFF59E0B),
          badgeFg: Colors.white,
        );
      case TileKind.sapphire:
        return const TileVisualStyle(
          fill: Color(0xFFE0F2FE),
          border: Color(0xFF38BDF8),
          bottomLip: Color(0xFF0284C7),
          letterColor: Color(0xFF0C4A6E),
          pointsColor: Color(0xFF0369A1),
          badgeBg: Color(0xFF0284C7),
          badgeFg: Colors.white,
        );
      case TileKind.diamond:
        return const TileVisualStyle(
          fill: Color(0xFFEDE9FE),
          border: Color(0xFFA78BFA),
          bottomLip: Color(0xFF7C3AED),
          letterColor: Color(0xFF4C1D95),
          pointsColor: Color(0xFF6D28D9),
          badgeBg: Color(0xFF7C3AED),
          badgeFg: Colors.white,
        );
      case TileKind.burning:
        if (isDangerBottom) {
          return const TileVisualStyle(
            fill: Color(0xFFDC2626),
            border: Color(0xFF991B1B),
            bottomLip: Color(0xFF7F1D1D),
            letterColor: Colors.white,
            pointsColor: Color(0xFFFECACA),
            badgeBg: Color(0xFFFEF2F2),
            badgeFg: Color(0xFFB91C1C),
          );
        }
        return const TileVisualStyle(
          fill: Color(0xFFFEE2E2),
          border: Color(0xFFF87171),
          bottomLip: Color(0xFFDC2626),
          letterColor: Color(0xFF991B1B),
          pointsColor: Color(0xFFB91C1C),
          badgeBg: Color(0xFFEF4444),
          badgeFg: Colors.white,
        );
    }
  }
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      surface: AppColors.surface,
    ),
    fontFamily: '.SF Pro Text',
    fontFamilyFallback: const [
      'SF Pro Rounded',
      'Inter',
      'Segoe UI',
      'Roboto',
      'Helvetica Neue',
      'sans-serif',
    ],
  );
}
