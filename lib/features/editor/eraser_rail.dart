import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';

import 'editor_rail_actions.dart';

import 'editor_state.dart';
import 'ink_palette.dart';
import 'pen_preview.dart';

class EraserQuickControls extends StatelessWidget {
  const EraserQuickControls({
    super.key,
    required this.state,
    required this.actions,
  });
  final EditorState state;
  final EditorRailActions actions;
  @override
  Widget build(BuildContext context) {
    const diameters = [22.0, 30.0, 38.0];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 0; i < InkPalette.eraserScales.length; i++)
          _EraserSizeButton(
            buttonKey: ValueKey<String>('rail-eraser-size-$i'),
            diameter: diameters[i],
            tooltip: (isEnglish
                ? 'Eraser size: ${InkPalette.eraserSizeNames[i]}'
                : 'Silgi boyutu: ${InkPalette.eraserSizeNames[i]}'),
            selected:
                (state.eraserScale - InkPalette.eraserScales[i]).abs() < 0.01,
            onTap: () =>
                actions.onEraserSizeSelected(InkPalette.eraserScales[i]),
          ),
      ],
    );
  }
}

class _EraserSizeButton extends StatelessWidget {
  const _EraserSizeButton({
    required this.buttonKey,
    required this.diameter,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final Key buttonKey;
  final double diameter;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color ring = selected
        ? p.accent
        : p.textMuted.withValues(alpha: 0.65);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Tooltip(
        message: tooltip,
        child: Semantics(
          button: true,
          selected: selected,
          label: tooltip,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: buttonKey,
              onTap: onTap,
              customBorder: const CircleBorder(),
              focusColor: p.focus.withValues(alpha: 0.2),
              child: SizedBox(
                width: 42,
                height: 42,
                child: Center(
                  child: EraserSizePreview(
                    diameter: diameter,
                    selected: selected,
                    ringColor: ring,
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
