import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Mosaic design tokens.
/// Space identity: Home = warm white neutral, Prayer = mint/aqua,
/// Planner = soft blue, Notes = lavender. Coral = destructive/warnings only.
class SpaceColors {
  static const homeSeed = Color(0xFFB08968); // warm neutral accent
  static const prayerSeed = Color(0xFF2BB3A3); // mint / aqua
  static const plannerSeed = Color(0xFF5B8DEF); // soft blue
  static const notesSeed = Color(0xFF9B8CF2); // lavender
  static const coral = Color(0xFFE0574F); // warnings / destructive only
  static const radius = 20.0;
}

TextTheme _textTheme(bool tamil, ColorScheme scheme) {
  // Line height >= 1.5 for Tamil readability; 1.4 for English body.
  final base = ThemeData(brightness: scheme.brightness).textTheme;
  return base
      .apply(fontFamily: tamil ? 'NotoSansTamil' : 'Inter', bodyColor: scheme.onSurface, displayColor: scheme.onSurface)
      .copyWith(
        bodyLarge: base.bodyLarge?.copyWith(height: tamil ? 1.6 : 1.5),
        bodyMedium: base.bodyMedium?.copyWith(height: tamil ? 1.6 : 1.5),
        titleMedium: base.titleMedium?.copyWith(height: tamil ? 1.5 : 1.4, fontWeight: FontWeight.w600),
      );
}

ThemeData buildTheme({
  required Brightness brightness,
  required Color seed,
  required bool tamil,
}) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    textTheme: _textTheme(tamil, scheme),
    cardTheme: const CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(SpaceColors.radius)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    chipTheme: const ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}

/// Respects the system reduce-motion setting for implicit animations.
bool get reduceMotion =>
    ui.PlatformDispatcher.instance.accessibilityFeatures.disableAnimations;
