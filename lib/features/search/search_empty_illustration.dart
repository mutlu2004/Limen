import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/app_icons.dart';

/// S13 boş durum görseli: üst üste iki kâğıt ve büyüteç (kodla çizilir).
class SearchEmptyIllustration extends StatelessWidget {
  const SearchEmptyIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return ExcludeSemantics(
      child: SizedBox(
        width: AppLayout.editorSearchIllustrationWidth,
        height: AppLayout.editorSearchIllustrationHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Positioned(
              left: AppSpacing.md,
              top: AppSpacing.sm,
              child: Transform.rotate(
                angle: -0.08,
                child: _PaperSheet(
                  color: p.surface,
                  lineColor: p.border,
                  lineCount: 4,
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.xxl,
              top: AppSpacing.xs,
              child: Transform.rotate(
                angle: 0.06,
                child: _PaperSheet(
                  color: p.paper,
                  lineColor: p.paperLine,
                  lineCount: 5,
                  highlightSecondLine: true,
                ),
              ),
            ),
            Positioned(
              right: AppSpacing.xs,
              bottom: AppSpacing.xs,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.surfaceRaised, width: 3),
                  boxShadow: context.cardShadow,
                ),
                child: AppIcon(
                  AppIcons.search,
                  size: 30,
                  color: p.accent,
                ),
              ),
            ),
            Positioned(
              right: AppSpacing.xxs,
              bottom: AppSpacing.xs,
              child: Transform.rotate(
                angle: -0.65,
                child: Container(
                  width: AppSpacing.xxs,
                  height: AppSpacing.md,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaperSheet extends StatelessWidget {
  const _PaperSheet({
    required this.color,
    required this.lineColor,
    required this.lineCount,
    this.highlightSecondLine = false,
  });

  final Color color;
  final Color lineColor;
  final int lineCount;
  final bool highlightSecondLine;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      width: 96,
      height: 112,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: p.border),
        boxShadow: context.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (int i = 0; i < lineCount; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Container(
                width: i.isEven ? 64 : 48,
                height: AppSpacing.xxs,
                decoration: BoxDecoration(
                  color: highlightSecondLine && i == 1
                      ? p.accent.withValues(alpha: 0.55)
                      : lineColor,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
