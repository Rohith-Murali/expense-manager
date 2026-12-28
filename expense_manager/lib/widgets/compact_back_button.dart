import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class CompactBackButton extends StatelessWidget {
  const CompactBackButton({
    required this.onPressed,
    required this.tooltip,
    this.size = 36,
    super.key,
  });

  final VoidCallback onPressed;
  final String tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: const Icon(Icons.arrow_back),
          iconSize: size / 2,
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tightFor(width: size, height: size),
          style: IconButton.styleFrom(
            foregroundColor: isDark
                ? AppTheme.primaryBright
                : AppTheme.primaryDark,
            backgroundColor: isDark ? AppTheme.card : AppTheme.lightCard,
            side: BorderSide(
              color: isDark ? AppTheme.border : AppTheme.lightBorder,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}
