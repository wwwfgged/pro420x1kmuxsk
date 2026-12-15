import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../theme/app_palette.dart';

/// ================================================================
/// UI TOKENS
/// ================================================================
/// Єдине джерело правди для відступів, радіусів, тривалостей і тексту.
/// Екрани більше не мають вигадувати власні магічні числа — усе береться
/// звідси, тому інтерфейс лишається модульним і передбачуваним.
class UiSpace {
  const UiSpace._();

  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
}

class UiRadius {
  const UiRadius._();

  static bool get _sharp => AppConfig.cornerStyle == 'sharp';

  static double get xs => _sharp ? 2 : 6;
  static double get sm => _sharp ? 4 : 8;
  static double get md => _sharp ? 6 : 10;
  static double get lg => _sharp ? 8 : 12;
  static double get xl => _sharp ? 12 : 16;
  static double get pill => 999;
}

class UiDuration {
  const UiDuration._();

  static const Duration fast = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 180);
  static const Duration slow = Duration(milliseconds: 260);
}

class UiSizes {
  const UiSizes._();

  static const double sidebar = 224;
  static const double button = 38;
  static const double buttonCompact = 32;
  static const double iconButton = 30;
  static const double row = 48;
  static const double field = 38;
}

class UiText {
  const UiText._();

  static TextStyle get pageTitle => TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        height: 1.15,
        letterSpacing: -0.2,
        color: AppPalette.onSurface,
      );

  static TextStyle get sectionTitle => TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppPalette.onSurface,
      );

  static TextStyle get sectionLabel => TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: AppPalette.textMuted,
      );

  static TextStyle get title => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppPalette.onSurface,
      );

  static TextStyle get body => TextStyle(
        fontSize: 13,
        height: 1.4,
        color: AppPalette.onSurface,
      );

  static TextStyle get caption => TextStyle(
        fontSize: 11,
        color: AppPalette.textMuted,
      );

  static TextStyle get tiny => TextStyle(
        fontSize: 10,
        color: AppPalette.textMuted,
      );

  static TextStyle get mono => TextStyle(
        fontFamily: 'monospace',
        fontSize: 11,
        color: AppPalette.textMuted,
      );
}
