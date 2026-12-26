import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';

import 'editor_rail_actions.dart';

import 'editor_state.dart';
import 'ink_palette.dart';
import 'pen_preview.dart';
import 'pen_rail_controls.dart';

/// Compact quick controls shared by the tool popovers.
class PenQuickControls extends StatelessWidget {
  const PenQuickControls({
    super.key,
    required this.state,
    required this.actions,
  });
  final EditorState state;
  final EditorRailActions actions;
  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final EditorTool tool = state.tool;
    final bool highlighter = tool == EditorTool.highlighter;
    final bool tape = tool == EditorTool.tape;
    final bool shape = tool == EditorTool.shape;
    final List<InkColorOption> quickColors = highlighter
        ? InkPalette.highlighterQuickColors
        : (tape ? InkPalette.tapeQuickColors : InkPalette.penQuickColors);
    final List<InkWidthOption> widths = highlighter
        ? InkPalette.highlighterWidths
        : (tape ? InkPalette.tapeWidths : InkPalette.widths);
    final int activeColor = highlighter
        ? state.highlighterColor
        : (tape
              ? state.tapeColor
              : (shape ? state.shapeColor : state.penColor));
    final double activeWidth = highlighter
        ? state.highlighterWidth
        : (tape
              ? state.tapeWidth
              : (shape ? state.shapeWidth : state.penWidth));
    final String colorPrefix = highlighter
        ? uiText('Fosforlu rengi')
        : (tape ? uiText('Bant rengi') : uiText('Renk'));

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (int i = 0; i < widths.length; i++)
          PenRailAnimatedSlot(
            key: ValueKey<String>('rail-width-$i'),
            slotKey: ValueKey<String>('rail-width-switcher-$i'),
            childKey: ValueKey<String>(
              'rail-width-$i-${tool.name}-${widths[i].width}-'
              '${(activeWidth - widths[i].width).abs() < 0.01}',
            ),
            child: PenRailWidthButton(
              option: widths[i],
              sampleHeight: 2.0 * (i + 1),
              selected: (activeWidth - widths[i].width).abs() < 0.01,
              onTap: () => actions.onRailWidthSelected(widths[i].width),
            ),
          ),
        const SizedBox(width: 10),
        for (int i = 0; i < quickColors.length; i++)
          PenRailAnimatedSlot(
            key: ValueKey<String>('rail-quick-color-$i'),
            slotKey: ValueKey<String>('rail-quick-color-switcher-$i'),
            childKey: ValueKey<String>(
              'rail-quick-color-$i-${tool.name}-${quickColors[i].argb}-'
              '${activeColor == quickColors[i].argb}',
            ),
            child: PenRailColorButton(
              option: quickColors[i],
              selected: activeColor == quickColors[i].argb,
              tooltip: '$colorPrefix: ${quickColors[i].name}',
              onTap: () => actions.onRailColorSelected(quickColors[i].argb),
            ),
          ),
        Builder(
          builder: (BuildContext anchorContext) {
            return Tooltip(
              message: uiText('Özel renk seç'),
              child: Semantics(
                button: true,
                label: uiText('Özel renk seç'),
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: const ValueKey<String>('rail-custom-color'),
                    onTap: () => actions.onCustomColor(anchorContext),
                    customBorder: const CircleBorder(),
                    focusColor: p.focus.withValues(alpha: 0.2),
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: Center(
                        child: DashedAddCircle(color: p.text, size: 24),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
