import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../app/widgets/app_popover.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'color_picker_controls.dart';
import 'color_picker_hsv.dart';
import '../../design_system/app_icons.dart';

/// Sağ çubuktaki renk dairesinden sola açılan iki sayfalı renk seçici.
/// 1. sayfa: 2 satır hazır renk + sağ altta özel renk (gökkuşağı) düğmesi.
/// 2. sayfa: HSV alanı, ton kaydırıcısı, #HEX kodu, geri ve onay.
Future<void> showColorPickerPopover(
  BuildContext context, {
  required BuildContext anchorContext,
  required int initialColor,
  required ValueChanged<int> onColorSelected,
  String title = 'Renk seç',
}) {
  return showAppPopover(
    context,
    anchorContext: anchorContext,
    width: 316,
    direction: AppPopoverDirection.leftOfAnchor,
    showArrow: true,
    barrierLabel: uiText('Renk seçiciyi kapat'),
    builder: (BuildContext popContext, VoidCallback dismiss) {
      return AppPopoverSurface(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        child: _ColorPickerCard(
          initialColor: initialColor,
          title: uiText(title),
          onApply: (int argb) {
            onColorSelected(argb);
            dismiss();
          },
        ),
      );
    },
  );
}

String _hex(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

class _ColorPickerCard extends StatefulWidget {
  const _ColorPickerCard({
    required this.initialColor,
    required this.title,
    required this.onApply,
  });

  final int initialColor;
  final String title;
  final ValueChanged<int> onApply;

  @override
  State<_ColorPickerCard> createState() => _ColorPickerCardState();
}

class _ColorPickerCardState extends State<_ColorPickerCard> {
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

  final PageController _pageController = PageController();
  late int _selectedColor = widget.initialColor;
  late HSVColor _hsv = HSVColor.fromColor(Color(widget.initialColor));

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: AppMotion.colorPage,
      curve: AppMotion.easeOutCubic,
    );
  }

  void _selectPreset(int argb) {
    setState(() {
      _selectedColor = argb;
      _hsv = HSVColor.fromColor(Color(argb));
    });
  }

  void _setHsv(HSVColor color) {
    setState(() {
      _hsv = color;
      _selectedColor = color.toColor().toARGB32() | 0xFF000000;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      key: const ValueKey<String>('custom-color-dialog'),
      child: SizedBox(
        height: 228,
        child: PageView(
          key: const ValueKey<String>('color-picker-pages'),
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: <Widget>[_buildPresetPage(p), _buildHsvPage(p)],
        ),
      ),
    );
  }

  Widget _buildPresetPage(AppPalette p) {
    Widget row(int offset) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          for (int i = 0; i < 8; i++)
            ColorPresetSwatch(
              index: offset + i,
              argb: _presets[offset + i],
              selected: _selectedColor == _presets[offset + i],
              onTap: () => _selectPreset(_presets[offset + i]),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                widget.title,
                style: AppTypography.sm.copyWith(
                  color: p.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              _hex(_selectedColor),
              key: const ValueKey<String>('color-picker-selected-hex'),
              style: AppTypography.xs.copyWith(
                color: p.textMuted,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        row(0),
        const SizedBox(height: 6),
        row(8),
        const Spacer(),
        Row(
          children: <Widget>[
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Color(_selectedColor | 0xFF000000),
                shape: BoxShape.circle,
                border: Border.all(color: p.borderInput),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                uiText('Hazır renkler'),
                style: AppTypography.xs.copyWith(color: p.textMuted),
              ),
            ),
            AppButton(
              key: const ValueKey<String>('custom-color-apply'),
              label: uiText('Uygula'),
              size: AppButtonSize.sm,
              onPressed: () => widget.onApply(_selectedColor),
            ),
            const SizedBox(width: 6),
            RainbowColorButton(onTap: () => _goToPage(1)),
          ],
        ),
      ],
    );
  }

  Widget _buildHsvPage(AppPalette p) {
    final int argb = _hsv.toColor().toARGB32() | 0xFF000000;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HsvColorField(color: _hsv, onChanged: _setHsv),
        const SizedBox(height: 8),
        HueSlider(
          hue: _hsv.hue,
          onChanged: (double hue) => _setHsv(_hsv.withHue(hue)),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: Color(argb),
                shape: BoxShape.circle,
                border: Border.all(color: p.borderInput),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _hex(argb),
              key: const ValueKey<String>('color-picker-hex'),
              style: AppTypography.sm.copyWith(
                color: p.text,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
            const Spacer(),
            Text('HSV', style: AppTypography.xs.copyWith(color: p.textMuted)),
          ],
        ),
        const Spacer(),
        Row(
          children: <Widget>[
            AppButton(
              key: const ValueKey<String>('color-picker-back'),
              label: uiText('Geri'),
              icon: AppIcons.arrowLeft,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.sm,
              onPressed: () => _goToPage(0),
            ),
            const Spacer(),
            AppButton(
              key: const ValueKey<String>('color-picker-confirm'),
              label: uiText('Onayla'),
              icon: AppIcons.check,
              size: AppButtonSize.sm,
              onPressed: () => widget.onApply(argb),
            ),
          ],
        ),
      ],
    );
  }
}
