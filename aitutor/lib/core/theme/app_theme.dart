import 'package:flutter/material.dart';

class AppTheme {
  // ─────────────────────────────────────────────────
  // Scholar Neutral Ramps & Single Academic Accent
  // ─────────────────────────────────────────────────
  // Single Accent: Focused Academic Indigo
  static const Color primaryIndigo = Color(0xFF4F46E5);   // Indigo 600
  static const Color primaryDark  = Color(0xFF3730A3);    // Indigo 800
  static const Color primaryLight = Color(0xFF6366F1);    // Indigo 500

  // Semantic Colors — Toned to sit quietly in palette
  static const Color accentEmerald = Color(0xFF16A34A);   // Semantic Positive
  static const Color accentRose    = Color(0xFFDC2626);   // Semantic Negative
  static const Color accentAmber   = Color(0xFFD97706);   // Semantic Warning
  static const Color accentCyan    = Color(0xFF0284C7);   // Supporting Accent
  static const Color accentPurple  = Color(0xFF7C3AED);   // Supporting Accent
  static const Color accentSky     = Color(0xFF0284C7);
  static const Color accentTeal    = Color(0xFF0D9488);

  // ─────────────────────────────────────────────────
  // Light Mode Surfaces — Graphite Neutral Ramp
  // ─────────────────────────────────────────────────
  static const Color lightBackground   = Color(0xFFFAFAFA); // Neutral 50
  static const Color lightSurface      = Color(0xFFFFFFFF); // Pure White Card
  static const Color lightCardBorder   = Color(0x14000000); // 8% Black Hairline
  static const Color lightTextPrimary  = Color(0xFF171717); // Neutral 900
  static const Color lightTextSecondary = Color(0xFF525252); // Neutral 600
  static const Color lightTextTertiary = Color(0xFF737373); // Neutral 500
  static const Color lightInputFill    = Color(0xFFF4F4F5); // Neutral 100 Raised

  // ─────────────────────────────────────────────────
  // Dark Mode Surfaces — Graphite Neutral Ramp
  // ─────────────────────────────────────────────────
  static const Color darkBackground   = Color(0xFF141415);  // Graphite Page Background
  static const Color darkSurface      = Color(0xFF0F0F10);  // Deepest Surface / Nav
  static const Color darkCard         = Color(0xFF19191B);  // Card Surface
  static const Color darkCardBorder   = Color(0x14FFFFFF);  // 8% White Hairline
  static const Color darkTextPrimary  = Color(0xFFEDEDED);  // Primary Text
  static const Color darkTextSecondary = Color(0xFFA1A1A6); // Secondary Text
  static const Color darkTextTertiary = Color(0xFF85858B);  // Muted Text
  static const Color darkInputFill    = Color(0xFF232325);  // Raised Surface

  // ─────────────────────────────────────────────────
  // LIGHT THEME
  // ─────────────────────────────────────────────────
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: lightBackground,
    fontFamily: 'Roboto',
    colorScheme: const ColorScheme.light(
      primary: primaryIndigo,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFE0E7FF),
      secondary: accentEmerald,
      onSecondary: Colors.white,
      tertiary: accentCyan,
      surface: lightSurface,
      onSurface: lightTextPrimary,
      onSurfaceVariant: lightTextSecondary,
      error: accentRose,
      outline: lightCardBorder,
      outlineVariant: Color(0xFFCBD5E1),
    ),
    cardTheme: CardThemeData(
      color: lightSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: lightCardBorder, width: 1),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: lightSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: lightCardBorder, width: 1),
      ),
      titleTextStyle: const TextStyle(
        color: lightTextPrimary, fontSize: 16, fontWeight: FontWeight.w600,
        fontFamily: 'Roboto',
      ),
      contentTextStyle: const TextStyle(
        color: lightTextSecondary, fontSize: 14,
        fontFamily: 'Roboto',
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: lightTextPrimary, size: 20),
      titleTextStyle: TextStyle(
        color: lightTextPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        fontFamily: 'Roboto',
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: lightInputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      labelStyle: const TextStyle(color: lightTextSecondary, fontWeight: FontWeight.w500),
      hintStyle: TextStyle(color: lightTextTertiary.withValues(alpha: 0.8)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: lightCardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: lightCardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: primaryIndigo, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: accentRose, width: 1.5),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: primaryIndigo,
      unselectedLabelColor: lightTextSecondary,
      indicatorColor: primaryIndigo,
      indicatorSize: TabBarIndicatorSize.tab,
      labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      dividerHeight: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: lightInputFill,
      selectedColor: primaryIndigo.withValues(alpha: 0.12),
      checkmarkColor: primaryIndigo,
      labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: lightTextPrimary),
      secondaryLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: primaryIndigo),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: const BorderSide(color: lightCardBorder),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryIndigo,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryIndigo,
        side: const BorderSide(color: primaryIndigo, width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primaryIndigo,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: lightSurface,
      elevation: 0,
      indicatorColor: primaryIndigo.withValues(alpha: 0.12),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: primaryIndigo);
        }
        return const TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: lightTextSecondary);
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF1E293B),
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w400),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      behavior: SnackBarBehavior.floating,
      elevation: 2,
    ),
    dividerTheme: DividerThemeData(
      color: lightCardBorder.withValues(alpha: 0.6),
      thickness: 1,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: lightSurface,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );

  // ─────────────────────────────────────────────────
  // DARK THEME
  // ─────────────────────────────────────────────────
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: darkBackground,
    fontFamily: 'Roboto',
    colorScheme: const ColorScheme.dark(
      primary: primaryLight,
      onPrimary: Color(0xFF1E1B4B),
      primaryContainer: Color(0xFF312E81),
      secondary: accentEmerald,
      onSecondary: Colors.white,
      tertiary: accentCyan,
      surface: darkCard,
      onSurface: darkTextPrimary,
      onSurfaceVariant: darkTextSecondary,
      error: accentRose,
      outline: darkCardBorder,
      outlineVariant: Color(0xFF1E2D45),
    ),
    cardTheme: CardThemeData(
      color: darkCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: darkCardBorder, width: 1),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: darkCard,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: darkCardBorder, width: 1),
      ),
      titleTextStyle: const TextStyle(
        color: darkTextPrimary, fontSize: 16, fontWeight: FontWeight.w600,
        fontFamily: 'Roboto',
      ),
      contentTextStyle: const TextStyle(
        color: darkTextSecondary, fontSize: 14,
        fontFamily: 'Roboto',
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: darkTextPrimary, size: 20),
      titleTextStyle: TextStyle(
        color: darkTextPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        fontFamily: 'Roboto',
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkInputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      labelStyle: const TextStyle(color: darkTextSecondary, fontWeight: FontWeight.w500),
      hintStyle: TextStyle(color: darkTextTertiary.withValues(alpha: 0.8)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: darkCardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: darkCardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: primaryLight, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: accentRose, width: 1.5),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: primaryLight,
      unselectedLabelColor: darkTextSecondary,
      indicatorColor: primaryLight,
      indicatorSize: TabBarIndicatorSize.tab,
      labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      dividerHeight: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: darkSurface,
      selectedColor: primaryLight.withValues(alpha: 0.16),
      checkmarkColor: primaryLight,
      labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: darkTextPrimary),
      secondaryLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: primaryLight),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: const BorderSide(color: darkCardBorder),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryLight,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryLight,
        side: BorderSide(color: primaryLight.withValues(alpha: 0.5), width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primaryLight,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: darkSurface,
      elevation: 0,
      indicatorColor: primaryLight.withValues(alpha: 0.16),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: primaryLight);
        }
        return const TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: darkTextSecondary);
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: darkCard,
      contentTextStyle: const TextStyle(color: darkTextPrimary, fontSize: 13, fontWeight: FontWeight.w400),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      behavior: SnackBarBehavior.floating,
      elevation: 2,
    ),
    dividerTheme: DividerThemeData(
      color: darkCardBorder.withValues(alpha: 0.5),
      thickness: 1,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: darkCard,
      elevation: 12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
