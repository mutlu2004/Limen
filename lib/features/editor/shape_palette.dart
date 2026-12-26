import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../core/ink/shape_geometry.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'ink_palette.dart';
import '../../design_system/app_icons.dart';

IconData shapeKindIcon(ShapeKind kind) {
  return switch (kind) {
    ShapeKind.line => AppIcons.line,
    ShapeKind.connector => AppIcons.connector,
    ShapeKind.curve => AppIcons.curve,
    ShapeKind.rect => AppIcons.square,
    ShapeKind.ellipse => AppIcons.circle,
    ShapeKind.triangle => AppIcons.triangle,
    ShapeKind.diamond => AppIcons.diamond,
    ShapeKind.polygon => AppIcons.hexagon,
  };
}

/// S27 — Sağ kenarda açılan şekil paleti: şekil türleri, 3 kalınlık ve
/// genişletilebilir renk/desen/dolgu/tanıma seçenekleri.
class ShapePalette extends StatefulWidget {
  const ShapePalette({
    super.key,
    required this.selectedKind,
    required this.strokeWidth,
    required this.color,
    required this.dashed,
    required this.fill,
    required this.recognition,
    required this.onKindSelected,
    required this.onWidthSelected,
    required this.onColorSelected,
    required this.onDashedChanged,
    required this.onFillChanged,
    required this.onRecognitionChanged,
  });

  final ShapeKind selectedKind;
  final double strokeWidth;
  final int color;
  final bool dashed;
  final bool fill;
  final bool recognition;
  final ValueChanged<ShapeKind> onKindSelected;
  final ValueChanged<double> onWidthSelected;
  final ValueChanged<int> onColorSelected;
  final ValueChanged<bool> onDashedChanged;
  final ValueChanged<bool> onFillChanged;
  final ValueChanged<bool> onRecognitionChanged;

  @override
  State<ShapePalette> createState() => _ShapePaletteState();
}

class _ShapePaletteState extends State<ShapePalette> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      container: true,
      label: uiText('Şekil paleti'),
      child: Container(
        key: const ValueKey<String>('shape-palette'),
        width: _expanded
            ? AppLayout.editorShapePaletteExpandedWidth
            : AppLayout.editorShapePaletteWidth,
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.xs,
          horizontal: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(color: p.border),
          boxShadow: context.popShadow,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final ShapeKind kind in ShapeKind.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: AppIconButton(
                    key: ValueKey<String>('shape-option-${kind.key}'),
                    icon: shapeKindIcon(kind),
                    tooltip: (isEnglish
                        ? 'Shape: ${kind.label}'
                        : 'Şekil: ${kind.label}'),
                    size: 40,
                    selected: widget.selectedKind == kind,
                    onPressed: () => widget.onKindSelected(kind),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Divider(height: 1, color: p.border),
              ),
              for (int i = 0; i < InkPalette.widths.length; i++)
                _ShapeWidthChoice(
                  key: ValueKey<String>('shape-width-$i'),
                  option: InkPalette.widths[i],
                  selected: widget.strokeWidth == InkPalette.widths[i].width,
                  onTap: () =>
                      widget.onWidthSelected(InkPalette.widths[i].width),
                ),
              const SizedBox(height: AppSpacing.xxs),
              Center(
                child: Semantics(
                  button: true,
                  expanded: _expanded,
                  label: _expanded
                      ? uiText('Şekil seçeneklerini kapat')
                      : uiText('Şekil seçeneklerini aç'),
                  child: Tooltip(
                    message: _expanded
                        ? uiText('Şekil seçeneklerini kapat')
                        : uiText('Şekil seçeneklerini aç'),
                    child: InkWell(
                      key: const ValueKey<String>('shape-palette-expand'),
                      onTap: () => setState(() => _expanded = !_expanded),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: p.accent,
                          shape: BoxShape.circle,
                        ),
                        child: AppIcon(
                          _expanded ? AppIcons.chevronUp : AppIcons.chevronDown,
                          size: 22,
                          color: p.onAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_expanded) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Divider(height: 1, color: p.border),
                ),
                Text(
                  uiText('Renk'),
                  style: AppTypography.xs.copyWith(
                    color: p.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Wrap(
                  spacing: AppSpacing.xxs,
                  runSpacing: AppSpacing.xxs,
                  children: <Widget>[
                    for (final InkColorOption option in InkPalette.colors)
                      _ShapeColorSwatch(
                        key: ValueKey<String>('shape-color-${option.name}'),
                        option: option,
                        selected: widget.color == option.argb,
                        onTap: () => widget.onColorSelected(option.argb),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                _PaletteSwitchRow(
                  key: const ValueKey<String>('shape-toggle-dashed'),
                  label: uiText('Kesikli'),
                  value: widget.dashed,
                  onChanged: widget.onDashedChanged,
                ),
                _PaletteSwitchRow(
                  key: const ValueKey<String>('shape-toggle-fill'),
                  label: uiText('Dolgu'),
                  value: widget.fill,
                  onChanged: widget.onFillChanged,
                ),
                _PaletteSwitchRow(
                  key: const ValueKey<String>('shape-toggle-recognition'),
                  label: uiText('Şekil tanıma'),
                  value: widget.recognition,
                  onChanged: widget.onRecognitionChanged,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ShapeWidthChoice extends StatelessWidget {
  const _ShapeWidthChoice({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final InkWidthOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish
          ? 'Line width: ${option.name}'
          : 'Çizgi kalınlığı: ${option.name}'),
      child: Tooltip(
        message: (isEnglish
            ? 'Line width: ${option.name}'
            : 'Çizgi kalınlığı: ${option.name}'),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: SizedBox(
            height: 40,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? p.accentSoft : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? p.accent : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Container(
                  width: InkPalette.strokeSampleWidth,
                  height: option.width.clamp(2.0, 6.0),
                  decoration: BoxDecoration(
                    color: p.text,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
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

class _ShapeColorSwatch extends StatelessWidget {
  const _ShapeColorSwatch({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final InkColorOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish
          ? 'Shape color: ${option.name}'
          : 'Şekil rengi: ${option.name}'),
      child: Tooltip(
        message: (isEnglish
            ? 'Shape color: ${option.name}'
            : 'Şekil rengi: ${option.name}'),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Center(
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: option.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? p.accent : p.border,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: selected
                    ? AppIcon(AppIcons.check, size: 16, color: p.chromeText)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteSwitchRow extends StatelessWidget {
  const _PaletteSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      toggled: value,
      label: label,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: () => onChanged(!value),
          borderRadius: BorderRadius.circular(AppRadii.sm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.sm.copyWith(
                      color: p.text,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Transform.scale(
                  scale: 0.8,
                  child: Switch(
                    value: value,
                    onChanged: onChanged,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    thumbColor: WidgetStateProperty.resolveWith<Color?>((
                      Set<WidgetState> states,
                    ) {
                      return states.contains(WidgetState.selected)
                          ? p.onAccent
                          : p.bg;
                    }),
                    trackColor: WidgetStateProperty.resolveWith<Color?>((
                      Set<WidgetState> states,
                    ) {
                      return states.contains(WidgetState.selected)
                          ? p.accent
                          : p.surface;
                    }),
                    trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((
                      Set<WidgetState> states,
                    ) {
                      return states.contains(WidgetState.selected)
                          ? p.accent
                          : p.borderInput;
                    }),
                    overlayColor: WidgetStatePropertyAll<Color>(
                      p.accent.withValues(alpha: 0.12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
