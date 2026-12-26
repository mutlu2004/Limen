import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_icons.dart';
import '../../design_system/app_tokens.dart';

/// Tuvalin üst-ortasındaki durum rozetinin yanında duran tek dokunuşluk
/// "1:1 A4" gerçek boyut kilidi butonu.
class A4ActualSizeButton extends StatelessWidget {
  const A4ActualSizeButton({
    super.key,
    required this.onPressed,
    this.active = false,
  });

  final VoidCallback? onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool enabled = onPressed != null;
    final Color fg = !enabled
        ? p.textMuted.withValues(alpha: 0.5)
        : (active ? p.onAccent : p.accent);
    return Semantics(
      button: true,
      enabled: enabled,
      label: uiText('1:1 A4 gerçek boyut'),
      child: Tooltip(
        message: uiText('1:1 A4 gerçek boyut (sayfa genişliği 210 mm)'),
        child: Material(
          color: active ? p.accent : p.surfaceRaised,
          shape: StadiumBorder(
            side: BorderSide(color: enabled ? p.accent : p.border),
          ),
          clipBehavior: Clip.antiAlias,
          elevation: 0,
          shadowColor: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            focusColor: p.focus.withValues(alpha: 0.18),
            hoverColor: p.accent.withValues(alpha: 0.10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(AppIcons.crop, size: 15, color: fg),
                  const SizedBox(width: 5),
                  Text(
                    '1:1 A4',
                    style: AppTypography.xs.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
