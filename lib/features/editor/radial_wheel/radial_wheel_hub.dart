import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../design_system/app_tokens.dart';
import '../editor_state.dart';
import 'radial_tip_preview.dart';

/// Tekerin merkez dairesi: aktif araç önizlemesi ve sürükleme tutamacı.
class RadialWheelHub extends StatelessWidget {
  const RadialWheelHub({
    super.key,
    required this.state,
    required this.size,
    required this.onTap,
    required this.onDrop,
    required this.onPanUpdate,
  });

  final EditorState state;
  final double size;
  final VoidCallback onTap, onDrop;
  final GestureDragUpdateCallback onPanUpdate;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Tooltip(
      message: uiText('Dokunarak kapat • Sürükleyerek taşı'),
      child: Semantics(
        container: true,
        label: uiText('Hızlı araç tekeri merkezi. Tutup sürükleyerek taşı.'),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTap: onTap,
          onPanEnd: (_) => onDrop(),
          onPanCancel: onDrop,
          onPanUpdate: onPanUpdate,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.surfaceRaised,
              border: Border.all(
                color: p.accent.withValues(alpha: 0.55),
                width: 1.6,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: p.scrim.withValues(
                    alpha: context.isDark ? 0.45 : 0.16,
                  ),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Center(child: RadialTipPreview(state: state)),
                Positioned(
                  bottom: 1,
                  child: Icon(
                    Icons.drag_handle_rounded,
                    size: 17,
                    color: p.textMuted,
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
