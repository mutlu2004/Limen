import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../design_system/app_tokens.dart';
import '../../../design_system/icons/app_icons.dart';

/// Serbestçe taşınabilen kalem düğmesi.
///
/// Dokununca tekeri açar/kapatır; sürükleyince konumu kaydedilir.
class RadialWheelTrigger extends StatelessWidget {
  const RadialWheelTrigger({
    super.key,
    required this.icon,
    required this.inkColor,
    required this.open,
    required this.onTap,
    required this.onDrag,
    required this.onDrop,
  });

  /// Aktif aracın Kore ince ikonu.
  final AppIconId icon;

  /// Aktif aracın mürekkep rengi (küçük renk noktası).
  final int inkColor;
  final bool open;
  final VoidCallback onTap;
  final ValueChanged<Offset> onDrag;
  final VoidCallback onDrop;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String label = open
        ? uiText('Hızlı araç tekerini kapat')
        : uiText('Hızlı araç tekerini aç');
    return Tooltip(
      message: uiText('Kalemlerim • Sürükleyerek taşı'),
      child: Semantics(
        button: true,
        toggled: open,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onTap: onTap,
          onPanUpdate: (details) => onDrag(details.delta),
          onPanEnd: (_) => onDrop(),
          onPanCancel: onDrop,
          child: AnimatedContainer(
            duration: AppMotion.railSlot,
            curve: AppMotion.easeOutCubic,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.surfaceRaised,
              border: Border.all(
                color: p.accent.withValues(alpha: 0.72),
                width: open ? 1.4 : 1,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: p.scrim.withValues(
                    alpha: context.isDark ? 0.36 : 0.12,
                  ),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Positioned(
                  top: 2,
                  child: Icon(
                    Icons.drag_handle_rounded,
                    size: 14,
                    color: p.textMuted,
                  ),
                ),
                Center(
                  child: open
                      ? Icon(Icons.close_rounded, color: p.accent)
                      : AppIcon(icon, size: 23, color: p.text),
                ),
                Positioned(
                  right: 8.5,
                  bottom: 8.5,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(inkColor),
                      border: Border.all(color: p.surfaceRaised, width: 1.2),
                    ),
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
