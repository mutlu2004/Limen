import 'package:x_notebook/core/ui_text.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/pdf/pdf_models.dart';
import '../../data/database/app_database.dart';
import '../../design_system/app_tokens.dart';
import 'a4_scale.dart';
import 'editor_controller.dart';
import 'editor_providers.dart';
import 'editor_state.dart';
import 'ink_canvas.dart';
import 'media_image_loader.dart';
import 'pdf_page_loader.dart';
import 'pdf_page_widgets.dart';

/// S10 — Tek sayfa tuvali: döndürülmüş kâğıt/PDF arka planı, kayıtlı
/// nesneler, PDF bağlantıları ve aktif araç.
///
/// Her sayfanın kendi `EditorController`'ı vardır; palet/geri al yalnızca etkin
/// sayfanın denetleyicisine bağlanır. Kalem/fare ile sayfaya dokunmak o sayfayı
/// etkinleştirir; parmakla kaydırma üstteki kaydırma görünümünde kalır.
class EditorPageCanvas extends ConsumerWidget {
  const EditorPageCanvas({
    super.key,
    required this.page,
    required this.paperStyle,
    required this.paperColor,
    required this.lineColor,
    required this.pageWidth,
    required this.onSelectPage,
    required this.onOpenPdfLink,
    this.onCanvasInteraction,
    this.searchHighlightIds = const <String>{},
    this.transformMode = false,
  });

  final PageRow page;
  final String paperStyle;
  final Color paperColor;
  final Color lineColor;
  final double pageWidth;
  final ValueChanged<String> onSelectPage;
  final ValueChanged<PdfLinkInfo> onOpenPdfLink;

  /// Sayfaya yapılan her dokunuş/çizim başlangıcı (ör. cetvel bağlam çubuğunu
  /// otomatik gizlemek için).
  final VoidCallback? onCanvasInteraction;

  /// S13 sonuçtan sayfaya atlayınca vurgulanacak nesneler (yalnız eşleşen sayfada).
  final Set<String> searchHighlightIds;

  /// Parmakla basılı tutulan Kağıt/Zoom Modu açık mı? Açıkken kağıt katmanı
  /// çok hafif küçülür (0.985) ve çevresine yumuşak bir gölge alır.
  final bool transformMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final EditorArgs args = EditorArgs(pageId: page.id);
    final EditorState state = ref.watch(editorControllerProvider(args));
    final EditorController controller = ref.read(
      editorControllerProvider(args).notifier,
    );
    final MediaImageLoader imageLoader = ref.watch(mediaImageLoaderProvider);
    final PdfPageLoader pdfLoader = ref.watch(pdfPageLoaderProvider);
    final AppPalette p = context.palette;
    final bool odd = (page.rotation ~/ 90) % 2 == 1;
    final double displayHeight = odd
        ? pageWidth * page.width / page.height
        : pageWidth * page.height / page.width;
    final Size pageSize = Size(page.width, page.height);
    controller.setPageSize(pageSize);

    final String? pdfMediaId = page.backgroundMediaId;
    final int? pdfPageIndex = page.pdfPageIndex;
    final bool isPdfPage =
        page.backgroundKind == 'pdf' &&
        pdfMediaId != null &&
        pdfPageIndex != null;
    final bool linksEnabled =
        isPdfPage && (state.readOnly || state.tool == EditorTool.lasso);
    final List<BoxShadow> paperShadows = transformMode
        ? <BoxShadow>[
            BoxShadow(
              color: p.scrim.withValues(alpha: context.isDark ? 0.55 : 0.18),
              blurRadius: 36,
              spreadRadius: 2,
              offset: const Offset(0, 14),
            ),
            BoxShadow(
              color: p.scrim.withValues(alpha: context.isDark ? 0.30 : 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ]
        : context.cardShadow;

    return Semantics(
      container: true,
      label: uiText('Sayfa tuvali'),
      child: Listener(
        onPointerDown: (_) {
          onSelectPage(page.id);
          onCanvasInteraction?.call();
        },
        child: AnimatedScale(
          key: ValueKey<String>('page-paper-scale-${page.id}'),
          scale: transformMode && page.backgroundKind != 'pdf'
              ? kPaperTransformModeScale
              : 1.0,
          duration: AppMotion.paperMode,
          curve: AppMotion.easeOutCubic,
          child: AnimatedContainer(
            key: ValueKey<String>('page-canvas-${page.id}'),
            duration: AppMotion.paperMode,
            curve: AppMotion.easeOutCubic,
            width: pageWidth,
            height: displayHeight,
            decoration: BoxDecoration(
              color: isPdfPage ? p.surfaceRaised : paperColor,
              boxShadow: paperShadows,
            ),
            child: ClipRect(
              child: RotatedBox(
                quarterTurns: (page.rotation ~/ 90) % 4,
                child: ListenableBuilder(
                  listenable: imageLoader,
                  builder: (BuildContext context, Widget? child) {
                    imageLoader.ensureLoaded(
                      state.objects
                          .where((PageObjectRow o) => o.kind == 'image')
                          .map((PageObjectRow o) => o.mediaId),
                    );
                    return Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        InkCanvas(
                          key: const ValueKey<String>('ink-canvas'),
                          pageSize: pageSize,
                          paperStyle: paperStyle,
                          paperColor: paperColor,
                          lineColor: lineColor,
                          objects: state.objects,
                          state: state,
                          images: imageLoader.images,
                          eraserColor: p.danger,
                          selectionColor: p.accent,
                          laserColor: p.danger,
                          searchHighlightIds: searchHighlightIds,
                          searchHighlightColor: p.accent,
                          background: isPdfPage
                              ? PdfPageBackground(
                                  mediaId: pdfMediaId,
                                  pageIndex: pdfPageIndex,
                                  pageWidthPt: page.width,
                                  loader: pdfLoader,
                                  targetWidth: 1400,
                                )
                              : null,
                          onStrokeCompleted: (
                            Float32List ink,
                            String? parentId,
                          ) => controller.commitStroke(ink, parentId: parentId),
                          onEraseAlong: controller.eraseAlong,
                          onShapeCompleted: controller.commitShapeDraft,
                          onRecognizedShape: controller.commitRecognizedShape,
                          onLassoFreehand: controller.selectInFreehand,
                          onLassoRect: controller.selectInRect,
                          onQuickSelect: controller.selectAtPoint,
                          onLaserUsed: controller.completeTransientTool,
                          onPlaceText: controller.addTextBoxAt,
                          onPlaceSticky: controller.addStickyNoteAt,
                          onTextDraftChanged: controller.updateTextDraft,
                          onCommitTextEdit: controller.commitTextEdit,
                          onMoveSelection: controller.moveSelection,
                        ),
                        if (linksEnabled)
                          Positioned.fill(
                            child: PdfPageLinkOverlay(
                              page: page,
                              pageWidth: page.width,
                              pageHeight: page.height,
                              loader: pdfLoader,
                              onOpenLink: onOpenPdfLink,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
