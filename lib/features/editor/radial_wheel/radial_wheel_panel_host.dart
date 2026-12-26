import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/widgets/app_feedback.dart';
import '../color_picker_popover.dart';
import '../editor_controller.dart';
import '../editor_state.dart';
import '../ink_palette.dart';
import 'radial_wheel_binding.dart';
import 'radial_wheel_geometry.dart';
import 'radial_wheel_models.dart';
import 'radial_wheel_panels.dart';
import 'radial_presets_panel.dart';

/// Açık tekerin aktif yardımcı panelini (kalınlık, renk, önayar) konumlandırır
/// ve panel eylemlerini aktif düzenleyici durumuna bağlar.
///
/// `panel == none` iken yer kaplamaz; böylece kapalı tekerde ek DOM üretmez.
class RadialWheelPanelHost extends ConsumerWidget {
  const RadialWheelPanelHost({
    super.key,
    required this.state,
    required this.controller,
    required this.panel,
    required this.canvas,
    required this.wheelCenter,
    required this.reduceMotion,
    required this.onClosePanel,
  });

  final EditorState state;
  final EditorController controller;
  final RadialWheelPanel panel;
  final Size canvas;
  final Offset wheelCenter;
  final bool reduceMotion;
  final VoidCallback onClosePanel;

  void _closeAfterApply() {
    onClosePanel();
  }

  void _applyWidth(int index) {
    final RadialWidthSpec spec = radialWidthSpecFor(state, controller);
    if (index < 0 || index >= spec.choices.length) return;
    spec.apply(spec.choices[index].value);
    _closeAfterApply();
  }

  void _applyColor(int argb) {
    applyRadialColor(controller, state.tool, argb);
    _closeAfterApply();
  }

  void _applyPreset(QuickPenPreset preset) {
    applyQuickPreset(controller, preset);
    _closeAfterApply();
  }

  Future<void> _openCustomColor(
    BuildContext context,
    BuildContext anchor,
  ) async {
    final EditorTool tool = state.tool;
    final int initial = radialActiveColor(state);
    await showColorPickerPopover(
      context,
      anchorContext: anchor,
      initialColor: initial,
      title: radialColorTitle(tool),
      onColorSelected: (int argb) {
        applyRadialColor(controller, tool, argb);
        onClosePanel();
      },
    );
  }

  Future<void> _savePreset(BuildContext context, WidgetRef ref) async {
    final bool saveable =
        state.tool == EditorTool.pen ||
        state.tool == EditorTool.pencil ||
        state.tool == EditorTool.highlighter;
    if (!saveable) {
      showAppSnack(
        context,
        uiText(
          'Yalnızca kalem, kurşun kalem ve vurgulayıcı önayar olarak kaydedilebilir.',
        ),
      );
      return;
    }
    final List<QuickPenPreset> presets = ref.read(quickPenPresetsProvider);
    if (presets.length >= kMaxQuickPenPresets) {
      showAppSnack(
        context,
        (isEnglish
            ? 'You can save up to $kMaxQuickPenPresets favorite pens.'
            : 'En fazla $kMaxQuickPenPresets favori kalem kaydedilebilir.'),
      );
      return;
    }
    final String base = switch (state.tool) {
      EditorTool.highlighter => uiText('Vurgulayıcı'),
      EditorTool.pencil => uiText('Kurşun kalem'),
      _ => state.penType.label,
    };
    String name = base;
    int suffix = 2;
    while (presets.any((QuickPenPreset item) => item.name == name)) {
      name = '$base ${suffix++}';
    }
    final QuickPenPreset preset = quickPresetFromState(
      state,
      id: 'favorite-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
    );
    await saveWheelPens(ref, <QuickPenPreset>[...presets, preset]);
    if (!context.mounted) return;
    showAppSnack(
      context,
      (isEnglish
          ? '$name saved to favorites.'
          : '$name favorilere kaydedildi.'),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (panel == RadialWheelPanel.none) return const SizedBox.shrink();
    final Size panelSize;
    final Widget child;
    switch (panel) {
      case RadialWheelPanel.width:
        final RadialWidthSpec spec = radialWidthSpecFor(state, controller);
        panelSize = radialWidthPanelSize(spec.choices.length);
        child = RadialWidthPanel(spec: spec, onSelected: _applyWidth);
      case RadialWheelPanel.color:
        final bool allowCustom = state.tool != EditorTool.sticky;
        final List<InkColorOption> options = radialQuickColorsFor(state.tool);
        panelSize = radialColorPanelSize(
          options.length + (allowCustom ? 1 : 0),
        );
        child = RadialColorPanel(
          options: options,
          activeColor: radialActiveColor(state),
          onSelected: _applyColor,
          onCustom: allowCustom
              ? (BuildContext anchor) => _openCustomColor(context, anchor)
              : null,
        );
      case RadialWheelPanel.presets:
        final List<QuickPenPreset> presets = ref.watch(quickPenPresetsProvider);
        panelSize = radialPresetsPanelSize(presets.length);
        child = RadialPresetsPanel(
          presets: presets,
          onApply: _applyPreset,
          onChange: (next) => saveWheelPens(ref, next),
          onSaveCurrent: () => _savePreset(context, ref),
        );
      case RadialWheelPanel.none:
        return const SizedBox.shrink();
    }
    final Rect rect = radialPanelRect(
      canvas: canvas,
      wheelCenter: wheelCenter,
      panelSize: panelSize,
    );
    return Positioned(
      left: rect.left,
      top: rect.top,
      child: TweenAnimationBuilder<double>(
        key: ValueKey<RadialWheelPanel>(panel),
        tween: Tween<double>(begin: 0, end: 1),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double value, Widget? panel) {
          final double v = value < 0 ? 0 : (value > 1 ? 1 : value);
          return Opacity(
            opacity: v,
            child: Transform.scale(
              scale: 0.94 + 0.06 * v,
              alignment: Alignment.center,
              child: panel,
            ),
          );
        },
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: (canvas.height - 16).clamp(1.0, double.infinity),
            maxWidth: (canvas.width - 16).clamp(1.0, double.infinity),
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }
}
