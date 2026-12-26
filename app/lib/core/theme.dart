import 'package:material_ui/material_ui.dart';

class AbqariColors {
  static const navy = Color(0xFF101D43);
  static const purple = Color(0xFF673AB7);
  static const gold = Color(0xFFF4B52E);
  static const green = Color(0xFF11845B);
  static const turquoise = Color(0xFF008F91);
  static const background = Color(0xFFF7F8FC);
  static const text = Color(0xFF202B45);
  static const muted = Color(0xFF34435E);
  static const border = Color(0xFFBCC7D8);
  static const darkBackground = Color(0xFF0D1733);
  static const darkSurface = Color(0xFF172443);
}

ThemeData buildAbqariTheme({bool highContrast = false}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AbqariColors.purple,
    brightness: Brightness.light,
    primary: AbqariColors.purple,
    secondary: AbqariColors.turquoise,
    surface: Colors.white,
    contrastLevel: highContrast ? 1.0 : 0.0,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AbqariColors.background,
    visualDensity: VisualDensity.standard,
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: AbqariColors.navy,
      displayColor: AbqariColors.navy,
    ),
    listTileTheme: const ListTileThemeData(
      textColor: AbqariColors.navy,
      iconColor: AbqariColors.purple,
      subtitleTextStyle: TextStyle(color: AbqariColors.muted, height: 1.4),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: AbqariColors.background,
      foregroundColor: AbqariColors.navy,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(color: AbqariColors.navy, fontSize: 20, fontWeight: FontWeight.w900),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AbqariColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w700),
      hintStyle: const TextStyle(color: AbqariColors.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AbqariColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AbqariColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AbqariColors.purple, width: 1.8)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD94A4A))),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD94A4A), width: 1.8)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: const BorderSide(color: AbqariColors.border),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 70,
      backgroundColor: Colors.white,
      indicatorColor: AbqariColors.purple.withValues(alpha: 0.12),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
        fontSize: 11,
        fontWeight: states.contains(WidgetState.selected) ? FontWeight.w900 : FontWeight.w600,
        color: states.contains(WidgetState.selected) ? AbqariColors.purple : AbqariColors.muted,
      )),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

ThemeData buildAbqariDarkTheme({bool highContrast = false}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AbqariColors.purple,
    brightness: Brightness.dark,
    primary: const Color(0xFFB69AF3),
    secondary: const Color(0xFF65DAD2),
    surface: AbqariColors.darkSurface,
    contrastLevel: highContrast ? 1.0 : 0.0,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AbqariColors.darkBackground,
    // The dark shell still uses deliberately light content cards. Keep the
    // default card typography dark and readable; dark-surface headings set
    // their white color explicitly in the screen widgets.
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: AbqariColors.navy,
      displayColor: AbqariColors.navy,
    ),
    listTileTheme: const ListTileThemeData(
      textColor: AbqariColors.navy,
      iconColor: AbqariColors.purple,
      subtitleTextStyle: TextStyle(color: AbqariColors.muted, height: 1.4),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    appBarTheme: const AppBarThemeData(backgroundColor: AbqariColors.darkBackground, foregroundColor: Colors.white, elevation: 0),
    cardTheme: CardThemeData(
      // Existing game cards intentionally stay light so fixed brand text
      // colors remain readable in every puzzle panel.
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Color(0xFF2B3A5D))),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(color: AbqariColors.muted, fontWeight: FontWeight.w700),
      hintStyle: const TextStyle(color: AbqariColors.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF394A70))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF394A70))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFB69AF3), width: 1.8)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    ),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: AbqariColors.darkSurface, indicatorColor: Color(0xFF33436B)),
  );
}
