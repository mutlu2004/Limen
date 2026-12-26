import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import 'editor_rail_common.dart';
import 'editor_state.dart';
import 'rail_panel_controls.dart';

/// Vurgulayıcı alt aracına ikinci tıklamada açılan panel: çizgi
/// stabilizasyonu (%0-100) ve "Düz bir çizgi çiz" anahtarı.
class HighlighterOptionsCard extends StatelessWidget {
  const HighlighterOptionsCard({
    super.key,
    required this.state,
    required this.width,
    required this.onStabilizationChanged,
    required this.onStraightLineChanged,
  });

  final EditorState state;
  final double width;
  final ValueChanged<double> onStabilizationChanged;
  final ValueChanged<bool> onStraightLineChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: uiText('Vurgulayıcı seçenekleri'),
      child: RailPanelSurface(
        key: const ValueKey<String>('highlighter-options-card'),
        width: width,
        padding: const EdgeInsets.fromLTRB(20, 16, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RailPanelTitle(uiText('Vurgulayıcı')),
            const SizedBox(height: 8),
            KeyedSubtree(
              key: const ValueKey<String>(
                'highlighter-line-stabilization-slider',
              ),
              child: RailPanelSliderRow(
                label: uiText('ÇİZGİ STABİLİZASYONU'),
                value: state.highlighterStabilization,
                sliderKey: const ValueKey<String>(
                  'highlighter-stabilization-slider',
                ),
                onChanged: onStabilizationChanged,
              ),
            ),
            const RailDivider(margin: 12),
            KeyedSubtree(
              key: const ValueKey<String>('highlighter-straight-row'),
              child: RailPanelToggleRow(
                label: uiText('Düz bir çizgi çiz'),
                rowKey: const ValueKey<String>('highlighter-straight-line-row'),
                switchKey: const ValueKey<String>(
                  'highlighter-straight-line-switch',
                ),
                value: state.highlighterStraightLine,
                onChanged: onStraightLineChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
