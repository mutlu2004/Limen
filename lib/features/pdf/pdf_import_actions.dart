import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/open_document.dart';
import '../../app/providers.dart';
import '../../app/widgets/app_feedback.dart';
import '../../core/pdf/pdf_pick_service.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/import_service.dart';
import '../../data/repositories/page_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';

Future<PickedPdf?> _pickPdf(BuildContext context, WidgetRef ref) async {
  try {
    return await ref.read(pdfPickServiceProvider).pickPdf();
  } catch (_) {
    if (context.mounted) {
      showAppSnack(
        context,
        uiText('Dosya seçici açılamadı. Tekrar dene.'),
        error: true,
      );
    }
    return null;
  }
}

Future<T> _withImportProgress<T>(
  BuildContext context,
  Future<T> Function() action,
) async {
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  bool closed = false;
  void close() {
    if (!closed && navigator.mounted) {
      closed = true;
      navigator.pop();
    }
  }

  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: context.palette.scrim.withValues(alpha: 0.42),
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AppModalSurface(
              key: const ValueKey<String>('pdf-import-progress'),
              title: uiText('PDF hazırlanıyor'),
              child: Row(
                children: <Widget>[
                  const SizedBox(
                    width: AppSpacing.xl,
                    height: AppSpacing.xl,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      uiText(
                        'Dosya okunuyor ve sayfalar hazırlanıyor. Bu işlem biraz sürebilir.',
                      ),
                      style: AppTypography.sm.copyWith(
                        fontWeight: FontWeight.w400,
                        color: dialogContext.palette.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  try {
    return await action();
  } finally {
    close();
  }
}

String _importErrorMessage(Object error) {
  if (error is PdfImportException) return error.message;
  if (error is StateError) return error.message;
  return uiText('PDF içe aktarılamadı. Tekrar dene.');
}

/// S07 "İçe aktar" / S09: PDF seçer, yeni bir PDF belgesi oluşturur ve açar.
Future<DocumentRow?> importPdfIntoLibrary(
  BuildContext context,
  WidgetRef ref, {
  String? folderId,
}) async {
  final PickedPdf? picked = await _pickPdf(context, ref);
  if (picked == null || !context.mounted) return null;
  try {
    final DocumentRow document = await _withImportProgress<DocumentRow>(
      context,
      () => ref
          .read(importServiceProvider)
          .importPdf(
            bytes: picked.bytes,
            path: picked.path,
            fileName: picked.name,
            folderId: folderId,
          ),
    );
    if (!context.mounted) return document;
    await openDocumentInEditor(context, ref, document.id);
    return document;
  } catch (error) {
    if (context.mounted) {
      showAppSnack(context, _importErrorMessage(error), error: true);
    }
    return null;
  }
}

/// S23 "İçe aktar": seçilen PDF'in sayfalarını açık belgeye ekler.
Future<List<PageRow>?> insertPdfPagesIntoDocument(
  BuildContext context,
  WidgetRef ref, {
  required String documentId,
  required PageAnchor anchor,
  String? anchorPageId,
}) async {
  final PickedPdf? picked = await _pickPdf(context, ref);
  if (picked == null || !context.mounted) return null;
  try {
    final List<PageRow> pages = await _withImportProgress<List<PageRow>>(
      context,
      () => ref
          .read(importServiceProvider)
          .insertPagesFromFile(
            documentId,
            anchor: anchor,
            anchorPageId: anchorPageId,
            bytes: picked.bytes,
            path: picked.path,
            fileName: picked.name,
          ),
    );
    return pages;
  } catch (error) {
    if (context.mounted) {
      showAppSnack(context, _importErrorMessage(error), error: true);
    }
    return null;
  }
}
