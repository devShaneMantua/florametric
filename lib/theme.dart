import 'package:flutter/material.dart';

/// FloraMetric Design System
///   bg:              #F9FAF8  (warm off-white, "background")
///   panel:           #FFFFFF  (card surface)
///   containerHigh:   #E7E8E6  (gauge track, bar track)
///   containerLow:    #F3F4F2  (subtle fills)
///   border:          #BFC9C1  (outline-variant)
///   textPrimary:     #191C1B  (on-surface)
///   textMuted:       #404943  (on-surface-variant)
///
/// Brand / status:
///   primary:         #0F5238  (brand green — "Good/Optimal/Healthy")
///   secondary:       #2B694D  (secondary green — soil)
///   error:           #BA1A1A  (critical red)
///   errorContainer:  #FFDAD6
///   secondaryContainer: #B0F1CC

class AppTheme {
  // Surfaces
  static const Color bg                = Color(0xFFF9FAF8);
  static const Color panel             = Color(0xFFFFFFFF);
  static const Color containerHigh     = Color(0xFFE7E8E6);
  static const Color containerLow      = Color(0xFFF3F4F2);
  static const Color border            = Color(0xFFBFC9C1);

  // Text
  static const Color textPrimary       = Color(0xFF191C1B);
  static const Color textMuted         = Color(0xFF404943);

  // Brand
  static const Color primary           = Color(0xFF0F5238);
  static const Color secondary         = Color(0xFF2B694D);
  static const Color secondaryContainer = Color(0xFFB0F1CC);
  static const Color onSecondaryContainer = Color(0xFF327053);

  // Status: Good = primary green
  static const Color goodColor         = Color(0xFF0F5238);
  static const Color goodContainer     = Color(0xFFB1F0CE);
  static const Color goodOnContainer   = Color(0xFF0E5138);

  // Status: Low = amber (maps to "Low" in our thresholds)
  static const Color lowColor          = Color(0xFFCA8A04);
  static const Color lowContainer      = Color(0xFFFEF3C7);

  // Status: Critical = error red
  static const Color critColor         = Color(0xFFBA1A1A);
  static const Color critContainer     = Color(0xFFFFDAD6);
  static const Color critOnContainer   = Color(0xFF93000A);

  // Accent (FAB, highlights)
  static const Color accent            = Color(0xFF0F5238);

  // Keep these aliases so old widget code keeps compiling
  static const Color goodBright        = goodColor;
  static const Color goodDim           = goodColor;
  static const Color lowBright         = lowColor;
  static const Color lowDim            = lowColor;
  static const Color critBright        = critColor;
  static const Color critDim           = critColor;

  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: bg,
    colorScheme: const ColorScheme.light(
      surface: bg,
      primary: primary,
      secondary: secondary,
      error: critColor,
      onSurface: textPrimary,
      onSurfaceVariant: textMuted,
    ),
    fontFamily: 'PlusJakartaSans',
    appBarTheme: const AppBarTheme(
      backgroundColor: bg,
      foregroundColor: textPrimary,
      elevation: 0,
      centerTitle: false,
    ),
    dividerColor: border,
    cardTheme: const CardThemeData(
      color: panel,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
  );
}
