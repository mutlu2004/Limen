import 'package:x_notebook/core/ui_text.dart';

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../app/widgets/app_feedback.dart';
import '../../app/widgets/app_popover.dart';
import '../../core/pdf/pdf_export_mode.dart';
import '../../data/database/app_database.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../../design_system/app_icons.dart';

/// S14 / S02 kart menüsü hedefi: PDF paylaşımı veya cihaza kaydetme.
enum PdfExportIntent { share, save }

/// S14 — "Paylaş ve Dışa Aktar" popover'ı.
Future<void> showShareExportPopover(
  BuildContext context,
  WidgetRef ref, {
  required DocumentRow document,
  required BuildContext anchorContext,
}) async {
  PdfExportIntent? intent;
  await showAppPopover(
    context,
    anchorContext: anchorContext,
    width: 312,
    direction: AppPopoverDirection.belowAnchor,
    showArrow: true,
    builder: (BuildContext popContext, VoidCallback dismiss) {
      return AppPopoverSurface(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppMenuRow(
              key: const ValueKey<String>('share-export-share'),
              icon: AppIcons.share,
              label: uiText('Paylaş...'),
              subtitle: uiText('PDF dosyasını diğer uygulamalara gönder'),
              onTap: () {
                intent = PdfExportIntent.share;
                dismiss();
              },
            ),
            const AppMenuDivider(),
            AppMenuRow(
              key: const ValueKey<String>('share-export-save'),
              icon: AppIcons.pdf,
              label: uiText('PDF olarak dışa aktar'),
              subtitle: uiText('Düz veya vektör olarak cihaza kaydet'),
              onTap: () {
                intent = PdfExportIntent.save;
                dismiss();
              },
            ),
          ],
        ),
      );
    },
  );
  if (intent == null || !context.mounted) return;
  await showPdfExportDialog(context, ref, document: document, intent: intent!);
}

/// Biçim seçimli dışa aktarma modalı. Kaydetme tamamlanırsa `true` döner.
Future<void> showPdfExportDialog(
  BuildContext context,
  WidgetRef ref, {
  required DocumentRow document,
  required PdfExportIntent intent,
}) async {
  final bool? saved = await showAppModal<bool>(
    context,
    builder: (BuildContext modalContext) =>
        _PdfExportDialog(document: document, intent: intent),
  );
  if (saved == true && intent == PdfExportIntent.save && context.mounted) {
    showAppSnack(context, uiText('PDF cihaza kaydedildi.'));
  }
}

class _PdfExportDialog extends ConsumerStatefulWidget {
  const _PdfExportDialog({required this.document, required this.intent});

  final DocumentRow document;
  final PdfExportIntent intent;

  @override
  ConsumerState<_PdfExportDialog> createState() => _PdfExportDialogState();
}

class _PdfExportDialogState extends ConsumerState<_PdfExportDialog> {
  PdfExportMode _mode = PdfExportMode.flattened;
  bool _busy = false;
  String? _error;

  String get _modeDescription {
    switch (_mode) {
      case PdfExportMode.flattened:
        return uiText(
          'Sayfalar tek tek görüntüye çevrilir. PDF her uygulamada aynı görünür.',
        );
      case PdfExportMode.vector:
        return uiText(
          'El yazısı, şekiller ve metinler keskin kalır; notlar PDF içinde vektör olarak saklanır.',
        );
    }
  }

  Future<void> _run() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final File file = await ref
          .read(pdfExportProvider)
          .export(widget.document.id, _mode);
      if (!mounted) return;
      if (widget.intent == PdfExportIntent.share) {
        await ref
            .read(shareServiceProvider)
            .shareFile(path: file.path, text: '${widget.document.title} · PDF');
        if (!mounted) return;
        Navigator.of(context).pop(true);
        return;
      }
      final Uint8List bytes = file.readAsBytesSync();
      final Uri? target = await ref
          .read(exportServiceProvider)
          .saveToDevice(
            fileName: p.basename(file.path),
            bytes: bytes,
            mimeType: 'application/pdf',
          );
      if (!mounted) return;
      if (target == null) {
        // Kullanıcı sistem kaydetme penceresini iptal etti.
        setState(() => _busy = false);
        return;
      }
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final String message = error is StateError
          ? error.message
          : uiText('PDF oluşturulamadı. Tekrar dene.');
      setState(() {
        _busy = false;
        _error = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool sharing = widget.intent == PdfExportIntent.share;
    return AppModalSurface(
      key: const ValueKey<String>('pdf-export-dialog'),
      title: sharing
          ? uiText('PDF olarak paylaş')
          : uiText('PDF olarak dışa aktar'),
      subtitle: widget.document.title,
      maxWidth: 500,
      onClose: _busy ? null : () => Navigator.of(context).pop(false),
      actions: <Widget>[
        AppButton(
          key: const ValueKey<String>('pdf-export-cancel'),
          label: uiText('Vazgeç'),
          variant: AppButtonVariant.secondary,
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        ),
        AppButton(
          key: const ValueKey<String>('pdf-export-confirm'),
          label: sharing ? uiText('Paylaş') : uiText('Kaydet'),
          icon: sharing ? AppIcons.share : AppIcons.download,
          loading: _busy,
          onPressed: _busy ? null : _run,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            uiText('Biçim'),
            style: AppTypography.sm.copyWith(
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppSegmentedControl<PdfExportMode>(
            semanticLabel: uiText('PDF biçimi'),
            segments: <AppSegment<PdfExportMode>>[
              AppSegment<PdfExportMode>(
                value: PdfExportMode.flattened,
                label: uiText('Düz PDF'),
              ),
              AppSegment<PdfExportMode>(
                value: PdfExportMode.vector,
                label: uiText('Vektör PDF'),
              ),
            ],
            selected: _mode,
            onChanged: _busy
                ? (PdfExportMode mode) {}
                : (PdfExportMode mode) => setState(() => _mode = mode),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: p.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppIcon(
                  _mode == PdfExportMode.flattened
                      ? AppIcons.image
                      : AppIcons.scribble,
                  size: 20,
                  color: p.accent,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _modeDescription,
                    style: AppTypography.sm.copyWith(
                      fontWeight: FontWeight.w400,
                      color: p.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              liveRegion: true,
              child: Container(
                key: const ValueKey<String>('pdf-export-error'),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: p.dangerSoft,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppIcon(AppIcons.errorOutline, size: 18, color: p.danger),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        _error!,
                        style: AppTypography.sm.copyWith(
                          fontWeight: FontWeight.w400,
                          color: p.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
