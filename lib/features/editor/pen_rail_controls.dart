import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/micro_motion.dart';
import 'editor_rail_common.dart';
import 'editor_state.dart';
import 'ink_palette.dart';
import '../../design_system/app_icons.dart' as legacy;
import '../../design_system/icons/app_icons.dart';

/// Kalem çubuğundaki bir yuvayı (kalınlık / hızlı renk) 150 ms'lik yatay
/// kayma olmadan yumuşak ölçek + solma ile değiştirir.
class PenRailAnimatedSlot extends StatelessWidget {
  const PenRailAnimatedSlot({
    super.key,
    required this.slotKey,
    required this.childKey,
    required this.child,
  });

  final Key slotKey;
  final Key childKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      key: slotKey,
      duration: motionDuration(context, AppMotion.railSlot),
      switchInCurve: AppMotion.easeOutCubic,
      switchOutCurve: AppMotion.easeOutCubic,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(key: childKey, child: child),
    );
  }
}

class PenRailToolSlot {
  const PenRailToolSlot({
    required this.tool,
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    this.legacyTooltip,
  });

  final EditorTool tool;
  final Key buttonKey;
  final AppIconId icon;
  final String tooltip;
  final String? legacyTooltip;
}

/// Vurgu kutusu kayan bir Stack içinde çizilen alt araç düğmesi.
class PenRailToolButton extends StatelessWidget {
  const PenRailToolButton({
    super.key,
    required this.slot,
    required this.selected,
    required this.showChevron,
    required this.onTap,
    this.onLongPress,
  });

  final PenRailToolSlot slot;
  final bool selected;
  final bool showChevron;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: RailSquareButton(
        key: slot.buttonKey,
        appIcon: slot.icon,
        tooltip: slot.tooltip,
        legacyTooltip: slot.legacyTooltip,
        selected: selected,
        showChevron: showChevron,
        highlightBackground: false,
        onTap: onTap,
        onLongPress: onLongPress,
      ),
    );
  }
}

class PenRailWidthButton extends StatelessWidget {
  const PenRailWidthButton({
    required this.sampleHeight,
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final InkWidthOption option;
  final double sampleHeight;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String tooltip = (isEnglish
        ? 'Width: ${option.name}'
        : 'Kalınlık: ${option.name}');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          selected: selected,
          label: tooltip,
          child: Material(
            color: selected
                ? p.text.withValues(alpha: context.isDark ? 0.22 : 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              focusColor: p.focus.withValues(alpha: 0.2),
              hoverColor: p.text.withValues(
                alpha: context.isDark ? 0.10 : 0.05,
              ),
              child: SizedBox(
                width: 38,
                height: 36,
                child: Center(
                  child: AnimatedContainer(
                    duration: motionDuration(context, AppMotion.railSlot),
                    curve: AppMotion.easeOutCubic,
                    width: 22,
                    key: const ValueKey<String>('rail-width-sample'),
                    height: sampleHeight,
                    decoration: BoxDecoration(
                      color: p.text,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PenRailColorButton extends StatelessWidget {
  const PenRailColorButton({
    super.key,
    required this.option,
    required this.selected,
    required this.tooltip,
    required this.onTap,
  });

  final InkColorOption option;
  final bool selected;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double diameter = selected ? 26 : 24;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          selected: selected,
          label: tooltip,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              focusColor: p.focus.withValues(alpha: 0.2),
              child: SizedBox(
                width: 38,
                height: 34,
                child: Center(
                  child: AnimatedContainer(
                    duration: motionDuration(context, AppMotion.railSlot),
                    curve: AppMotion.easeOutCubic,
                    width: diameter,
                    height: diameter,
                    decoration: BoxDecoration(
                      color: option.color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? p.accent
                            : (option.color.computeLuminance() > 0.55
                                  ? p.textMuted
                                  : p.text.withValues(alpha: 0.25)),
                        width: selected ? 2.5 : 1,
                      ),
                      boxShadow: selected
                          ? <BoxShadow>[
                              BoxShadow(
                                color: p.accent.withValues(alpha: 0.30),
                                blurRadius: 0,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: selected
                        ? legacy.AppIcon(
                            legacy.AppIcons.check,
                            size: 14,
                            color: option.color.computeLuminance() > 0.55
                                ? Colors.black87
                                : Colors.white,
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
