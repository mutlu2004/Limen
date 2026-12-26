import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../core/units/paper_units.dart';
import '../../design_system/app_tokens.dart';
import 'editor_rail_common.dart';

/// Kalem panelindeki milimetre tabanlı kalınlık kontrolleri:
/// tek tıkla seçilebilen hazır kalınlıklar (0.3 / 0.5 / 0.7 / 1.0 mm) ve
/// anlık mm değerini gösteren ince ayar sürgüsü (0.2 – 3.0 mm).
class PenWidthMmControls extends StatelessWidget {
  const PenWidthMmControls({
    super.key,
    required this.widthMm,
    required this.onChanged,
  });

  /// Geçerli kalem kalınlığı (mm).
  final double widthMm;

  /// Sürgü veya hızlı buton seçildiğinde yeni mm değeri.
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double current = clampPenWidthMm(widthMm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: PanelCaption(uiText('KALINLIK (mm)'), letterSpacing: 0.4),
            ),
            Text(
              formatPenWidthMm(current),
              key: const ValueKey<String>('pen-width-mm-value'),
              style: AppTypography.xs.copyWith(
                color: p.text,
                fontWeight: FontWeight.w600,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            for (int i = 0; i < kQuickPenWidthsMm.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _QuickWidthButton(
                  key: ValueKey<String>(
                    'pen-width-mm-${kQuickPenWidthsMm[i].toStringAsFixed(1)}',
                  ),
                  mm: kQuickPenWidthsMm[i],
                  selected: (current - kQuickPenWidthsMm[i]).abs() < 0.005,
                  onTap: () => onChanged(kQuickPenWidthsMm[i]),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        SizedBox(
          height: 30,
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: p.accent,
              inactiveTrackColor: p.textMuted.withValues(alpha: 0.4),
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
              key: const ValueKey<String>('pen-width-mm-slider'),
              value: current,
              min: kMinPenWidthMm,
              max: kMaxPenWidthMm,
              divisions: ((kMaxPenWidthMm - kMinPenWidthMm) / 0.05).round(),
              onChanged: (double value) {
                // 0.05 mm adımlarına yuvarla (kayan nokta gürültüsünü önler).
                final double snapped = (value * 20).round() / 20;
                onChanged(snapped);
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '${kMinPenWidthMm.toStringAsFixed(1)} mm',
                style: AppTypography.xs.copyWith(
                  color: p.textMuted,
                  fontSize: 10.5,
                ),
              ),
              Text(
                '${kMaxPenWidthMm.toStringAsFixed(1)} mm',
                style: AppTypography.xs.copyWith(
                  color: p.textMuted,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickWidthButton extends StatelessWidget {
  const _QuickWidthButton({
    super.key,
    required this.mm,
    required this.selected,
    required this.onTap,
  });

  final double mm;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String label = formatQuickPenWidthMm(mm);
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish ? 'Pen width $label' : 'Kalem kalınlığı $label'),
      child: Tooltip(
        message: (isEnglish ? 'Pen width: $label' : 'Kalem kalınlığı: $label'),
        child: Material(
          color: selected ? p.accentSoft : p.surfaceRaised,
          shape: StadiumBorder(
            side: BorderSide(color: selected ? p.accent : p.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            focusColor: p.focus.withValues(alpha: 0.18),
            hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
            child: SizedBox(
              height: 34,
              child: Center(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.xs.copyWith(
                    color: selected ? p.accent : p.text,
                    fontWeight: FontWeight.w600,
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
