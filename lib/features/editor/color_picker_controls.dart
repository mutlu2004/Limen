import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/app_icons.dart';

/// Renk seçici popover'ındaki hazır renk dairesi.
class ColorPresetSwatch extends StatelessWidget {
  const ColorPresetSwatch({
    super.key,
    required this.index,
    required this.argb,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final int argb;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = Color(argb);
    final Color checkColor = color.computeLuminance() > 0.55
        ? Colors.black87
        : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish
          ? 'Preset color ${index + 1}'
          : 'Hazır renk ${index + 1}'),
      child: Tooltip(
        message: (isEnglish
            ? 'Preset color ${index + 1}'
            : 'Hazır renk ${index + 1}'),
        child: InkWell(
          key: ValueKey<String>('custom-color-preset-$index'),
          onTap: onTap,
          customBorder: const CircleBorder(),
          focusColor: p.focus.withValues(alpha: 0.2),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Center(
              child: AnimatedContainer(
                duration: AppMotion.railSlot,
                curve: AppMotion.easeOutCubic,
                width: selected ? 30 : 28,
                height: selected ? 30 : 28,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? p.accent
                        : (color.computeLuminance() > 0.55
                              ? p.textMuted
                              : p.borderInput),
                    width: selected ? 2.5 : 1,
                  ),
                  boxShadow: selected
                      ? <BoxShadow>[
                          BoxShadow(
                            color: p.accent.withValues(alpha: 0.28),
                            blurRadius: 0,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
                child: selected
                    ? AppIcon(AppIcons.check, size: 15, color: checkColor)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1. sayfanın sağ altındaki gökkuşağı (özel renk) düğmesi.
class RainbowColorButton extends StatelessWidget {
  const RainbowColorButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Tooltip(
      message: uiText('Özel renk'),
      child: Semantics(
        button: true,
        label: uiText('Özel renk'),
        child: InkWell(
          key: const ValueKey<String>('color-picker-custom-button'),
          onTap: onTap,
          customBorder: const CircleBorder(),
          focusColor: p.focus.withValues(alpha: 0.2),
          child: Container(
            width: 34,
            height: 34,
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: <Color>[
                  Color(0xFFFF3B30),
                  Color(0xFFFF9500),
                  Color(0xFFFFCC00),
                  Color(0xFF34C759),
                  Color(0xFF32ADE6),
                  Color(0xFF007AFF),
                  Color(0xFFAF52DE),
                  Color(0xFFFF2D55),
                  Color(0xFFFF3B30),
                ],
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: p.surfaceRaised,
                shape: BoxShape.circle,
                border: Border.all(color: p.border),
              ),
              child: AppIcon(AppIcons.palette, size: 16, color: p.text),
            ),
          ),
        ),
      ),
    );
  }
}
