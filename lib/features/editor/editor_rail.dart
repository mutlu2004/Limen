import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';

import 'editor_rail_actions.dart';

import 'editor_state.dart';
import 'eraser_panel_card.dart';
import 'eraser_rail.dart';
import 'highlighter_options_card.dart';
import 'pencil_options_card.dart';
import 'pen_options_card.dart';
import 'pen_rail.dart';

import 'tape_options_card.dart';

/// Long-press settings below the selected toolbar button.
class ToolOptionsPanel extends StatelessWidget {
  const ToolOptionsPanel({
    super.key,
    required this.state,
    required this.card,
    required this.eraserView,
    required this.cardWidth,
    required this.maxCardHeight,
    required this.actions,
    required this.onClose,
  });
  final EditorState state;
  final RailCard card;
  final EraserPanelView eraserView;
  final double cardWidth;
  final double maxCardHeight;
  final EditorRailActions actions;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    Widget? cardWidget;
    if (card == RailCard.pen) {
      cardWidget = PenOptionsCard(
        state: state,
        width: cardWidth,
        onPenTypeChanged: actions.onPenTypeChanged,
        onPenWidthMmChanged: actions.onPenWidthMmChanged,
        onPressureChanged: actions.onPressureChanged,
        onStabilizationChanged: actions.onStabilizationChanged,
        onSharpnessChanged: actions.onSharpnessChanged,
        onDrawAndHoldChanged: actions.onDrawAndHoldChanged,
        onPenPatternChanged: actions.onPenPatternChanged,
        onPenMovements: actions.onPenMovements,
      );
    } else if (card == RailCard.pencil) {
      cardWidget = PencilOptionsCard(
        state: state,
        width: cardWidth,
        onDrawAndHoldChanged: actions.onPencilDrawAndHoldChanged,
      );
    } else if (card == RailCard.highlighter) {
      cardWidget = HighlighterOptionsCard(
        state: state,
        width: cardWidth,
        onStabilizationChanged: actions.onHighlighterStabilizationChanged,
        onStraightLineChanged: actions.onHighlighterStraightLineChanged,
      );
    } else if (card == RailCard.tape) {
      cardWidget = TapeOptionsCard(
        state: state,
        width: cardWidth,
        onStraightChanged: actions.onTapeStraightChanged,
        onRemoveAllTapes: actions.onClearTapes,
      );
    } else if (card == RailCard.eraser) {
      cardWidget = EraserPanelCard(
        state: state,
        width: cardWidth,
        view: eraserView,
        actions: actions,
      );
    }

    final p = context.palette;
    return Material(
      color: p.surfaceRaised,
      elevation: 8,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: cardWidth,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxCardHeight),
          child: SingleChildScrollView(
            primary: false,
            key: ValueKey(card),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: card == RailCard.eraser
                            ? EraserQuickControls(
                                state: state,
                                actions: actions,
                              )
                            : PenQuickControls(state: state, actions: actions),
                      ),
                    ),
                    IconButton(
                      onPressed: onClose,
                      tooltip: uiText('Ayarları kapat'),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                ?cardWidget,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
