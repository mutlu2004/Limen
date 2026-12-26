import 'package:x_notebook/core/ui_text.dart';

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../design_system/app_tokens.dart';
import '../../../design_system/icons/app_icons.dart';
import '../../../design_system/app_icons.dart' as legacy;
import '../editor_controller.dart';
import '../editor_state.dart';
import 'radial_wheel_binding.dart';
import 'radial_wheel_button.dart';
import 'radial_wheel_geometry.dart';
import 'radial_wheel_glyphs.dart';
import 'radial_wheel_hub.dart';
import 'radial_wheel_models.dart';

/// Açık teker: yarı saydam disk, merkez uç önizlemesi ve altı yuvarlak düğme.
///
/// Kare alanın tamamı [Positioned] içinde ortalanmış disktir; disk dışındaki
/// köşeler hit-test'e girmez, böylece boş tuval dokunuşu arka plana geçer.
class RadialWheel extends StatelessWidget {
  const RadialWheel({
    super.key,
    required this.state,
    required this.controller,
    required this.animation,
    required this.activePanel,
    required this.onTogglePanel,
    required this.onDrag,
    required this.onDrop,
    required this.onPick,
    required this.presets,
    required this.onBackgroundTap,
    this.undoPulse,
  });

  final EditorState state;
  final EditorController controller;
  final Animation<double> animation;
  final RadialWheelPanel activePanel;
  final ValueChanged<RadialWheelPanel> onTogglePanel;
  final ValueChanged<Offset> onDrag;
  final VoidCallback onBackgroundTap, onDrop;
  final ValueChanged<QuickPenPreset> onPick;
  final List<QuickPenPreset> presets;

  /// Çimdikle geri alma sinyali; tekerdeki Geri Al ikonunu nabızlatır.
  final Listenable? undoPulse;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? _) {
        final double t = _unit(animation.value);
        // Teker merkezden dışa doğru hafif yaylanarak açılır/kapanır.
        final double spring = 0.86 + 0.14 * Curves.easeOutBack.transform(t);
        return Transform.scale(
          key: const ValueKey<String>('quick-wheel-spring'),
          scale: spring,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final Size size = constraints.biggest;
              final Offset c = Offset(size.width / 2, size.height / 2);
              final double radius =
                  size.shortestSide / 2 -
                  RadialWheelMetrics.buttonSize / 2 -
                  RadialWheelMetrics.wheelPadding;
              final AppPalette p = context.palette;
              final RadialWidthSpec widthSpec = radialWidthSpecFor(
                state,
                controller,
              );
              final int activeColor = radialActiveColor(state);
              return Semantics(
                container: true,
                label: uiText('Hızlı araç tekeri'),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned.fill(
                      child: ClipOval(
                        child: GestureDetector(
                          key: const ValueKey<String>('quick-wheel-surface'),
                          behavior: HitTestBehavior.opaque,
                          dragStartBehavior: DragStartBehavior.down,
                          onTap: onBackgroundTap,
                          onPanEnd: (_) => onDrop(),
                          onPanCancel: onDrop,
                          onPanUpdate: (DragUpdateDetails details) =>
                              onDrag(details.delta),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  Color.alphaBlend(
                                    p.accent.withValues(alpha: 0.12),
                                    p.surfaceRaised,
                                  ),
                                  p.surfaceRaised.withValues(alpha: 0.97),
                                ],
                              ),
                              border: Border.all(
                                color: p.accent.withValues(alpha: 0.48),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: c.dx - RadialWheelMetrics.hubSize / 2,
                      top: c.dy - RadialWheelMetrics.hubSize / 2,
                      width: RadialWheelMetrics.hubSize,
                      height: RadialWheelMetrics.hubSize,
                      child: Opacity(
                        opacity: Curves.easeOut.transform(_unit(t)),
                        child: Transform.scale(
                          scale:
                              0.78 +
                              0.22 * Curves.easeOutBack.transform(_unit(t)),
                          child: RadialWheelHub(
                            key: const ValueKey<String>('quick-wheel-hub'),
                            state: state,
                            size: RadialWheelMetrics.hubSize,
                            onTap: onBackgroundTap,
                            onDrop: onDrop,
                            onPanUpdate: (DragUpdateDetails details) =>
                                onDrag(details.delta),
                          ),
                        ),
                      ),
                    ),
                    if (radius >= 112)
                      for (int i = 0; i < 6; i++)
                        Positioned(
                          left: c.dx + (i % 3 - 1) * 38 - 18,
                          top:
                              c.dy +
                              (i < 3 ? -1 : 1) *
                                  (i % 3 == 1 ? radius - 18 : radius - 26) -
                              18,
                          width: 36,
                          height: 36,
                          child: Opacity(
                            opacity: t,
                            child: _favorite(context, i),
                          ),
                        ),
                    ..._slotButtons(
                      context,
                      c,
                      radius,
                      t,
                      widthSpec,
                      activeColor,
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _favorite(BuildContext context, int index) {
    final p = context.palette;
    final item = index < presets.length ? presets[index] : null;
    final color = item == null ? p.surface : Color(item.color);
    final selected =
        item != null &&
        state.tool == item.tool &&
        radialActiveColor(state) == item.color &&
        (item.tool == EditorTool.highlighter
            ? state.highlighterWidth == item.width
            : state.penWidth == item.width &&
                  (item.tool != EditorTool.pen ||
                      state.penType == item.penType));
    return Tooltip(
      message: item?.name ?? uiText('Favori ekle'),
      child: Material(
        color: color,
        shape: CircleBorder(
          side: BorderSide(
            color: selected ? p.accent : p.borderInput,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: InkWell(
          key: ValueKey('wheel-favorite-$index'),
          customBorder: const CircleBorder(),
          onTap: () => item == null
              ? onTogglePanel(RadialWheelPanel.presets)
              : onPick(item),
          child: Icon(
            item == null
                ? Icons.add_rounded
                : selected
                ? Icons.check_rounded
                : switch (item.tool) {
                    EditorTool.highlighter => Icons.border_color_rounded,
                    EditorTool.pencil => Icons.edit_outlined,
                    _ => switch (item.penType.name) {
                      'brush' => Icons.brush_rounded,
                      'fountain' => Icons.draw_rounded,
                      _ => Icons.edit_rounded,
                    },
                  },
            size: 18,
            color: item == null
                ? p.textMuted
                : color.computeLuminance() > .4
                ? Colors.black87
                : Colors.white,
          ),
        ),
      ),
    );
  }

  static double _unit(double value) => value < 0 ? 0 : (value > 1 ? 1 : value);

  List<Widget> _slotButtons(
    BuildContext context,
    Offset c,
    double radius,
    double t,
    RadialWidthSpec widthSpec,
    int activeColor,
  ) {
    final List<Widget> children = <Widget>[];
    for (final RadialWheelSlot slot in RadialWheelSlot.values) {
      final RadialSlotMotion motion = radialSlotMotion(t, slot.index);
      final double angle = radialSlotAngle(slot);
      final double distance = radius * motion.distance;
      final Offset pos =
          c + Offset(math.cos(angle) * distance, math.sin(angle) * distance);
      children.add(
        Positioned(
          left: pos.dx - RadialWheelMetrics.buttonSize / 2,
          top: pos.dy - RadialWheelMetrics.buttonSize / 2,
          width: RadialWheelMetrics.buttonSize,
          height: RadialWheelMetrics.buttonSize,
          child: IgnorePointer(
            ignoring: t < 0.45,
            child: Opacity(
              opacity: _unit(motion.opacity),
              child: Transform.scale(
                scale: motion.scale,
                child: _slotButton(context, slot, widthSpec, activeColor),
              ),
            ),
          ),
        ),
      );
    }
    return children;
  }

  Widget _slotButton(
    BuildContext context,
    RadialWheelSlot slot,
    RadialWidthSpec widthSpec,
    int activeColor,
  ) {
    final AppPalette p = context.palette;
    switch (slot) {
      case RadialWheelSlot.undo:
        return RadialWheelButton(
          key: const ValueKey<String>('quick-wheel-undo'),
          tooltip: uiText('Geri al'),
          appIcon: AppIconId.undo,
          enabled: state.canUndo,
          pulse: undoPulse,
          onTap: controller.undo,
        );
      case RadialWheelSlot.redo:
        return RadialWheelButton(
          key: const ValueKey<String>('quick-wheel-redo'),
          tooltip: uiText('İleri al'),
          appIcon: AppIconId.redo,
          enabled: state.canRedo,
          onTap: controller.redo,
        );
      case RadialWheelSlot.width:
        final bool selected = activePanel == RadialWheelPanel.width;
        return RadialWheelButton(
          key: const ValueKey<String>('quick-wheel-width'),
          tooltip: uiText('Hızlı kalınlık'),
          selected: selected,
          onTap: () => onTogglePanel(RadialWheelPanel.width),
          child: StrokeWidthGlyph(
            thickness: widthSpec.currentVisualWidth,
            color: selected ? p.accent : p.text,
          ),
        );
      case RadialWheelSlot.color:
        final bool selected = activePanel == RadialWheelPanel.color;
        return RadialWheelButton(
          key: const ValueKey<String>('quick-wheel-color'),
          tooltip: uiText('Hızlı renk'),
          selected: selected,
          onTap: () => onTogglePanel(RadialWheelPanel.color),
          child: ColorDotGlyph(
            argb: activeColor,
            ringColor: p.accent,
            borderColor: p.borderInput,
            selected: selected,
            size: 22,
          ),
        );
      case RadialWheelSlot.presets:
        final bool selected = activePanel == RadialWheelPanel.presets;
        return RadialWheelButton(
          key: const ValueKey<String>('quick-wheel-presets'),
          tooltip: uiText('Favori kalemler'),
          selected: selected,
          onTap: () => onTogglePanel(RadialWheelPanel.presets),
          child: Icon(
            selected ? legacy.AppIcons.starFilled : legacy.AppIcons.star,
            size: 21,
            color: selected ? p.accent : p.text,
          ),
        );
      case RadialWheelSlot.penEraser:
        final bool eraser = state.tool == EditorTool.eraser;
        return RadialWheelButton(
          key: const ValueKey<String>('quick-wheel-pen-eraser'),
          tooltip: eraser ? uiText('Kaleme geç') : uiText('Silgiye geç'),
          appIcon: eraser ? AppIconId.pen : AppIconId.eraser,
          selected: eraser,
          onTap: () =>
              controller.setTool(eraser ? EditorTool.pen : EditorTool.eraser),
        );
    }
  }
}
