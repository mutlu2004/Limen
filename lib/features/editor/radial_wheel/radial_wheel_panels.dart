import 'package:x_notebook/core/ui_text.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design_system/app_tokens.dart';
import '../ink_palette.dart';
import '../pen_preview.dart';
import 'radial_panel_shell.dart';
import 'radial_wheel_binding.dart';
import 'radial_wheel_button.dart';
import 'radial_wheel_glyphs.dart';

/// Kalınlık paneli boyutu (en az bir seçenek satırı + başlık).
Size radialWidthPanelSize(int count) =>
    Size(math.max(204.0, 24 + count * 46 + math.max(0, count - 1) * 8), 104);

/// Renk paneli boyutu: 5 sütunlu ızgara + başlık.
Size radialColorPanelSize(int count) {
  final int safe = math.max(1, count);
  final int cols = math.min(5, safe);
  final int rows = (safe / 5).ceil();
  return Size(24 + cols * 36 + (cols - 1) * 8, 60 + rows * 36 + (rows - 1) * 8);
}

/// Hızlı kalınlık seçenekleri (aktif araca göre 3-4 seçenek).
class RadialWidthPanel extends StatelessWidget {
  const RadialWidthPanel({
    super.key,
    required this.spec,
    required this.onSelected,
  });

  final RadialWidthSpec spec;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Size size = radialWidthPanelSize(spec.choices.length);
    final int selected = spec.selectedIndex;
    return RadialPanelShell(
      key: const ValueKey<String>('quick-wheel-width-panel'),
      width: size.width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          radialPanelHeader(context, spec.caption, trailing: spec.currentName),
          const SizedBox(height: 8),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (int i = 0; i < spec.choices.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 8),
                  RadialWheelButton(
                    key: ValueKey<String>('quick-width-option-$i'),
                    tooltip: (isEnglish
                        ? 'Quick width: ${spec.choices[i].name}'
                        : 'Hızlı kalınlık: ${spec.choices[i].name}'),
                    selected: i == selected,
                    onTap: () => onSelected(i),
                    child: StrokeWidthGlyph(
                      thickness: spec.choices[i].visualWidth,
                      color: i == selected ? p.accent : p.text,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hızlı renk seçici: aktif araca göre hazır renkler + özel renk.
class RadialColorPanel extends StatelessWidget {
  const RadialColorPanel({
    super.key,
    required this.options,
    required this.activeColor,
    required this.onSelected,
    this.onCustom,
  });

  final List<InkColorOption> options;
  final int activeColor;
  final ValueChanged<int> onSelected;
  final void Function(BuildContext anchor)? onCustom;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool custom = onCustom != null;
    final Size size = radialColorPanelSize(options.length + (custom ? 1 : 0));
    return RadialPanelShell(
      key: const ValueKey<String>('quick-wheel-color-panel'),
      width: size.width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: size.width - 24,
            child: radialPanelHeader(context, uiText('Hızlı renk seçici')),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (int i = 0; i < options.length; i++)
                RadialWheelButton(
                  key: ValueKey<String>('quick-color-option-$i'),
                  size: 36,
                  tooltip: (isEnglish
                      ? 'Quick color: ${options[i].name}'
                      : 'Hızlı renk: ${options[i].name}'),
                  selected: options[i].argb == activeColor,
                  onTap: () => onSelected(options[i].argb),
                  child: ColorDotGlyph(
                    argb: options[i].argb,
                    selected: options[i].argb == activeColor,
                    ringColor: p.accent,
                    borderColor: p.borderInput,
                    size: 22,
                  ),
                ),
              if (custom)
                Builder(
                  builder: (BuildContext anchorContext) {
                    return RadialWheelButton(
                      key: const ValueKey<String>('quick-color-custom'),
                      size: 36,
                      tooltip: uiText('Özel renk seç'),
                      onTap: () => onCustom!(anchorContext),
                      child: DashedAddCircle(color: p.text, size: 22),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
