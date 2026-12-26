import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';

/// Cetvelin siyah bağlam çubuğu: Açı ayarla / Konum ayarla / Gizle /
/// Seçenekler. Yalnız cetvele tek dokunulduğunda görünür.
class RulerContextBar extends StatelessWidget {
  const RulerContextBar({
    super.key,
    required this.foreground,
    required this.background,
    required this.onInteractionStart,
    required this.onRotate,
    required this.onMove,
    required this.onHide,
    required this.onOptions,
  });

  final Color foreground;
  final Color background;
  final VoidCallback onInteractionStart;
  final VoidCallback onRotate;
  final VoidCallback onMove;
  final VoidCallback onHide;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => onInteractionStart(),
      child: Container(
        key: const ValueKey<String>('ruler-context-bar'),
        height: AppLayout.editorRulerBarHeight,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          boxShadow: context.popShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _RulerAction(
              key: const ValueKey<String>('ruler-action-angle'),
              label: uiText('Açı ayarla'),
              foreground: foreground,
              onTap: onRotate,
            ),
            _RulerAction(
              key: const ValueKey<String>('ruler-action-move'),
              label: uiText('Konum ayarla'),
              foreground: foreground,
              onTap: onMove,
            ),
            _RulerAction(
              key: const ValueKey<String>('ruler-action-hide'),
              label: uiText('Gizle'),
              foreground: foreground,
              onTap: onHide,
            ),
            _RulerAction(
              key: const ValueKey<String>('ruler-action-options'),
              label: uiText('Seçenekler'),
              foreground: foreground,
              onTap: onOptions,
            ),
          ],
        ),
      ),
    );
  }
}

class _RulerAction extends StatelessWidget {
  const _RulerAction({
    super.key,
    required this.label,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppLayout.editorRulerBarHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Center(
              child: Text(
                label,
                style: AppTypography.sm.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
