import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const primary = Color(0xFF14B8A6);
  static const primaryDark = Color(0xFF0D9488);
  static const primaryBright = Color(0xFF2DD4BF);
  static const cyan = Color(0xFF22D3EE);
  static const cyanBright = Color(0xFF2DE2E8);

  // ============================================================
  // DARK PALETTE
  // ============================================================

  static const background = Color(0xFF061321);
  static const backgroundSecondary = Color(0xFF0B1B2B);
  static const backgroundTertiary = Color(0xFF102438);

  static const card = Color(0xFF12283A);
  static const cardElevated = Color(0xFF193349);
  static const cardSecondary = Color(0xFF102D3D);

  static const border = Color(0xFF31516A);
  static const borderLight = Color(0xFF3D7088);

  static const textPrimary = Color(0xFFF1F5F9);
  static const textSecondary = Color(0xFFB6C9DC);
  static const textMuted = Color(0xFF829CB2);
  static const textDisabled = Color(0xFF52677B);

  // ============================================================
  // LIGHT PALETTE
  // ============================================================

  static const lightBackground = Color(0xFFF2F7FA);
  static const lightBackgroundSecondary = Color(0xFFEAF2F6);
  static const lightBackgroundTertiary = Color(0xFFE1EDF2);

  static const lightCard = Color(0xFFFFFFFF);
  static const lightCardElevated = Color(0xFFF7FBFC);
  static const lightCardSecondary = Color(0xFFEDF7F6);

  static const lightBorder = Color(0xFFDCE7ED);
  static const lightBorderStrong = Color(0xFFBDCFD9);

  static const lightTextPrimary = Color(0xFF102A3A);
  static const lightTextSecondary = Color(0xFF526B7D);
  static const lightTextMuted = Color(0xFF8195A4);
  static const lightTextDisabled = Color(0xFFAAB9C3);

  // ============================================================
  // FINANCIAL COLORS
  // ============================================================

  static const income = Color(0xFF34D399);
  static const incomeBright = Color(0xFF2EE6A6);
  static const expense = Color(0xFFFB7185);
  static const expenseBright = Color(0xFFFF8497);
  static const transfer = Color(0xFF60A5FA);
  static const transferBright = Color(0xFF38BDF8);
  static const warning = Color(0xFFFBBF24);
  static const error = Color(0xFFEF4444);

  // Light-mode financial colors
  static const lightIncome = Color(0xFF059669);
  static const lightExpense = Color(0xFFE04460);
  static const lightTransfer = Color(0xFF2563EB);
  static const lightWarning = Color(0xFFD97706);

  // ============================================================
  // DARK GRADIENTS
  // ============================================================

  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF061321),
      Color(0xFF0A1C2C),
      Color(0xFF071525),
    ],
  );

  static const balanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF087E75),
      Color(0xFF075B61),
      Color(0xFF102F49),
      Color(0xFF132B43),
    ],
  );

  static const incomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF104D43),
      Color(0xFF123C3B),
      Color(0xFF102D39),
    ],
  );

  static const expenseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF492B3B),
      Color(0xFF342B40),
      Color(0xFF202B40),
    ],
  );

  static const savingsGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF10534F),
      Color(0xFF164451),
      Color(0xFF1B3447),
    ],
  );

  static const cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1A354A),
      Color(0xFF11283C),
      Color(0xFF0D2033),
    ],
  );

  // ============================================================
  // LIGHT GRADIENTS
  // ============================================================

  static const lightBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF5FAFC),
      Color(0xFFEDF5F8),
      Color(0xFFF4F9FB),
    ],
  );

  static const lightBalanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0D9488),
      Color(0xFF14B8A6),
      Color(0xFF0E7490),
    ],
  );

  static const lightIncomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFD1FAE5),
      Color(0xFFECFDF5),
    ],
  );

  static const lightExpenseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFE4E8),
      Color(0xFFFFF1F2),
    ],
  );

  static const lightSavingsGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFD5F5EF),
      Color(0xFFE6F4F8),
      Color(0xFFF0F8FA),
    ],
  );

  static const lightCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFF2F8FA),
    ],
  );

  // ============================================================
  // CONTEXT-AWARE GRADIENT HELPERS
  // ============================================================

  static bool isDark(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  static Gradient balanceGradientFor(BuildContext context) =>
      isDark(context) ? balanceGradient : lightBalanceGradient;

  static Gradient incomeGradientFor(BuildContext context) =>
      isDark(context) ? incomeGradient : lightIncomeGradient;

  static Gradient expenseGradientFor(BuildContext context) =>
      isDark(context) ? expenseGradient : lightExpenseGradient;

  static Gradient savingsGradientFor(BuildContext context) =>
      isDark(context) ? savingsGradient : lightSavingsGradient;

  static Gradient cardGradientFor(BuildContext context) =>
      isDark(context) ? cardGradient : lightCardGradient;

  static Color primaryFor(BuildContext context) =>
      isDark(context) ? primaryBright : primaryDark;

  static Color incomeFor(BuildContext context) =>
      isDark(context) ? income : lightIncome;

  static Color expenseFor(BuildContext context) =>
      isDark(context) ? expense : lightExpense;

  static Color transferFor(BuildContext context) =>
      isDark(context) ? transfer : lightTransfer;

  // ============================================================
  // THEME DEFINITIONS
  // ============================================================

  static ThemeData get light => _buildTheme(
    brightness: Brightness.light,
    surface: lightCard,
    background: lightBackground,
    border: lightBorder,
    text: lightTextPrimary,
    secondaryText: lightTextSecondary,
    mutedText: lightTextMuted,
    accent: primaryDark,
  );

  static ThemeData get dark => _buildTheme(
    brightness: Brightness.dark,
    surface: card,
    background: background,
    border: border,
    text: textPrimary,
    secondaryText: textSecondary,
    mutedText: textMuted,
    accent: primaryBright,
  );

  // ============================================================
  // THEME BUILDER
  // ============================================================

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color surface,
    required Color background,
    required Color border,
    required Color text,
    required Color secondaryText,
    required Color mutedText,
    required Color accent,
  }) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(
      primary: accent,
      onPrimary: Colors.white,
      secondary: isDark ? cyan : primaryDark,
      onSecondary: Colors.white,
      surface: surface,
      onSurface: text,
      outline: border,
      error: error,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,

      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: border,

      // APP BAR
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: text),
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),

      // TYPOGRAPHY
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          color: text,
          fontSize: 30,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: TextStyle(
          color: text,
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
        headlineSmall: TextStyle(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(
          color: text,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: TextStyle(
          color: text,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: TextStyle(
          color: text,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: text,
          fontSize: 16,
        ),
        bodyMedium: TextStyle(
          color: secondaryText,
          fontSize: 14,
        ),
        bodySmall: TextStyle(
          color: mutedText,
          fontSize: 12,
        ),
        labelLarge: TextStyle(
          color: text,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),

      // ICONS
      iconTheme: IconThemeData(
        color: accent,
        size: 24,
      ),

      // INPUT FIELDS
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: TextStyle(color: mutedText),
        labelStyle: TextStyle(color: secondaryText),
        prefixIconColor: secondaryText,
        suffixIconColor: secondaryText,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
      ),

      // FILLED BUTTONS
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // OUTLINED BUTTONS
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: accent),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // TEXT BUTTONS
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // NAVIGATION BAR
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark
            ? const Color(0xFF0A1B2A)
            : Colors.white,
        elevation: 0,
        indicatorColor: isDark
            ? const Color(0xFF075B5B)
            : const Color(0xFFD5F5EF),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);

          return IconThemeData(
            color: selected ? accent : mutedText,
            size: selected ? 25 : 23,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);

          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accent : mutedText,
          );
        }),
      ),

      // BOTTOM NAVIGATION BAR
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: isDark
            ? const Color(0xFF0A1B2A)
            : Colors.white,
        selectedItemColor: accent,
        unselectedItemColor: mutedText,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      // DIVIDERS
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 0.8,
        space: 1,
      ),

      // PROGRESS INDICATORS
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: isDark
            ? const Color(0xFF294256)
            : const Color(0xFFDCE8ED),
        circularTrackColor: isDark
            ? const Color(0xFF294256)
            : const Color(0xFFDCE8ED),
      ),

      // DIALOGS
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border),
        ),
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(
          color: secondaryText,
          fontSize: 14,
        ),
      ),

      // BOTTOM SHEETS
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
      ),

      // SNACKBARS
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark
            ? const Color(0xFF223449)
            : const Color(0xFF1E293B),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
