import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../core/ink/pen_engine.dart';
import '../../design_system/app_tokens.dart';
import 'editor_rail_common.dart';
import 'editor_state.dart';
import 'rail_panel_controls.dart';
import 'ink_palette.dart';
import 'pen_preview.dart';
import 'pen_width_mm_controls.dart';
import '../../design_system/app_icons.dart';

/// Aktif kalem ikonuna tekrar basınca açılan seçenek kartı:
/// canlı önizleme, 3 uç türü, basınç/stabilizasyon kaydırıcıları ve ayarlar.
class PenOptionsCard extends StatelessWidget {
  const PenOptionsCard({
    super.key,
    required this.state,
    required this.width,
    required this.onPenTypeChanged,
    required this.onPenWidthMmChanged,
    required this.onPressureChanged,
    required this.onStabilizationChanged,
    required this.onSharpnessChanged,
    required this.onDrawAndHoldChanged,
    required this.onPenPatternChanged,
    required this.onPenMovements,
  });

  final EditorState state;
  final double width;
  final ValueChanged<PenType> onPenTypeChanged;
  final ValueChanged<double> onPenWidthMmChanged;
  final ValueChanged<double> onPressureChanged;
  final ValueChanged<double> onStabilizationChanged;
  final ValueChanged<double> onSharpnessChanged;
  final ValueChanged<bool> onDrawAndHoldChanged;
  final ValueChanged<String> onPenPatternChanged;
  final VoidCallback onPenMovements;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color penColor = Color(state.penColor);
    return Semantics(
      container: true,
      label: uiText('Kalem seçenekleri'),
      child: RailPanelSurface(
        key: const ValueKey<String>('pen-options-card'),
        width: width,
        padding: const EdgeInsets.fromLTRB(20, 16, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RailPanelTitle(state.penType.label),
            const SizedBox(height: 8),
            InkPreviewSurface(
              ink: penColor,
              child: CustomPaint(
                key: const ValueKey<String>('pen-preview-curve'),
                painter: PenPreviewPainter(
                  penType: state.penType,
                  baseWidth: state.penWidth,
                  sensitivity: state.pressureSensitivity,
                  sharpness: state.tipSharpness,
                  color: penColor,
                  dashed: state.penPattern == 'dashed',
                ),
              ),
            ),
            const SizedBox(height: 8),
            PenWidthMmControls(
              widthMm: state.penWidthMm,
              onChanged: onPenWidthMmChanged,
            ),
            const RailDivider(margin: 8),
            Row(
              children: <Widget>[
                for (final PenType type in PenType.values)
                  Expanded(
                    child: _PenTypeTile(
                      key: ValueKey<String>('pen-type-${type.key}'),
                      type: type,
                      selected: state.penType == type,
                      onTap: () => onPenTypeChanged(type),
                    ),
                  ),
              ],
            ),
            const RailDivider(margin: 12),
            if (state.penType == PenType.fountain) ...<Widget>[
              KeyedSubtree(
                key: const ValueKey<String>('pen-tip-sharpness-slider'),
                child: _SliderRow(
                  label: uiText('UÇ KESKİNLİĞİ'),
                  value: state.tipSharpness,
                  sliderKey: const ValueKey<String>('pen-sharpness-slider'),
                  onChanged: onSharpnessChanged,
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (state.penType != PenType.ballpoint) ...<Widget>[
              _SliderRow(
                label: uiText('BASINÇ DUYARLILIĞI'),
                value: state.pressureSensitivity,
                sliderKey: const ValueKey<String>('pen-pressure-slider'),
                onChanged: onPressureChanged,
              ),
              const SizedBox(height: 6),
            ],
            _SliderRow(
              label: uiText('ÇİZGİ STABİLİZASYONU'),
              value: state.penStabilization,
              sliderKey: const ValueKey<String>('pen-stabilization-slider'),
              onChanged: onStabilizationChanged,
            ),
            const RailDivider(margin: 12),
            PanelCaption(uiText('AYARLAR'), letterSpacing: 1.1),
            const SizedBox(height: 2),
            _SettingsRow(
              label: uiText('Çiz ve tut'),
              rowKey: const ValueKey<String>('pen-draw-hold-row'),
              trailing: PanelSwitch(
                key: const ValueKey<String>('pen-draw-hold-switch'),
                value: state.penDrawHold,
                onChanged: onDrawAndHoldChanged,
              ),
              onTap: () => onDrawAndHoldChanged(!state.penDrawHold),
            ),
            _SettingsRow(
              label: uiText('Kalem hareketleri'),
              rowKey: const ValueKey<String>('pen-movements-row'),
              trailing: AppIcon(
                AppIcons.chevronRight,
                size: 20,
                color: p.textMuted,
              ),
              onTap: onPenMovements,
            ),
            _SettingsRow(
              label: uiText('Çizgi deseni'),
              rowKey: const ValueKey<String>('pen-pattern-row'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (final InkPatternOption option in InkPalette.patterns)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _PatternChip(
                        key: ValueKey<String>('pen-pattern-${option.key}'),
                        label: option.label,
                        selected: state.penPattern == option.key,
                        onTap: () => onPenPatternChanged(option.key),
                      ),
                    ),
                ],
              ),
              onTap: null,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                uiText('Stylus Dokunmatik Kalem Bağlantısını Kes'),
                style: AppTypography.xs.copyWith(
                  color: p.danger.withValues(alpha: 0.78),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PenTypeTile extends StatelessWidget {
  const _PenTypeTile({
    super.key,
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final PenType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Tooltip(
      message: type.label,
      child: Semantics(
        button: true,
        selected: selected,
        label: type.label,
        child: Material(
          color: selected ? p.surfaceRaised : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            focusColor: p.focus.withValues(alpha: 0.18),
            hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
            child: Container(
              height: 78,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: selected
                    ? <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  PenTypeGlyph(type: type, size: 20),
                  const SizedBox(height: 8),
                  Text(
                    type.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    softWrap: true,
                    style: AppTypography.xs.copyWith(
                      fontSize: 12.5,
                      height: 1.2,
                      color: p.text,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.sliderKey,
    required this.onChanged,
  });

  final String label;
  final double value;
  final Key sliderKey;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int percent = (value.clamp(0.0, 1.0) * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: PanelCaption(label, letterSpacing: 0.4)),
            Text(
              '$percent%',
              key: ValueKey<String>(
                '${(sliderKey as ValueKey<String>).value}-value',
              ),
              style: AppTypography.xs.copyWith(
                color: p.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        SizedBox(
          height: 30,
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: p.accent,
              inactiveTrackColor: p.textMuted.withValues(alpha: 0.45),
              thumbColor: p.accent,
              overlayColor: p.accent.withValues(alpha: 0.14),
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 8,
                elevation: 2,
              ),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 15),
              tickMarkShape: SliderTickMarkShape.noTickMark,
              showValueIndicator: ShowValueIndicator.never,
            ),
            child: Slider(
              key: sliderKey,
              value: value.clamp(0.0, 1.0),
              divisions: 20,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.label,
    required this.rowKey,
    required this.trailing,
    this.onTap,
  });

  final String label;
  final Key rowKey;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: rowKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        focusColor: p.focus.withValues(alpha: 0.16),
        hoverColor: p.text.withValues(alpha: context.isDark ? 0.06 : 0.03),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.sm.copyWith(
                    fontSize: 15,
                    color: p.text,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _PatternChip extends StatelessWidget {
  const _PatternChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish ? '$label line' : '$label çizgi'),
      child: Material(
        color: selected ? p.accentSoft : p.surfaceRaised,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? p.accent : p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          focusColor: p.focus.withValues(alpha: 0.18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(
              label,
              style: AppTypography.xs.copyWith(
                color: selected ? p.accent : p.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
