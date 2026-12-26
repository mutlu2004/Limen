import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../../design_system/app_icons.dart';

/// S10 — Yakınlaştırma denetimleri: uzaklaştır, yüzde, yakınlaştır, sıfırla.
class ZoomControls extends StatelessWidget {
  const ZoomControls({
    super.key,
    required this.scale,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFit,
    required this.onReset,
  });

  final double scale;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onFit;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      container: true,
      label: uiText('Yakınlaştırma'),
      child: Container(
        key: const ValueKey<String>('zoom-controls'),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: p.border),
          boxShadow: context.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppIconButton(
              key: const ValueKey<String>('zoom-out'),
              icon: AppIcons.minus,
              tooltip: uiText('Uzaklaştır'),
              size: 40,
              onPressed: scale > 0.5 ? onZoomOut : null,
            ),
            Semantics(
              liveRegion: true,
              label: (isEnglish
                  ? 'Zoom: ${(scale * 100).round()}%'
                  : 'Yakınlaştırma: yüzde ${(scale * 100).round()}'),
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 44,
                  child: Text(
                    '%${(scale * 100).round()}',
                    key: const ValueKey<String>('zoom-percent'),
                    textAlign: TextAlign.center,
                    style: AppTypography.xs.copyWith(
                      color: p.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            AppIconButton(
              key: const ValueKey<String>('zoom-in'),
              icon: AppIcons.plus,
              tooltip: uiText('Yakınlaştır'),
              size: 40,
              onPressed: scale < 32 ? onZoomIn : null,
            ),
            AppIconButton(
              key: const ValueKey<String>('zoom-fit'),
              icon: AppIcons.fitScreen,
              tooltip: uiText('Sayfaya sığdır'),
              size: 40,
              onPressed: onFit,
            ),
            AppIconButton(
              key: const ValueKey<String>('zoom-reset'),
              icon: Icons.refresh,
              tooltip: uiText('Zoomu sıfırla'),
              size: 40,
              onPressed: onReset,
            ),
          ],
        ),
      ),
    );
  }
}
