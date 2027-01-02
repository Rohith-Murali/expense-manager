import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'app_icons.dart';

class AppIcon extends StatelessWidget {
  const AppIcon({
    super.key,
    required this.iconKey,
    this.size = 22,
    this.color,
    this.containerSize,
    this.containerColor,
    this.gradient,
    this.radius = 12,
    this.selected = false,
    this.disabled = false,
    this.glow = false,
    this.padding,
  });

  final String? iconKey;
  final double size;
  final Color? color;
  final double? containerSize;
  final Color? containerColor;
  final Gradient? gradient;
  final double radius;
  final bool selected;
  final bool disabled;
  final bool glow;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final accent = disabled
        ? Theme.of(context).disabledColor
        : color ?? AppTheme.primaryFor(context);
    final icon = Icon(AppIcons.iconData(iconKey), size: size, color: accent);
    if (containerSize == null &&
        containerColor == null &&
        gradient == null &&
        padding == null &&
        !selected &&
        !glow) {
      return icon;
    }

    return Container(
      width: containerSize,
      height: containerSize,
      padding: padding,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: gradient == null
            ? containerColor ?? accent.withValues(alpha: .12)
            : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: selected ? Border.all(color: accent, width: 1.5) : null,
        boxShadow: glow
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: .22),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: icon,
    );
  }
}
