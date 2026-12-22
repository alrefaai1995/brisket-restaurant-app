import 'package:material_ui/material_ui.dart';

/// هوية Brisket البصرية: فحمي مطفي + برتقالي محروق + كريم دافئ
class BrisketColors {
  static const Color charcoalBg = Color(0xFF121110);
  static const Color charcoalSurface = Color(0xFF1C1917);
  static const Color charcoalElevated = Color(0xFF25211E);
  static const Color charcoalBorder = Color(0xFF332D28);

  static const Color ember = Color(0xFFD95B16);
  static const Color emberLight = Color(0xFFEB7330);
  static const Color emberSoft = Color(0x29D95B16);

  static const Color creamText = Color(0xFFF6F0E8);
  static const Color stoneText = Color(0xFFA99E92);
  static const Color mutedText = Color(0xFF7C7268);

  static const Color success = Color(0xFF2E9E5B);
  static const Color warning = Color(0xFFE09624);
  static const Color danger = Color(0xFFDC4C3E);
  static const Color info = Color(0xFF4A8EC2);
}

class BrisketTheme {
  static ThemeData darkTheme() {
    const colorScheme = ColorScheme.dark(
      primary: BrisketColors.ember,
      onPrimary: Colors.white,
      secondary: BrisketColors.emberLight,
      onSecondary: Colors.white,
      surface: BrisketColors.charcoalSurface,
      onSurface: BrisketColors.creamText,
      error: BrisketColors.danger,
      onError: Colors.white,
      outline: BrisketColors.charcoalBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: BrisketColors.charcoalBg,
      canvasColor: BrisketColors.charcoalSurface,
      cardTheme: CardThemeData(
        color: BrisketColors.charcoalSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BrisketColors.charcoalBorder),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BrisketColors.charcoalSurface,
        foregroundColor: BrisketColors.creamText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: BrisketColors.creamText,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: BrisketColors.charcoalBorder,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BrisketColors.charcoalBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BrisketColors.charcoalBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BrisketColors.charcoalBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BrisketColors.ember, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BrisketColors.danger),
        ),
        hintStyle: const TextStyle(color: BrisketColors.mutedText, fontSize: 13.5),
        labelStyle: const TextStyle(color: BrisketColors.stoneText, fontSize: 13.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BrisketColors.ember,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BrisketColors.creamText,
          side: const BorderSide(color: BrisketColors.charcoalBorder),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: BrisketColors.charcoalElevated,
        selectedColor: BrisketColors.ember,
        labelStyle: const TextStyle(color: BrisketColors.creamText, fontWeight: FontWeight.w600, fontSize: 12.5),
        side: const BorderSide(color: BrisketColors.charcoalBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: BrisketColors.charcoalSurface,
        indicatorColor: BrisketColors.emberSoft,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? BrisketColors.emberLight : BrisketColors.stoneText,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? BrisketColors.emberLight : BrisketColors.stoneText,
            size: 22,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BrisketColors.charcoalElevated,
        contentTextStyle: const TextStyle(color: BrisketColors.creamText, fontWeight: FontWeight.w600),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: BrisketColors.charcoalBorder),
        ),
      ),
    );
  }
}
