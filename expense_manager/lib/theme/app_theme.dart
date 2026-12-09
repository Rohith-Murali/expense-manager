import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const primary = Color(0xFF14B8A6);
  static const primaryDark = Color(0xFF0D9488);

  static const _lightSurface = Color(0xFFFFFFFF);
  static const _lightBackground = Color(0xFFF8FAFC);
  static const _lightBorder = Color(0xFFE2E8F0);
  static const _lightText = Color(0xFF0F172A);
  static const _lightSecondaryText = Color(0xFF64748B);

  static const _darkSurface = Color(0xFF10243A);
  static const _darkBackground = Color(0xFF091728);
  static const _darkBorder = Color(0xFF2C4A63);
  static const _darkText = Color(0xFFF1F5F9);
  static const _darkSecondaryText = Color(0xFFCBD5E1);

  static ThemeData get light => _buildTheme(
    brightness: Brightness.light,
    surface: _lightSurface,
    background: _lightBackground,
    border: _lightBorder,
    text: _lightText,
    secondaryText: _lightSecondaryText,
  );

  static ThemeData get dark => _buildTheme(
    brightness: Brightness.dark,
    surface: _darkSurface,
    background: _darkBackground,
    border: _darkBorder,
    text: _darkText,
    secondaryText: _darkSecondaryText,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color surface,
    required Color background,
    required Color border,
    required Color text,
    required Color secondaryText,
  }) {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          secondary: primaryDark,
          surface: surface,
          onSurface: text,
          outline: border,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        labelStyle: TextStyle(color: secondaryText),
        hintStyle: TextStyle(color: secondaryText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFEF4444)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primaryDark),
      ),
      dividerColor: border,
    );
  }
}
