import 'package:material_ui/material_ui.dart';

/// The single source of truth for the Expense Manager visual language.
///
/// Keep screen-level styling expressed through these tokens and helpers so the
/// dark and light experiences remain visually equivalent.
class AppTheme {
  AppTheme._();

  // BRAND COLOURS
  static const primary = Color(0xFF00BFA6);
  static const primaryDark = Color(0xFF009C87);
  static const primaryBright = Color(0xFF00E6C3);
  static const turquoise = Color(0xFF19E6D0);
  static const cyan = Color(0xFF53EBDD);
  static const tealDeep = Color(0xFF087F75);
  static const emerald = Color(0xFF00C99A);

  // DARK PALETTE
  static const background = Color(0xFF001619);
  static const backgroundSecondary = Color(0xFF002027);
  static const backgroundTertiary = Color(0xFF062B30);
  static const card = Color(0xFF06272D);
  static const cardElevated = Color(0xFF09343A);
  static const cardSecondary = Color(0xFF082F34);
  static const border = Color(0xFF164C50);
  static const borderLight = Color(0xFF23666A);
  static const borderHighlight = Color(0xFF00AFA0);
  static const textPrimary = Color(0xFFF2FAFA);
  static const textSecondary = Color(0xFFC2D8D8);
  static const textMuted = Color(0xFF87A8A8);
  static const textDisabled = Color(0xFF587477);

  // LIGHT PALETTE
  static const lightBackground = Color(0xFFE9FAF9);
  static const lightBackgroundSecondary = Color(0xFFF2FCFB);
  static const lightBackgroundTertiary = Color(0xFFDDF5F2);
  static const lightCard = Color(0xFFF8FFFF);
  static const lightCardElevated = Color(0xFFFFFFFF);
  static const lightCardSecondary = Color(0xFFE5F8F5);
  static const lightBorder = Color(0xFFC6E8E3);
  static const lightBorderStrong = Color(0xFFD9F0ED);
  static const lightBorderHighlight = Color(0xFF77D7C9);
  static const lightTextPrimary = Color(0xFF082A2B);
  static const lightTextSecondary = Color(0xFF385F61);
  static const lightTextMuted = Color(0xFF728E8F);
  static const lightTextDisabled = Color(0xFFA5B9B8);

  // FINANCIAL COLOURS
  static const income = Color(0xFF34D399);
  static const expense = Color(0xFFFB7185);
  static const transfer = Color(0xFF60A5FA);
  static const warning = Color(0xFFFBBF24);
  static const error = Color(0xFFEF4444);
  static const success = income;
  static const lightIncome = Color(0xFF059669);
  static const lightExpense = Color(0xFFE04460);
  static const lightTransfer = Color(0xFF2563EB);
  static const lightWarning = Color(0xFFD97706);
  static const lightError = Color(0xFFDC2626);
  static const incomeBright = Color(0xFF6EE7B7);
  static const expenseBright = Color(0xFFFF8FA3);
  static const transferBright = Color(0xFF7DD3FC);

  // CHART / CATEGORY COLOURS
  static const chartTeal = Color(0xFF00BFA6);
  static const chartCyan = Color(0xFF21CFCB);
  static const chartViolet = Color(0xFF8B5CF6);
  static const repayment = Color(0xFFE9D5FF);
  static const lightRepayment = Color(0xFF5B21B6);
  static const creditCardExpense = Color(0xFFA5F3FC);
  static const lightCreditCardExpense = Color(0xFF155E75);
  static const chartBlue = Color(0xFF3B82F6);
  static const chartAmber = Color(0xFFF59E0B);
  static const chartYellow = Color(0xFFFACC15);
  static const chartRose = Color(0xFFFB7185);
  static const chartSlate = Color(0xFF94A3B8);
  static const chartGreen = Color(0xFF00C99A);
  static const chartPalette = <Color>[
    chartTeal,
    chartViolet,
    chartAmber,
    chartYellow,
    chartBlue,
    chartRose,
    chartGreen,
    chartSlate,
  ];

  // SHARED COMPONENT TOKENS
  static const onAccent = Colors.white;
  static const darkNavigation = Color(0xFF001619);
  static const lightNavigation = Colors.white;
  static const darkNavigationIndicator = Color(0xFF083F42);
  static const lightNavigationIndicator = Color(0xFFD0F5EC);
  static const darkProgressTrack = Color(0xFF174047);
  static const lightProgressTrack = Color(0xFFD6EAE7);
  static const darkSnackBar = Color(0xFF082F34);
  static const lightSnackBar = Color(0xFF087F70);

  // DARK GRADIENTS
  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF001619), Color(0xFF002329), Color(0xFF00191E)],
  );
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF00E6C3), Color(0xFF00C5A8), Color(0xFF009C87)],
  );
  static const cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A363A), Color(0xFF062B30), Color(0xFF032328)],
  );
  static const balanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF00BDA7), Color(0xFF008D82), Color(0xFF07535B)],
  );
  static const incomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF145B4B), Color(0xFF10483F), Color(0xFF092D30)],
  );
  static const expenseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF663647), Color(0xFF432C3A), Color(0xFF25252F)],
  );
  static const savingsGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF116B61), Color(0xFF10534F), Color(0xFF103A43)],
  );
  static const cyanGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF087F8C), Color(0xFF086878), Color(0xFF074653)],
  );
  static const violetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8B5CF6), Color(0xFF6D4BC3), Color(0xFF433477)],
  );
  static const repaymentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4C1D95), Color(0xFF2E1065)],
  );
  static const creditCardExpenseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0E4D5A), Color(0xFF083344)],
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
  static const lightPrimaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10C9AC), Color(0xFF00AD91), Color(0xFF078675)],
  );
  static const lightCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFF0FBF9), Color(0xFFE9F8F6)],
  );
  static const lightBalanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0D9488), Color(0xFF14B8A6), Color(0xFF0E8992)],
  );
  static const lightIncomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD1FAE5), Color(0xFFECFDF5)],
  );
  static const lightExpenseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE1E7), Color(0xFFFFF1F2)],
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
  static const lightRepaymentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEDE9FE), Color(0xFFF5F3FF)],
  );
  static const lightWarningGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFEF3C7), Color(0xFFFFF7E6)],
  );

  // THEME-AWARE HELPERS
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
  static Gradient backgroundGradientFor(BuildContext c) =>
      isDark(c) ? backgroundGradient : lightBackgroundGradient;
  static Gradient primaryGradientFor(BuildContext c) =>
      isDark(c) ? primaryGradient : lightPrimaryGradient;
  static Gradient cardGradientFor(BuildContext c) =>
      isDark(c) ? cardGradient : lightCardGradient;
  static Gradient balanceGradientFor(BuildContext c) =>
      isDark(c) ? balanceGradient : lightBalanceGradient;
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
  static Gradient repaymentGradientFor(BuildContext c) =>
      isDark(c) ? repaymentGradient : lightRepaymentGradient;
  static Gradient creditCardExpenseGradientFor(BuildContext c) =>
      isDark(c) ? creditCardExpenseGradient : lightCyanGradient;
  static Gradient warningGradientFor(BuildContext c) =>
      isDark(c) ? warningGradient : lightWarningGradient;

  static Color primaryFor(BuildContext c) =>
      isDark(c) ? primaryBright : primaryDark;
  static Color backgroundFor(BuildContext c) =>
      isDark(c) ? background : lightBackground;
  static Color backgroundSecondaryFor(BuildContext c) =>
      isDark(c) ? backgroundSecondary : lightBackgroundSecondary;
  static Color cardFor(BuildContext c) => isDark(c) ? card : lightCard;
  static Color cardElevatedFor(BuildContext c) =>
      isDark(c) ? cardElevated : lightCardElevated;
  static Color borderFor(BuildContext c) => isDark(c) ? border : lightBorder;
  static Color borderHighlightFor(BuildContext c) =>
      isDark(c) ? borderHighlight : lightBorderHighlight;
  static Color textPrimaryFor(BuildContext c) =>
      isDark(c) ? textPrimary : lightTextPrimary;
  static Color textSecondaryFor(BuildContext c) =>
      isDark(c) ? textSecondary : lightTextSecondary;
  static Color textMutedFor(BuildContext c) =>
      isDark(c) ? textMuted : lightTextMuted;
  static Color incomeFor(BuildContext c) => isDark(c) ? income : lightIncome;
  static Color expenseFor(BuildContext c) => isDark(c) ? expense : lightExpense;
  static Color transferFor(BuildContext c) =>
      isDark(c) ? transfer : lightTransfer;
  static Color repaymentFor(BuildContext c) =>
      isDark(c) ? repayment : lightRepayment;
  static Color creditCardExpenseFor(BuildContext c) =>
      isDark(c) ? creditCardExpense : lightCreditCardExpense;
  static Color warningFor(BuildContext c) => isDark(c) ? warning : lightWarning;
  static Color errorFor(BuildContext c) => isDark(c) ? error : lightError;

  static Color chartColor(int index) =>
      chartPalette[index % chartPalette.length];

  static BoxDecoration cardDecoration(
    BuildContext context, {
    Gradient? gradient,
    BorderRadius radius = const BorderRadius.all(Radius.circular(16)),
    bool highlighted = false,
  }) {
    return BoxDecoration(
      gradient: gradient ?? cardGradientFor(context),
      borderRadius: radius,
      border: Border.all(
        color: highlighted ? borderHighlightFor(context) : borderFor(context),
      ),
      boxShadow: highlighted ? glowShadow(context) : const [],
    );
  }

  static List<BoxShadow> glowShadow(BuildContext context) => [
    BoxShadow(
      color: (isDark(context) ? primaryBright : primary).withValues(
        alpha: isDark(context) ? .12 : .07,
      ),
      blurRadius: isDark(context) ? 24 : 16,
      spreadRadius: isDark(context) ? 1 : 0,
    ),
  ];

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
    final radius = BorderRadius.circular(13);
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: accent,
          onPrimary: onAccent,
          secondary: darkMode ? turquoise : primaryDark,
          onSecondary: onAccent,
          surface: surface,
          surfaceContainerHighest: darkMode
              ? backgroundTertiary
              : lightBackgroundTertiary,
          onSurface: text,
          onSurfaceVariant: secondaryText,
          outline: border,
          outlineVariant: border,
          error: darkMode ? error : lightError,
          onError: onAccent,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: border,
      visualDensity: VisualDensity.compact,
      splashFactory: NoSplash.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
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
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          color: text,
          fontSize: 28,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: TextStyle(
          color: text,
          fontSize: 23,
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
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: text,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: TextStyle(
          color: text,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: text, fontSize: 15),
        bodyMedium: TextStyle(color: secondaryText, fontSize: 13),
        bodySmall: TextStyle(color: mutedText, fontSize: 11),
        labelLarge: TextStyle(
          color: text,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        labelSmall: TextStyle(
          color: mutedText,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
      iconTheme: IconThemeData(color: accent, size: 23),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkMode ? backgroundSecondary : lightCardSecondary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintStyle: TextStyle(color: mutedText, fontSize: 13),
        labelStyle: TextStyle(color: secondaryText, fontSize: 13),
        prefixIconColor: secondaryText,
        suffixIconColor: secondaryText,
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: darkMode ? error : lightError),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(
            color: darkMode ? error : lightError,
            width: 1.5,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: onAccent,
          minimumSize: const Size.fromHeight(46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          minimumSize: const Size.fromHeight(46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          side: BorderSide(color: accent.withValues(alpha: .65)),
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
        height: 66,
        indicatorColor: darkMode
            ? darkNavigationIndicator
            : lightNavigationIndicator,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? accent : mutedText,
            size: selected ? 24 : 22,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accent : mutedText,
          );
        }),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: darkMode ? darkNavigation : lightNavigation,
        selectedItemColor: accent,
        unselectedItemColor: mutedText,
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 11,
        ),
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
          borderRadius: BorderRadius.circular(19),
          side: BorderSide(color: border),
        ),
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(color: secondaryText, fontSize: 13),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
