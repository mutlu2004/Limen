import 'package:flutter/material.dart';

import '../../../design_system/app_tokens.dart';
import '../../../design_system/icons/app_icons.dart';
import '../../../design_system/micro_motion.dart';

/// Hızlı araç tekerinin yuvarlak düğmesi (Kore ince ikon veya özel glyph).
class RadialWheelButton extends StatelessWidget {
  const RadialWheelButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    this.appIcon,
    this.icon,
    this.child,
    this.enabled = true,
    this.selected = false,
    this.iconColor,
    this.size = 46,
    this.pulse,
  }) : assert(appIcon != null || icon != null || child != null);

  final String tooltip;
  final VoidCallback onTap;
  final AppIconId? appIcon;
  final IconData? icon;
  final Widget? child;
  final bool enabled;
  final bool selected;
  final Color? iconColor;
  final double size;

  /// Verilirse ikon her sinyalde kısa bir ölçek nabzı yapar (ör. Geri Al).
  final Listenable? pulse;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color fg = !enabled
        ? p.textMuted.withValues(alpha: 0.42)
        : (selected ? p.accent : (iconColor ?? p.text));
    final Widget glyph =
        child ??
        (appIcon != null
            ? AppIcon(appIcon!, size: size * 0.48, color: fg, active: selected)
            : Icon(icon, size: size * 0.46, color: fg));
    final Widget glyphChild = pulse == null
        ? glyph
        : PulseOnNotify(listenable: pulse, child: glyph);
    return PressScale(
      enabled: enabled,
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          enabled: enabled,
          selected: selected,
          label: tooltip,
          child: Material(
            color: enabled
                ? (selected ? p.accentSoft : p.surfaceRaised)
                : p.surfaceRaised.withValues(alpha: 0.72),
            shape: CircleBorder(
              side: BorderSide(
                color: selected ? p.accent : p.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            elevation: enabled ? 3 : 0,
            shadowColor: p.scrim.withValues(alpha: 0.35),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onTap : null,
              customBorder: const CircleBorder(),
              focusColor: p.focus.withValues(alpha: 0.20),
              hoverColor: p.text.withValues(
                alpha: context.isDark ? 0.10 : 0.05,
              ),
              child: SizedBox(
                width: size,
                height: size,
                child: Center(child: glyphChild),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
