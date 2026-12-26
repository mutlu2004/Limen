import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import 'editor_rail_common.dart';

/// Alt araç panellerindeki etiketli 0..1 sürgüsü (yüzde gösterimiyle).
class RailPanelSliderRow extends StatelessWidget {
  const RailPanelSliderRow({
    super.key,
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
    final String id = sliderKey is ValueKey<String>
        ? (sliderKey as ValueKey<String>).value
        : 'slider';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: PanelCaption(label, letterSpacing: 0.4)),
            Text(
              '$percent%',
              key: ValueKey<String>('$id-value'),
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

/// Etiket + sağda anahtar satırı.
class RailPanelToggleRow extends StatelessWidget {
  const RailPanelToggleRow({
    super.key,
    required this.label,
    required this.rowKey,
    required this.switchKey,
    required this.value,
    required this.onChanged,
    this.leading,
  });

  final String label;
  final Key rowKey;
  final Key switchKey;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: rowKey,
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(8),
        focusColor: p.focus.withValues(alpha: 0.16),
        hoverColor: p.text.withValues(alpha: context.isDark ? 0.06 : 0.03),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: Row(
            children: <Widget>[
              if (leading != null) ...<Widget>[
                leading!,
                const SizedBox(width: 10),
              ],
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
              PanelSwitch(key: switchKey, value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

/// Panel içi vurgulu / tehlike metin düğmesi.
class RailPanelActionButton extends StatelessWidget {
  const RailPanelActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color fg = danger ? p.danger : p.accent;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        focusColor: fg.withValues(alpha: 0.14),
        hoverColor: fg.withValues(alpha: 0.08),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                style: AppTypography.sm.copyWith(
                  fontSize: 15,
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mürekkep yüzeye yakınsa karşıt bir zemin gösterir.
class InkPreviewSurface extends StatelessWidget {
  const InkPreviewSurface({super.key, required this.ink, required this.child});

  final Color ink;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final luminance = ink.computeLuminance() + 0.05;
    final surface = palette.surface.computeLuminance() + 0.05;
    final ratio = luminance / surface;
    return Container(
      height: 92,
      decoration: BoxDecoration(
        color: ratio > 1 / 3 && ratio < 3 ? palette.text : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

/// Panel kart başlığı.
class RailPanelTitle extends StatelessWidget {
  const RailPanelTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Text(
      text,
      style: AppTypography.lg.copyWith(
        color: p.text,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
