import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';

/// Özel renk seçici: RGB kaydırıcıları, hazır renkler ve canlı önizleme.
/// Seçilen ARGB değerini döndürür; iptalde `null`.
Future<int?> showCustomColorDialog(
  BuildContext context, {
  required int initialColor,
  String title = 'Özel renk',
}) {
  return showDialog<int>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _CustomColorDialog(initialColor: initialColor, title: title),
  );
}

class _CustomColorDialog extends StatefulWidget {
  const _CustomColorDialog({required this.initialColor, required this.title});

  final int initialColor;
  final String title;

  @override
  State<_CustomColorDialog> createState() => _CustomColorDialogState();
}

class _CustomColorDialogState extends State<_CustomColorDialog> {
  late int _r;
  late int _g;
  late int _b;

  static const List<int> _presets = <int>[
    0xFF1B1B1B,
    0xFF5B5B5B,
    0xFFB3261E,
    0xFFE85D3F,
    0xFFF2C94C,
    0xFFF2994A,
    0xFF1D6B45,
    0xFF4CAF7A,
    0xFF1F3A68,
    0xFF2563A6,
    0xFF6C4BB6,
    0xFFB34D9B,
    0xFF8D6E63,
    0xFF9A4A00,
    0xFF2E9CA6,
    0xFFFDFDFB,
  ];

  @override
  void initState() {
    super.initState();
    _r = (widget.initialColor >> 16) & 0xFF;
    _g = (widget.initialColor >> 8) & 0xFF;
    _b = widget.initialColor & 0xFF;
  }

  int get _argb => 0xFF000000 | (_r << 16) | (_g << 8) | _b;

  String get _hex =>
      '#${_r.toRadixString(16).padLeft(2, '0')}'
              '${_g.toRadixString(16).padLeft(2, '0')}'
              '${_b.toRadixString(16).padLeft(2, '0')}'
          .toUpperCase();

  void _setPreset(int argb) {
    setState(() {
      _r = (argb >> 16) & 0xFF;
      _g = (argb >> 8) & 0xFF;
      _b = argb & 0xFF;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      child: Container(
        key: const ValueKey<String>('custom-color-dialog'),
        width: 360,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border),
          boxShadow: context.popShadow,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      widget.title,
                      style: AppTypography.lg.copyWith(
                        fontSize: 18,
                        color: p.text,
                      ),
                    ),
                  ),
                  Container(
                    key: const ValueKey<String>('custom-color-preview'),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Color(_argb),
                      shape: BoxShape.circle,
                      border: Border.all(color: p.borderInput),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _hex,
                style: AppTypography.sm.copyWith(
                  color: p.textMuted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),
              _channel(
                label: uiText('Kırmızı'),
                value: _r,
                color: const Color(0xFFD64545),
                sliderKey: const ValueKey<String>('custom-color-red'),
                onChanged: (int v) => setState(() => _r = v),
              ),
              _channel(
                label: uiText('Yeşil'),
                value: _g,
                color: const Color(0xFF3E9B5F),
                sliderKey: const ValueKey<String>('custom-color-green'),
                onChanged: (int v) => setState(() => _g = v),
              ),
              _channel(
                label: uiText('Mavi'),
                value: _b,
                color: const Color(0xFF2F6FB5),
                sliderKey: const ValueKey<String>('custom-color-blue'),
                onChanged: (int v) => setState(() => _b = v),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (int i = 0; i < _presets.length; i++)
                    Tooltip(
                      message: (isEnglish
                          ? 'Preset color ${i + 1}'
                          : 'Hazır renk ${i + 1}'),
                      child: InkWell(
                        key: ValueKey<String>('custom-color-preset-$i'),
                        onTap: () => _setPreset(_presets[i]),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Color(_presets[i]),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _argb == _presets[i] ? p.accent : p.border,
                              width: _argb == _presets[i] ? 2.5 : 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  AppButton(
                    label: uiText('Vazgeç'),
                    variant: AppButtonVariant.secondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  AppButton(
                    key: const ValueKey<String>('custom-color-apply'),
                    label: uiText('Uygula'),
                    onPressed: () => Navigator.of(context).pop(_argb),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _channel({
    required String label,
    required int value,
    required Color color,
    required Key sliderKey,
    required ValueChanged<int> onChanged,
  }) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        SizedBox(
          width: 58,
          child: Text(
            label,
            style: AppTypography.xs.copyWith(color: p.textMuted),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: color,
              inactiveTrackColor: color.withValues(alpha: 0.25),
              thumbColor: color,
              overlayColor: color.withValues(alpha: 0.14),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              tickMarkShape: SliderTickMarkShape.noTickMark,
            ),
            child: Slider(
              key: sliderKey,
              value: value.toDouble(),
              min: 0,
              max: 255,
              onChanged: (double v) => onChanged(v.round()),
            ),
          ),
        ),
        SizedBox(
          width: 32,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: AppTypography.xs.copyWith(color: p.textMuted),
          ),
        ),
      ],
    );
  }
}
