import 'package:material_ui/material_ui.dart';

/// Central design system for Expense Manager.
///
/// Keep screen styling connected to these tokens. Dark and light themes share
/// the same teal identity, with richer gradients and a restrained chart palette.
class AppTheme {
  AppTheme._();
  static const primary = Color(0xFF14B8A6);
  static const primaryDark = Color(0xFF0D9488);
  static const primaryBright = Color(0xFF2DE2C5);
  static const cyan = Color(0xFF22D3EE);
  static const cyanBright = Color(0xFF67E8F9);
  static const tealDeep = Color(0xFF087E75);
  static const emerald = Color(0xFF10B981);

  // DARK SURFACES
  static const background = Color(0xFF04131D);
  static const backgroundSecondary = Color(0xFF071C28);
  static const backgroundTertiary = Color(0xFF0B2633);
  static const card = Color(0xFF0B2632);
  static const cardElevated = Color(0xFF123543);
  static const cardSecondary = Color(0xFF0D3038);
  static const border = Color(0xFF1D4A54);
  static const borderLight = Color(0xFF28666A);

  // DARK TEXT
  static const textPrimary = Color(0xFFF1FAFA);
  static const textSecondary = Color(0xFFB5D0D2);
  static const textMuted = Color(0xFF78999E);
  static const textDisabled = Color(0xFF506D73);

  // LIGHT SURFACES
  static const lightBackground = Color(0xFFEAFBFA);
  static const lightBackgroundSecondary = Color(0xFFF2FCFB);
  static const lightBackgroundTertiary = Color(0xFFDDF5F2);
  static const lightCard = Color(0xFFF9FFFF);
  static const lightCardElevated = Color(0xFFFFFFFF);
  static const lightCardSecondary = Color(0xFFE6F8F5);
  static const lightBorder = Color(0xFFC8E6E2);
  static const lightBorderStrong = Color(0xFFA8D5CE);

  // LIGHT TEXT
  static const lightTextPrimary = Color(0xFF092B30);
  static const lightTextSecondary = Color(0xFF42676A);
  static const lightTextMuted = Color(0xFF718F91);
  static const lightTextDisabled = Color(0xFFA3B9B8);

  // FINANCIAL STATES
  static const income = Color(0xFF34D399);
  static const incomeBright = Color(0xFF6EE7B7);
  static const expense = Color(0xFFFB7185);
  static const expenseBright = Color(0xFFFF8FA3);
  static const transfer = Color(0xFF60A5FA);
  static const transferBright = Color(0xFF7DD3FC);
  static const warning = Color(0xFFFBBF24);
  static const error = Color(0xFFEF4444);

  static const lightIncome = Color(0xFF059669);
  static const lightExpense = Color(0xFFE04460);
  static const lightTransfer = Color(0xFF2563EB);
  static const lightWarning = Color(0xFFD97706);

  // CHART / CATEGORY COLORS - use consistently across chart legends and icons.
  static const chartTeal = Color(0xFF14B8A6);
  static const chartCyan = Color(0xFF22D3EE);
  static const chartViolet = Color(0xFF8B5CF6);
  static const chartBlue = Color(0xFF3B82F6);
  static const chartAmber = Color(0xFFF59E0B);
  static const chartYellow = Color(0xFFFACC15);
  static const chartRose = Color(0xFFFB7185);
  static const chartSlate = Color(0xFF94A3B8);
  static const chartGreen = Color(0xFF10B981);
  static const chartPalette = <Color>[
    chartTeal, chartViolet, chartAmber, chartYellow,
    chartBlue, chartRose, chartGreen, chartSlate,
  ];

  // Shared UI colors used by screens and reusable widgets.
  static const onAccent = Colors.white;
  static const darkNavigation = Color(0xFF061B25);
  static const lightNavigation = Colors.white;
  static const darkNavigationIndicator = Color(0xFF075B58);
  static const lightNavigationIndicator = Color(0xFFD0F5EC);
  static const darkProgressTrack = Color(0xFF1C4149);
  static const lightProgressTrack = Color(0xFFD5EAE7);
  static const darkSnackBar = Color(0xFF173640);
  static const lightSnackBar = Color(0xFF174B49);

  // DARK GRADIENTS
  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF03131D), Color(0xFF06232D), Color(0xFF04151F)],
  );

  static const cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF123A43), Color(0xFF0B2B37), Color(0xFF09232F)],
  );

  static const balanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B8F83), Color(0xFF087A78), Color(0xFF07506A)],
  );

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2DE2C5), Color(0xFF14B8A6), Color(0xFF0D9488)],
  );

  static const incomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF145B4B), Color(0xFF0D443F), Color(0xFF0A3038)],
  );

  static const expenseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF71384B), Color(0xFF4B2D43), Color(0xFF29283B)],
  );

  static const savingsGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF116B67), Color(0xFF10505A), Color(0xFF12384A)],
  );

  static const cyanGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0891B2), Color(0xFF0E7490), Color(0xFF164E63)],
  );

  static const violetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B5CF6), Color(0xFF6D4BC3), Color(0xFF433477)],
  );

  static const warningGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B), Color(0xFFB45309)],
  );

  // LIGHT GRADIENTS
  static const lightBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE5FAF7), Color(0xFFF5FFFF), Color(0xFFEAF6FA)],
  );

  static const lightCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFF0FBF9), Color(0xFFEAF8F7)],
  );

  static const lightBalanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0D9488), Color(0xFF14B8A6), Color(0xFF0891B2)],
  );

  static const lightPrimaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10BFA8), Color(0xFF0D9488), Color(0xFF0F766E)],
  );

  static const lightIncomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD1FAE5), Color(0xFFECFDF5), Color(0xFFE0F7EE)],
  );

  static const lightExpenseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE1E7), Color(0xFFFFF1F2), Color(0xFFFFE8EF)],
  );

  static const lightSavingsGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFCFF8EE), Color(0xFFE0F7F5), Color(0xFFE7F4FA)],
  );

  static const lightCyanGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFCFFAFE), Color(0xFFE0F2FE)],
  );

  static const lightVioletGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEDE9FE), Color(0xFFF5F3FF)],
  );

  static const lightWarningGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFEF3C7), Color(0xFFFFF7E6)],
  );

  // THEME HELPERS
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Gradient backgroundGradientFor(BuildContext c) =>
      isDark(c) ? backgroundGradient : lightBackgroundGradient;
  static Gradient cardGradientFor(BuildContext c) =>
      isDark(c) ? cardGradient : lightCardGradient;
  static Gradient balanceGradientFor(BuildContext c) =>
      isDark(c) ? balanceGradient : lightBalanceGradient;
  static Gradient primaryGradientFor(BuildContext c) =>
      isDark(c) ? primaryGradient : lightPrimaryGradient;
  static Gradient incomeGradientFor(BuildContext c) =>
      isDark(c) ? incomeGradient : lightIncomeGradient;
  static Gradient expenseGradientFor(BuildContext c) =>
      isDark(c) ? expenseGradient : lightExpenseGradient;
  static Gradient savingsGradientFor(BuildContext c) =>
      isDark(c) ? savingsGradient : lightSavingsGradient;
  static Gradient cyanGradientFor(BuildContext c) =>
      isDark(c) ? cyanGradient : lightCyanGradient;
  static Gradient violetGradientFor(BuildContext c) =>
      isDark(c) ? violetGradient : lightVioletGradient;
  static Gradient warningGradientFor(BuildContext c) =>
      isDark(c) ? warningGradient : lightWarningGradient;

  static Color primaryFor(BuildContext c) =>
      isDark(c) ? primaryBright : primaryDark;
  static Color incomeFor(BuildContext c) => isDark(c) ? income : lightIncome;
  static Color expenseFor(BuildContext c) => isDark(c) ? expense : lightExpense;
  static Color transferFor(BuildContext c) => isDark(c) ? transfer : lightTransfer;
  static Color warningFor(BuildContext c) => isDark(c) ? warning : lightWarning;
  static Color backgroundFor(BuildContext c) =>
      isDark(c) ? background : lightBackground;
  static Color cardFor(BuildContext c) => isDark(c) ? card : lightCard;
  static Color borderFor(BuildContext c) => isDark(c) ? border : lightBorder;
  static Color textPrimaryFor(BuildContext c) =>
      isDark(c) ? textPrimary : lightTextPrimary;
  static Color textSecondaryFor(BuildContext c) =>
      isDark(c) ? textSecondary : lightTextSecondary;
  static Color textMutedFor(BuildContext c) =>
      isDark(c) ? textMuted : lightTextMuted;

  static Color chartColor(int index) =>
      chartPalette[index % chartPalette.length];

  // THEME DEFINITIONS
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
        background: AppTheme.background,
        border: AppTheme.border,
        text: textPrimary,
        secondaryText: textSecondary,
        mutedText: textMuted,
        accent: primaryBright,
      );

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
    final darkMode = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(
      primary: accent,
      onPrimary: onAccent,
      secondary: darkMode ? cyan : primaryDark,
      onSecondary: onAccent,
      surface: surface,
      onSurface: text,
      outline: border,
      error: error,
      onError: onAccent,
    );

    final radius = BorderRadius.circular(13);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: border,
      visualDensity: VisualDensity.compact,

      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: text),
        titleTextStyle: TextStyle(
          color: text, fontSize: 20, fontWeight: FontWeight.w700,
        ),
      ),

      textTheme: TextTheme(
        headlineLarge: TextStyle(color: text, fontSize: 28, fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(color: text, fontSize: 23, fontWeight: FontWeight.w700),
        headlineSmall: TextStyle(color: text, fontSize: 20, fontWeight: FontWeight.w700),
        titleLarge: TextStyle(color: text, fontSize: 18, fontWeight: FontWeight.w700),
        titleMedium: TextStyle(color: text, fontSize: 15, fontWeight: FontWeight.w600),
        titleSmall: TextStyle(color: text, fontSize: 13, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: text, fontSize: 15),
        bodyMedium: TextStyle(color: secondaryText, fontSize: 13),
        bodySmall: TextStyle(color: mutedText, fontSize: 11),
        labelLarge: TextStyle(color: text, fontSize: 13, fontWeight: FontWeight.w600),
      ),

      iconTheme: IconThemeData(color: accent, size: 23),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: TextStyle(color: mutedText, fontSize: 13),
        labelStyle: TextStyle(color: secondaryText, fontSize: 13),
        prefixIconColor: secondaryText,
        suffixIconColor: secondaryText,
        border: OutlineInputBorder(
          borderRadius: radius, borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius, borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius, borderSide: BorderSide(color: accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius, borderSide: const BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius, borderSide: const BorderSide(color: error, width: 1.5),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: onAccent,
          minimumSize: const Size.fromHeight(44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          minimumSize: const Size.fromHeight(44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          side: BorderSide(color: accent.withValues(alpha: 0.65)),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkMode ? darkNavigation : lightNavigation,
        elevation: 0,
        height: 62,
        indicatorColor: darkMode ? darkNavigationIndicator : lightNavigationIndicator,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? accent : mutedText, size: selected ? 24 : 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accent : mutedText,
          );
        }),
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: darkMode ? darkNavigation : lightNavigation,
        selectedItemColor: accent,
        unselectedItemColor: mutedText,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      dividerTheme: DividerThemeData(color: border, thickness: 0.7, space: 1),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: darkMode ? darkProgressTrack : lightProgressTrack,
        circularTrackColor: darkMode ? darkProgressTrack : lightProgressTrack,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
        titleTextStyle: TextStyle(color: text, fontSize: 19, fontWeight: FontWeight.w700),
        contentTextStyle: TextStyle(color: secondaryText, fontSize: 13),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: darkMode ? darkSnackBar : lightSnackBar,
        contentTextStyle: const TextStyle(color: onAccent, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
