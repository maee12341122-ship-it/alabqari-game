import 'package:material_ui/material_ui.dart';

class AbqariColors {
  static const navy = Color(0xFF172554);
  static const purple = Color(0xFF7546C8);
  static const gold = Color(0xFFF2B84B);
  static const green = Color(0xFF29A879);
  static const turquoise = Color(0xFF27B8B0);
  static const background = Color(0xFFF7F8FC);
  static const text = Color(0xFF202B45);
  static const muted = Color(0xFF71809B);
  static const border = Color(0xFFE7EAF2);
}

ThemeData buildAbqariTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AbqariColors.purple,
    brightness: Brightness.light,
    primary: AbqariColors.purple,
    secondary: AbqariColors.turquoise,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AbqariColors.background,
    fontFamily: 'Arial',
    appBarTheme: const AppBarTheme(
      backgroundColor: AbqariColors.background,
      foregroundColor: AbqariColors.navy,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AbqariColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    ),
  );
}
