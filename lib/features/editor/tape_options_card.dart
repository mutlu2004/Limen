import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import 'editor_rail_common.dart';
import 'editor_state.dart';
import 'ink_palette.dart';
import 'rail_panel_controls.dart';
import 'tool_preview_painters.dart';

/// Bant alt aracına ikinci tıklamada açılan panel: şerit önizlemesi,
/// "Düz bant" anahtarı ve "Hepsini sayfadan kaldır" düğmesi.
class TapeOptionsCard extends StatelessWidget {
  const TapeOptionsCard({
    super.key,
    required this.state,
    required this.width,
    required this.onStraightChanged,
    required this.onRemoveAllTapes,
  });

  final EditorState state;
  final double width;
  final ValueChanged<bool> onStraightChanged;
  final VoidCallback onRemoveAllTapes;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      container: true,
      label: uiText('Bant seçenekleri'),
      child: RailPanelSurface(
        key: const ValueKey<String>('tape-options-card'),
        width: width,
        padding: const EdgeInsets.fromLTRB(20, 16, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RailPanelTitle(uiText('Bant')),
            const SizedBox(height: 6),
            KeyedSubtree(
              key: const ValueKey<String>('tape-preview'),
              child: SizedBox(
                height: 92,
                child: CustomPaint(
                  key: const ValueKey<String>('tape-preview-curve'),
                  painter: TapePreviewPainterDelegate(
                    color: Color(state.tapeColor),
                    width: state.tapeWidth,
                    opacity: InkPalette.tapeOpacity,
                    straight: state.tapeStraight,
                  ),
                ),
              ),
            ),
            const RailDivider(margin: 12),
            PanelCaption(uiText('AYARLAR'), letterSpacing: 1.1),
            const SizedBox(height: 2),
            KeyedSubtree(
              key: const ValueKey<String>('tape-straight-line-row'),
              child: RailPanelToggleRow(
                label: uiText('Düz bant'),
                rowKey: const ValueKey<String>('tape-straight-row'),
                switchKey: const ValueKey<String>('tape-straight-switch'),
                value: state.tapeStraight,
                onChanged: onStraightChanged,
              ),
            ),
            const RailDivider(margin: 10),
            KeyedSubtree(
              key: const ValueKey<String>('tape-remove-all-button'),
              child: RailPanelActionButton(
                key: const ValueKey<String>('tape-clear-button'),
                label: uiText('Hepsini sayfadan kaldır'),
                danger: true,
                onTap: onRemoveAllTapes,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              uiText('Sayfadaki tüm bant şeritlerini kaldırır.'),
              style: AppTypography.xs.copyWith(color: p.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
