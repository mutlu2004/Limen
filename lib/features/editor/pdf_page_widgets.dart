import 'package:x_notebook/core/ui_text.dart';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/pdf/pdf_models.dart';
import '../../data/database/app_database.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'pdf_page_loader.dart';
import '../../design_system/app_icons.dart';

/// S10/S12 PDF sayfa arka planı: sayfayı PDF motorundan rasterleştirip çizer.
///
/// Görsel yüklenene kadar nötr bir yer tutucu, yüklenemezse yeniden deneme
/// düğmesi gösterir.
class PdfPageBackground extends StatelessWidget {
  const PdfPageBackground({
    super.key,
    required this.mediaId,
    required this.pageIndex,
    required this.pageWidthPt,
    required this.loader,
    this.targetWidth = 1400,
  });

  final String mediaId;
  final int pageIndex;
  final double pageWidthPt;
  final PdfPageLoader loader;
  final int targetWidth;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      image: true,
      label: (isEnglish
          ? 'PDF page ${pageIndex + 1}'
          : 'PDF sayfası ${pageIndex + 1}'),
      child: ListenableBuilder(
        listenable: loader,
        builder: (BuildContext context, Widget? child) {
          final ui.Image? image = loader.imageFor(
            mediaId: mediaId,
            pageIndex: pageIndex,
            pageWidthPt: pageWidthPt,
            targetWidth: targetWidth,
          );
          if (image != null) {
            return RawImage(
              key: ValueKey<String>('pdf-page-image-$mediaId-$pageIndex'),
              image: image,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
            );
          }
          final bool failed = loader.isImageFailed(
            mediaId: mediaId,
            pageIndex: pageIndex,
            targetWidth: targetWidth,
          );
          return ColoredBox(
            color: p.surfaceRaised,
            child: Center(
              child: failed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AppIcon(
                          AppIcons.imageBroken,
                          color: p.textMuted,
                          size: AppSpacing.xl,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          uiText('PDF sayfası açılamadı'),
                          style: AppTypography.xs.copyWith(color: p.textMuted),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        AppButton(
                          key: ValueKey<String>(
                            'pdf-page-retry-$mediaId-$pageIndex',
                          ),
                          label: uiText('Yeniden dene'),
                          variant: AppButtonVariant.secondary,
                          size: AppButtonSize.sm,
                          onPressed: () => loader.retryImage(
                            mediaId: mediaId,
                            pageIndex: pageIndex,
                            targetWidth: targetWidth,
                          ),
                        ),
                      ],
                    )
                  : AppIcon(
                      AppIcons.pdf,
                      color: p.textMuted,
                      size: AppSpacing.xl,
                    ),
            ),
          );
        },
      ),
    );
  }
}

/// Sayfa üzerindeki PDF bağlantı alanları; yalnızca okuma/lasso modunda
/// etkinleştirilerek çizim jestlerini engellemez.
class PdfPageLinkOverlay extends StatelessWidget {
  const PdfPageLinkOverlay({
    super.key,
    required this.page,
    required this.pageWidth,
    required this.pageHeight,
    required this.loader,
    required this.onOpenLink,
  });

  final PageRow page;
  final double pageWidth;
  final double pageHeight;
  final PdfPageLoader loader;
  final ValueChanged<PdfLinkInfo> onOpenLink;

  @override
  Widget build(BuildContext context) {
    final String? mediaId = page.backgroundMediaId;
    final int? pageIndex = page.pdfPageIndex;
    if (page.backgroundKind != 'pdf' || mediaId == null || pageIndex == null) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: loader,
      builder: (BuildContext context, Widget? child) {
        final List<PdfLinkInfo> links =
            loader.linksFor(mediaId: mediaId, pageIndex: pageIndex) ??
            const <PdfLinkInfo>[];
        if (links.isEmpty) return const SizedBox.shrink();
        final AppPalette p = context.palette;
        final List<Widget> hits = <Widget>[];
        for (final PdfLinkInfo link in links) {
          for (final PdfLinkRect rect in link.rects) {
            final String label = link.url != null
                ? (isEnglish
                      ? 'Open link: ${link.url}'
                      : 'Bağlantıyı aç: ${link.url}')
                : uiText('PDF içi bağlantı');
            hits.add(
              Positioned(
                left: rect.left * pageWidth,
                top: rect.top * pageHeight,
                width: rect.width * pageWidth,
                height: rect.height * pageHeight,
                child: Semantics(
                  button: true,
                  label: label,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: ValueKey<String>(
                        'pdf-link-${mediaId}_${pageIndex}_${hits.length}',
                      ),
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      overlayColor: WidgetStatePropertyAll<Color>(
                        p.accent.withValues(alpha: 0.14),
                      ),
                      focusColor: p.focus.withValues(alpha: 0.22),
                      onTap: () => onOpenLink(link),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            );
          }
        }
        return Stack(children: hits);
      },
    );
  }
}
