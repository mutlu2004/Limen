import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../data/models/editor_preferences.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'editor_state.dart';
import 'ink_palette.dart';
import '../../design_system/app_icons.dart';

/// S11 — Aktif araç paleti:
/// - kalem: renk, kalınlık, desen (düz/kesikli)
/// - fosforlu: renk, kalınlık
/// - silgi: Hassas / Standart / Tüm çizgi + mürekkep filtresi
/// - lazer: Nokta / Çizgi
class EditorPaletteBar extends StatelessWidget {
  const EditorPaletteBar({
    super.key,
    required this.state,
    required this.onPenColorChanged,
    required this.onPenWidthChanged,
    required this.onPenPatternChanged,
    required this.onHighlighterColorChanged,
    required this.onHighlighterWidthChanged,
    required this.onEraserModeChanged,
    required this.onEraserFilterChanged,
    required this.onLaserModeChanged,
  });

  final EditorState state;
  final ValueChanged<int> onPenColorChanged;
  final ValueChanged<double> onPenWidthChanged;
  final ValueChanged<String> onPenPatternChanged;
  final ValueChanged<int> onHighlighterColorChanged;
  final ValueChanged<double> onHighlighterWidthChanged;
  final ValueChanged<EraserMode> onEraserModeChanged;
  final void Function(String tool, bool enabled) onEraserFilterChanged;
  final ValueChanged<LaserMode> onLaserModeChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final ({String label, Widget content})? built = switch (state.tool) {
      EditorTool.pen => (
        label: uiText('Kalem paleti'),
        content: _penContent(p),
      ),
      EditorTool.highlighter => (
        label: uiText('Fosforlu paleti'),
        content: _highlighterContent(p),
      ),
      EditorTool.eraser => (
        label: uiText('Silgi paleti'),
        content: _eraserContent(p),
      ),
      EditorTool.laser => (
        label: uiText('Lazer paleti'),
        content: AppSegmentedControl<LaserMode>(
          semanticLabel: uiText('Lazer modu'),
          expanded: false,
          segments: <AppSegment<LaserMode>>[
            AppSegment<LaserMode>(
              value: LaserMode.dot,
              label: uiText('Nokta'),
              icon: AppIcons.record,
            ),
            AppSegment<LaserMode>(
              value: LaserMode.line,
              label: uiText('Çizgi'),
              icon: AppIcons.scribble,
            ),
          ],
          selected: state.laserMode,
          onChanged: onLaserModeChanged,
        ),
      ),
      _ => null,
    };
    if (built == null) return const SizedBox.shrink();

    return Semantics(
      container: true,
      label: built.label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: p.border),
          boxShadow: context.popShadow,
        ),
        child: built.content,
      ),
    );
  }

  Widget _penContent(AppPalette p) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xxs,
      runSpacing: AppSpacing.xxs,
      children: <Widget>[
        for (final InkColorOption option in InkPalette.colors)
          _ColorSwatch(
            option: option,
            selected: option.argb == state.penColor,
            onTap: () => onPenColorChanged(option.argb),
          ),
        _PaletteDivider(color: p.border),
        for (final InkWidthOption option in InkPalette.widths)
          _WidthChoice(
            option: option,
            selected: option.width == state.penWidth,
            onTap: () => onPenWidthChanged(option.width),
          ),
        _PaletteDivider(color: p.border),
        for (final InkPatternOption option in InkPalette.patterns)
          _PatternChoice(
            key: ValueKey<String>('pen-pattern-${option.key}'),
            option: option,
            selected: option.key == state.penPattern,
            onTap: () => onPenPatternChanged(option.key),
          ),
      ],
    );
  }

  Widget _highlighterContent(AppPalette p) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xxs,
      runSpacing: AppSpacing.xxs,
      children: <Widget>[
        for (final InkColorOption option in InkPalette.colors)
          _ColorSwatch(
            option: option,
            selected: option.argb == state.highlighterColor,
            onTap: () => onHighlighterColorChanged(option.argb),
            semanticPrefix: uiText('Fosforlu rengi'),
          ),
        _PaletteDivider(color: p.border),
        for (final InkWidthOption option in InkPalette.highlighterWidths)
          _WidthChoice(
            option: option,
            selected: option.width == state.highlighterWidth,
            maxSampleHeight: 12,
            onTap: () => onHighlighterWidthChanged(option.width),
          ),
      ],
    );
  }

  Widget _eraserContent(AppPalette p) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: <Widget>[
        AppSegmentedControl<EraserMode>(
          semanticLabel: uiText('Silgi modu'),
          expanded: false,
          segments: <AppSegment<EraserMode>>[
            AppSegment<EraserMode>(
              value: EraserMode.precision,
              label: uiText('Hassas'),
              icon: AppIcons.magicWand,
            ),
            AppSegment<EraserMode>(
              value: EraserMode.standard,
              label: uiText('Standart'),
              icon: AppIcons.eraser,
            ),
            AppSegment<EraserMode>(
              value: EraserMode.stroke,
              label: uiText('Tüm çizgi'),
              icon: AppIcons.scribble,
            ),
          ],
          selected: state.eraserMode,
          onChanged: onEraserModeChanged,
        ),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xxs,
          runSpacing: AppSpacing.xxs,
          children: <Widget>[
            for (final String key in kEraserFilterKeys)
              _FilterToggle(
                key: ValueKey<String>('eraser-filter-$key'),
                label: kEraserFilterLabels[key] ?? key,
                selected: state.eraserFilter.contains(key),
                onTap: () => onEraserFilterChanged(
                  key,
                  !state.eraserFilter.contains(key),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PaletteDivider extends StatelessWidget {
  const _PaletteDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      color: color,
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.option,
    required this.selected,
    required this.onTap,
    this.semanticPrefix = 'Renk',
  });

  final InkColorOption option;
  final bool selected;
  final VoidCallback onTap;
  final String semanticPrefix;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '${uiText(semanticPrefix)}: ${option.name}',
      child: Tooltip(
        message: '${uiText(semanticPrefix)}: ${option.name}',
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: SizedBox(
            width: AppLayout.touchTarget,
            height: AppLayout.touchTarget,
            child: Center(
              child: Container(
                width: InkPalette.swatchSize,
                height: InkPalette.swatchSize,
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

class _WidthChoice extends StatelessWidget {
  const _WidthChoice({
    required this.option,
    required this.selected,
    required this.onTap,
    this.maxSampleHeight = 7,
  });

  final InkWidthOption option;
  final bool selected;
  final VoidCallback onTap;
  final double maxSampleHeight;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish ? 'Width: ${option.name}' : 'Kalınlık: ${option.name}'),
      child: Tooltip(
        message: (isEnglish
            ? 'Width: ${option.name}'
            : 'Kalınlık: ${option.name}'),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: SizedBox(
            width: AppLayout.touchTarget,
            height: AppLayout.touchTarget,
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
                  height: option.width.clamp(2.0, maxSampleHeight),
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

class _PatternChoice extends StatelessWidget {
  const _PatternChoice({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final InkPatternOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool dashed = option.key == 'dashed';
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish ? '${option.label} line' : '${option.label} çizgi'),
      child: Tooltip(
        message: (isEnglish ? '${option.label} line' : '${option.label} çizgi'),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: selected ? p.accentSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: selected ? p.accent : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 26,
                  height: 12,
                  child: CustomPaint(
                    painter: _PatternSamplePainter(
                      dashed: dashed,
                      color: selected ? p.accent : p.text,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xxs),
                Text(
                  option.label,
                  style: AppTypography.xs.copyWith(
                    color: selected ? p.accent : p.text,
                    fontWeight: FontWeight.w600,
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

class _PatternSamplePainter extends CustomPainter {
  const _PatternSamplePainter({required this.dashed, required this.color});

  final bool dashed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final double y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    for (double x = 2; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + 4).clamp(0, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PatternSamplePainter oldDelegate) {
    return oldDelegate.dashed != dashed || oldDelegate.color != color;
  }
}

class _FilterToggle extends StatelessWidget {
  const _FilterToggle({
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
      toggled: selected,
      label: (isEnglish ? 'Eraser filter: $label' : 'Silgi filtresi: $label'),
      child: Material(
        color: selected ? p.accentSoft : p.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? p.accent : p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          focusColor: p.focus.withValues(alpha: 0.20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AppIcon(
                    selected ? AppIcons.check : AppIcons.minus,
                    size: 16,
                    color: selected ? p.accent : p.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Text(
                    label,
                    style: AppTypography.xs.copyWith(
                      color: selected ? p.accent : p.textMuted,
                      fontWeight: FontWeight.w600,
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
