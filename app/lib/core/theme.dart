import 'package:material_ui/material_ui.dart';

/// Ocean Adventure design tokens shared by Android and Web.
class AbqariColors {
  // Ocean Adventure palette shared by every Flutter screen.
  static const navy = Color(0xFF16495B);
  static const turquoise = Color(0xFF39C5BE);
  static const purple = Color(0xFF7050B5);
  static const coral = Color(0xFFFF936B);
  static const gold = Color(0xFFF5C65B);
  static const sky = Color(0xFF80E5DA);
  static const background = Color(0xFFF3F9F8);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF123443);
  static const muted = Color(0xFF4F6974);
  static const border = Color(0xFFD5E4E3);
  static const success = Color(0xFF237F68);
  static const green = success;
  static const danger = Color(0xFFB94343);

  static const darkBackground = Color(0xFF0D2938);
  static const darkSurface = Color(0xFF153B4B);
  static const darkCard = Color(0xFF16495B);
  static const darkText = Color(0xFFF5FBFC);
  static const darkMuted = Color(0xFFC4D9DD);
  static const darkBorder = Color(0xFF315A67);
  static const darkTurquoise = Color(0xFF80E5DA);
  static const darkCoral = Color(0xFFFF936B);
  static const darkGold = Color(0xFFF5C65B);
}

ThemeData buildAbqariTheme({bool highContrast = false}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AbqariColors.turquoise,
    brightness: Brightness.light,
    primary: AbqariColors.turquoise,
    onPrimary: AbqariColors.navy,
    secondary: AbqariColors.coral,
    onSecondary: AbqariColors.navy,
    tertiary: AbqariColors.gold,
    surface: AbqariColors.surface,
    onSurface: AbqariColors.text,
    error: AbqariColors.danger,
    contrastLevel: highContrast ? 1.0 : 0.0,
  );

  final base = ThemeData.light().textTheme;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AbqariColors.background,
    visualDensity: VisualDensity.standard,
    textTheme: base.apply(
      bodyColor: AbqariColors.text,
      displayColor: AbqariColors.navy,
    ),
    listTileTheme: const ListTileThemeData(
      textColor: AbqariColors.text,
      iconColor: AbqariColors.turquoise,
      subtitleTextStyle: TextStyle(color: AbqariColors.muted, height: 1.4),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: AbqariColors.background,
      foregroundColor: AbqariColors.navy,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AbqariColors.navy,
        fontSize: 20,
        fontWeight: FontWeight.w900,
      ),
    ),
    cardTheme: CardThemeData(
      color: AbqariColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AbqariColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AbqariColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(
        color: AbqariColors.muted,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: const TextStyle(color: AbqariColors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AbqariColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AbqariColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AbqariColors.turquoise, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AbqariColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AbqariColors.danger, width: 1.8),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        backgroundColor: AbqariColors.turquoise,
        foregroundColor: AbqariColors.navy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 50),
        foregroundColor: AbqariColors.navy,
        side: const BorderSide(color: AbqariColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 70,
      backgroundColor: AbqariColors.surface,
      indicatorColor: AbqariColors.sky,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
        fontSize: 11,
        fontWeight: states.contains(WidgetState.selected)
            ? FontWeight.w900
            : FontWeight.w600,
        color: states.contains(WidgetState.selected)
            ? AbqariColors.turquoise
            : AbqariColors.muted,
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
    seedColor: AbqariColors.darkTurquoise,
    brightness: Brightness.dark,
    primary: AbqariColors.darkTurquoise,
    onPrimary: AbqariColors.navy,
    secondary: AbqariColors.darkCoral,
    onSecondary: AbqariColors.navy,
    tertiary: AbqariColors.darkGold,
    surface: AbqariColors.darkSurface,
    onSurface: AbqariColors.darkText,
    error: const Color(0xFFFF8A80),
    contrastLevel: highContrast ? 1.0 : 0.0,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AbqariColors.darkBackground,
    textTheme: ThemeData.dark().textTheme.apply(
      bodyColor: AbqariColors.darkText,
      displayColor: AbqariColors.darkText,
    ),
    listTileTheme: const ListTileThemeData(
      textColor: AbqariColors.darkText,
      iconColor: AbqariColors.darkTurquoise,
      subtitleTextStyle: TextStyle(color: AbqariColors.darkMuted, height: 1.4),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: AbqariColors.darkBackground,
      foregroundColor: AbqariColors.darkText,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: AbqariColors.darkText,
        fontSize: 20,
        fontWeight: FontWeight.w900,
      ),
    ),
    cardTheme: CardThemeData(
      color: AbqariColors.darkCard,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AbqariColors.darkBorder),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AbqariColors.darkSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(
        color: AbqariColors.darkMuted,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: const TextStyle(color: AbqariColors.darkMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AbqariColors.darkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AbqariColors.darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AbqariColors.darkTurquoise, width: 1.8),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        backgroundColor: AbqariColors.darkTurquoise,
        foregroundColor: AbqariColors.navy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AbqariColors.darkSurface,
      indicatorColor: Color(0xFF315A69),
    ),
  );
}
