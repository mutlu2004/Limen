import 'package:flutter/material.dart';

import '../../core/ink/pen_engine.dart';
import 'editor_state.dart';

/// Sağ çubukta hangi kartın açık olduğu.
enum RailCard { none, pen, pencil, highlighter, tape, eraser, shape }

/// Silgi kartının hangi bölümlerini göstereceği.
enum EraserPanelView { both, mode, advanced }

/// Sağ araç çubuğu ve kartlarının çağırdığı eylemler.
class EditorRailActions {
  const EditorRailActions({
    required this.onSelectTool,
    required this.onToolLongPress,
    required this.onToggleEraserIcon,
    required this.onEraserSizeSelected,
    required this.onRailColorSelected,
    required this.onRailWidthSelected,
    required this.onCustomColor,
    required this.onPenTypeChanged,
    required this.onPenWidthMmChanged,
    required this.onPressureChanged,
    required this.onStabilizationChanged,
    required this.onSharpnessChanged,
    required this.onDrawAndHoldChanged,
    required this.onPenPatternChanged,
    required this.onPenMovements,
    required this.onPencilDrawAndHoldChanged,
    required this.onHighlighterStabilizationChanged,
    required this.onHighlighterStraightLineChanged,
    required this.onTapeStraightChanged,
    required this.onClearTapes,
    required this.onEraserModeChanged,
    required this.onEraserFilterChanged,
    required this.onEraserAutoDeselectChanged,
    required this.onClearPage,
  });

  final ValueChanged<EditorTool> onSelectTool;
  final ValueChanged<EditorTool> onToolLongPress;

  /// Silgi modu ikonu; true = gelişmiş ayarlar ikonu.
  final ValueChanged<bool> onToggleEraserIcon;
  final ValueChanged<double> onEraserSizeSelected;
  final ValueChanged<int> onRailColorSelected;
  final ValueChanged<double> onRailWidthSelected;
  final void Function(BuildContext anchorContext) onCustomColor;
  final ValueChanged<PenType> onPenTypeChanged;
  final ValueChanged<double> onPenWidthMmChanged;
  final ValueChanged<double> onPressureChanged;
  final ValueChanged<double> onStabilizationChanged;
  final ValueChanged<double> onSharpnessChanged;
  final ValueChanged<bool> onDrawAndHoldChanged;
  final ValueChanged<String> onPenPatternChanged;
  final VoidCallback onPenMovements;
  final ValueChanged<bool> onPencilDrawAndHoldChanged;
  final ValueChanged<double> onHighlighterStabilizationChanged;
  final ValueChanged<bool> onHighlighterStraightLineChanged;
  final ValueChanged<bool> onTapeStraightChanged;
  final VoidCallback onClearTapes;
  final ValueChanged<EraserMode> onEraserModeChanged;
  final void Function(String tool, bool enabled) onEraserFilterChanged;
  final ValueChanged<bool> onEraserAutoDeselectChanged;
  final VoidCallback onClearPage;
}
