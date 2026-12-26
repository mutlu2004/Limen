import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import 'editor_rail_common.dart';
import 'editor_state.dart';
import 'rail_panel_controls.dart';
import 'tool_preview_painters.dart';

/// Kurşun kalem alt aracına ikinci tıklamada açılan panel: üstte dokulu
/// çizgi önizlemesi, altta "Çiz ve tut" anahtarı.
class PencilOptionsCard extends StatelessWidget {
  const PencilOptionsCard({
    super.key,
    required this.state,
    required this.width,
    required this.onDrawAndHoldChanged,
  });

  final EditorState state;
  final double width;
  final ValueChanged<bool> onDrawAndHoldChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: uiText('Kurşun kalem seçenekleri'),
      child: RailPanelSurface(
        key: const ValueKey<String>('pencil-options-card'),
        width: width,
        padding: const EdgeInsets.fromLTRB(20, 16, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RailPanelTitle(uiText('Kurşun Kalem')),
            const SizedBox(height: 8),
            KeyedSubtree(
              key: const ValueKey<String>('pencil-preview'),
              child: InkPreviewSurface(
                ink: Color(state.penColor),
                child: CustomPaint(
                  key: const ValueKey<String>('pencil-preview-curve'),
                  painter: PencilPreviewPainter(
                    color: Color(state.penColor),
                    width: state.penWidth,
                    dashed: state.penPattern == 'dashed',
                  ),
                ),
              ),
            ),
            const RailDivider(margin: 12),
            PanelCaption(uiText('AYARLAR'), letterSpacing: 1.1),
            const SizedBox(height: 2),
            RailPanelToggleRow(
              label: uiText('Çiz ve tut'),
              rowKey: const ValueKey<String>('pencil-draw-hold-row'),
              switchKey: const ValueKey<String>('pencil-draw-hold-switch'),
              value: state.pencilDrawAndHold,
              onChanged: onDrawAndHoldChanged,
            ),
          ],
        ),
      ),
    );
  }
}
