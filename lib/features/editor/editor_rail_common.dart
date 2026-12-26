import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/app_icons.dart' as legacy;
import '../../design_system/icons/app_icons.dart';
import '../../design_system/micro_motion.dart';

/// Sağ dikey araç çubuğu ölçüleri.
abstract final class RailMetrics {
  static const double width = 52;
  static const double iconSize = 38;
  static const double cardWidth = 440;
  static const double cardGap = 10;
  static const double edgeInset = 12;
}

/// Yuvarlatılmış dikey kapsül zemin.
class RailCapsule extends StatelessWidget {
  const RailCapsule({
    super.key,
    required this.child,
    this.width = RailMetrics.width,
  });

  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(width / 2),
        border: Border.all(color: p.border),
        boxShadow: context.popShadow,
      ),
      child: child,
    );
  }
}

/// Kart / panel zemini (referanstaki açık gri, yuvarlatılmış yüzey).
class RailPanelSurface extends StatelessWidget {
  const RailPanelSurface({
    super.key,
    required this.child,
    required this.width,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 16, 16),
  });

  final Widget child;
  final double width;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      width: width,
      padding: padding,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
        boxShadow: context.popShadow,
      ),
      child: child,
    );
  }
}

/// Dikey çubukta kare ikon düğmesi. [legacyTooltip] varsa dışarıda ikinci bir
/// Tooltip katmanı olarak eklenir (eski test/erişilebilirlik adları için).
class RailSquareButton extends StatelessWidget {
  const RailSquareButton({
    super.key,
    this.icon,
    this.appIcon,
    required this.tooltip,
    required this.onTap,
    this.onLongPress,
    this.selected = false,
    this.legacyTooltip,
    this.showChevron = false,
    this.size = RailMetrics.iconSize,
    this.iconSize = 20,
    this.enabled = true,
    this.iconWidget,
    this.highlightBackground = true,
  });

  final IconData? icon;
  final AppIconId? appIcon;
  final Widget? iconWidget;
  final String tooltip;
  final String? legacyTooltip;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool showChevron;
  final double size;
  final double iconSize;
  final bool enabled;

  /// Seçili arka planı bu düğme mi çizsin? Kayan vurgu kullanan alt araç
  /// düğmeleri bunu kapatır.
  final bool highlightBackground;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color fg = !enabled
        ? p.textMuted.withValues(alpha: 0.45)
        : (selected ? p.accent : p.text);
    final Widget glyph =
        iconWidget ??
        (appIcon != null
            ? AppIcon(appIcon!, size: iconSize, color: fg, active: selected)
            : legacy.AppIcon(
                icon,
                size: iconSize,
                color: fg,
                semanticLabel: tooltip,
              ));
    Widget button = Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        triggerMode: onLongPress == null ? null : TooltipTriggerMode.manual,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: AnimatedContainer(
            duration: motionDuration(context, AppMotion.railHighlight),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: selected && highlightBackground
                  ? p.accentSoft
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: InkWell(
              onTap: enabled ? onTap : null,
              onLongPress: enabled ? onLongPress : null,
              focusColor: p.focus.withValues(alpha: 0.20),
              hoverColor: p.text.withValues(
                alpha: context.isDark ? 0.10 : 0.05,
              ),
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    glyph,
                    if (showChevron)
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: legacy.AppIcon(
                          legacy.AppIcons.chevronDown,
                          size: 12,
                          color: fg,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (legacyTooltip != null && legacyTooltip != tooltip) {
      button = Tooltip(
        message: legacyTooltip!,
        triggerMode: TooltipTriggerMode.manual,
        child: button,
      );
    }
    return PressScale(enabled: enabled && onTap != null, child: button);
  }
}

/// Panel içi ince ayraç.
class RailDivider extends StatelessWidget {
  const RailDivider({super.key, this.vertical = false, this.margin = 10});

  final bool vertical;
  final double margin;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      width: vertical ? 1 : null,
      height: vertical ? 24 : 1,
      margin: EdgeInsets.symmetric(
        vertical: vertical ? 0 : margin,
        horizontal: vertical ? margin : 0,
      ),
      color: p.border,
    );
  }
}

/// Referans görünümündeki mavi/gri anahtar (Switch).
class PanelSwitch extends StatelessWidget {
  const PanelSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Transform.scale(
      scale: 0.86,
      child: Switch(
        value: value,
        onChanged: onChanged,
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) => states.contains(WidgetState.selected)
              ? Colors.white
              : p.surfaceRaised,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? p.accent : p.textMuted,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.selected) ? p.accent : p.textMuted,
        ),
        overlayColor: WidgetStatePropertyAll<Color>(
          p.accent.withValues(alpha: 0.12),
        ),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

/// Panel bölüm başlığı (küçük, harf aralıklı gri).
class PanelCaption extends StatelessWidget {
  const PanelCaption(this.text, {super.key, this.letterSpacing = 0.6});

  final String text;
  final double letterSpacing;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Text(
      text,
      style: AppTypography.xs.copyWith(
        color: p.textMuted,
        fontWeight: FontWeight.w500,
        letterSpacing: letterSpacing,
      ),
    );
  }
}
