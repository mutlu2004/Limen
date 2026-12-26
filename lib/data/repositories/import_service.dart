import 'package:x_notebook/core/ui_text.dart';

import 'dart:io';

import '../../core/pdf/pdfrx_pdf_engine.dart';

import 'package:drift/drift.dart';

import '../../core/ids/id_generator.dart';
import '../../core/pdf/pdf_engine.dart';
import '../../core/pdf/pdf_models.dart';
import '../../core/text/turkish.dart';
import '../database/app_database.dart';
import '../../core/media/image_pick_service.dart';
import '../models/library_models.dart';
import 'document_repository.dart';
import 'object_repository.dart';
import 'media_repository.dart';
import 'page_repository.dart';

/// Kullanıcıya gösterilebilir PDF içe aktarma hatası.
class PdfImportException implements Exception {
  const PdfImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// #6 `ImportService.importPdf` ve #7 `insertPagesFromFile`: PDF'i medya
/// deposuna alır, sayfaları (boyut/rotasyon korunarak) ve PDF metin katmanını
/// `page_search('pdf')` satırlarını tek transaction'da oluşturur.
class ImportService {
  ImportService(
    this._db, {
    required this.engine,
    required this.media,
    IdGenerator? ids,
    int Function()? clock,
    this.maxPages = 2000,
  }) : _ids = ids ?? UuidV7Generator(),
       _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final PdfEngine engine;
  final MediaRepository media;
  final IdGenerator _ids;
  final int Function() _clock;

  /// Çok büyük PDF'lerde kullanıcıyı uyarmak için üst sınır.
  final int maxPages;

  Future<DocumentRow> createImageNotebook(
    PickedImage image, {
    required bool camera,
    required String title,
    String? folderId,
  }) async {
    final source = camera ? 'camera' : 'gallery';
    final file = await media.importImage(
      bytes: image.bytes,
      source: source,
      fileName: image.name,
      mimeType: image.mimeType,
    );
    try {
      return await _db.transaction(() async {
        final doc = await DocumentRepository(_db, ids: _ids, clock: _clock)
            .createNotebook(
              CreateNotebookInput(
                folderId: folderId,
                title: title,
                templateId: 'bos',
                paperColor: 'white',
                orientation: (file.width ?? 0) > (file.height ?? 0)
                    ? 'landscape'
                    : 'portrait',
              ),
            );
        final page = (await PageRepository(_db).getPages(doc.id)).single;
        await ObjectRepository(
          _db,
          ids: _ids,
          clock: _clock,
        ).addFittedImage(page, file, source);
        return doc;
      });
    } catch (_) {
      await media.discardIfOrphan(file.id);
      rethrow;
    }
  }

  int _nowMs() => _clock();

  Future<PdfInspection> _analyze(Uint8List? bytes, String? path) async {
    if ((bytes == null) == (path == null)) {
      throw ArgumentError(uiText('Tek PDF kaynağı gerekli.'));
    }
    if (bytes?.isEmpty ?? (await File(path!).length() == 0)) {
      throw PdfImportException(uiText('Seçilen dosya boş görünüyor.'));
    }

    final PdfInspection inspection;
    try {
      final reader = engine;
      inspection = path != null && reader is PdfrxPdfEngine
          ? await reader.inspectFile(path, maxPages)
          : await reader.inspect(bytes ?? await File(path!).readAsBytes());
    } on PdfImportException {
      rethrow;
    } catch (_) {
      throw PdfImportException(
        uiText('PDF açılamadı. Dosya bozuk veya parola korumalı olabilir.'),
      );
    }
    if (inspection.pages.isEmpty) {
      throw PdfImportException(uiText('Bu PDF dosyasında sayfa bulunamadı.'));
    }
    if (inspection.pages.length > maxPages) {
      throw PdfImportException(
        '${(isEnglish ? 'This PDF is too large (${inspection.pages.length} pages). ' : 'Bu PDF çok büyük (${inspection.pages.length} sayfa). ')}'
        '${(isEnglish ? 'You can import up to $maxPages pages.' : 'En fazla $maxPages sayfa içe aktarılabilir.')}',
      );
    }
    for (final PdfPageSpec page in inspection.pages) {
      if (!page.width.isFinite ||
          !page.height.isFinite ||
          page.width <= 0 ||
          page.height <= 0) {
        throw PdfImportException(
          uiText('PDF sayfa boyutları okunamadı. Dosya bozuk olabilir.'),
        );
      }
    }
    return inspection;
  }

  Future<bool> _isFolderActive(String folderId) async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT 1 AS ok FROM v_active_folders WHERE id = ? LIMIT 1',
          variables: <Variable<Object>>[Variable<String>(folderId)],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.folders},
        )
        .get();
    return rows.isNotEmpty;
  }

  Future<AppSettingsRow?> _settings() {
    return (_db.select(
      _db.appSettings,
    )..where((AppSettings s) => s.id.equals(1))).getSingleOrNull();
  }

  Future<String> _uniqueTitle(String base) async {
    String candidate = base;
    int n = 2;
    while (true) {
      final String folded = foldTurkish(candidate);
      final DocumentRow? existing =
          await (_db.select(_db.documents)
                ..where(
                  (Documents d) =>
                      d.titleFolded.equals(folded) & d.deletedAt.isNull(),
                )
                ..limit(1))
              .getSingleOrNull();
      if (existing == null) return candidate;
      candidate = '$base $n';
      n++;
    }
  }

  String _titleFromFileName(String? fileName, String? explicitTitle) {
    final String requested = (explicitTitle ?? '').trim();
    if (requested.isNotEmpty) return requested;
    if (fileName != null) {
      String name = fileName.replaceAll('\\', '/');
      final int slash = name.lastIndexOf('/');
      if (slash >= 0) name = name.substring(slash + 1);
      if (name.toLowerCase().endsWith('.pdf')) {
        name = name.substring(0, name.length - 4);
      }
      name = name.trim();
      if (name.isNotEmpty) return name;
    }
    return uiText('İçe aktarılan PDF');
  }

  Future<void> _insertPdfSearch(
    String pageId,
    String documentId,
    String text,
  ) async {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _db.customStatement(
      "INSERT INTO page_search (page_id, document_id, source, content) "
      "VALUES (?, ?, 'pdf', ?)",
      <Object?>[pageId, documentId, trimmed],
    );
  }

  /// #6 — PDF dosyasından yeni bir `type='pdf'` belgesi oluşturur.
  ///
  /// Sayfa boyutu/rotasyonu PDF'ten gelir; metin katmanı aramaya eklenir.
  Future<DocumentRow> importPdf({
    Uint8List? bytes,
    String? path,
    String? fileName,
    String? folderId,
    String? title,
  }) async {
    final PdfInspection inspection = await _analyze(bytes, path);
    final PdfPageSpec first = inspection.pages.first;
    if (folderId != null && !await _isFolderActive(folderId)) {
      throw StateError(uiText('Hedef klasör bulunamadı.'));
    }
    final MediaFileRow mediaRow = await media.importPdf(
      bytes: bytes,
      path: path,
      fileName: fileName,
      width: first.width.round(),
      height: first.height.round(),
    );
    try {
      return await _db.transaction(() async {
        if (folderId != null && !await _isFolderActive(folderId)) {
          throw StateError(uiText('Hedef klasör bulunamadı.'));
        }
        final AppSettingsRow? settings = await _settings();
        final int now = _nowMs();
        final String uniqueTitle = await _uniqueTitle(
          _titleFromFileName(fileName, title),
        );
        final String documentId = _ids.next();
        final String templateId = settings?.defaultTemplateId ?? 'kareli';
        final String coverKey = settings?.defaultCoverKey ?? 'plain_brown';
        final String language = settings?.defaultLanguage ?? 'tr';
        final String orientation = first.width > first.height
            ? 'landscape'
            : 'portrait';

        await _db
            .into(_db.documents)
            .insert(
              DocumentsCompanion.insert(
                id: documentId,
                folderId: Value<String?>(folderId),
                type: 'pdf',
                title: uniqueTitle,
                titleFolded: foldTurkish(uniqueTitle),
                templateId: Value<String?>(templateId),
                coverKey: Value<String>(coverKey),
                paperColor: const Value<String>('white'),
                orientation: Value<String>(orientation),
                language: Value<String>(language),
                scrollDirection: const Value<String>('vertical'),
                sourceMediaId: Value<String?>(mediaRow.id),
                isFavorite: const Value<int>(0),
                lastOpenedAt: const Value<int?>(null),
                deletedAt: const Value<int?>(null),
                createdAt: Value<int>(now),
                updatedAt: Value<int>(now),
              ),
            );

        for (int i = 0; i < inspection.pages.length; i++) {
          final PdfPageSpec spec = inspection.pages[i];
          final String pageId = _ids.next();
          await _db
              .into(_db.pages)
              .insert(
                PagesCompanion.insert(
                  id: pageId,
                  documentId: documentId,
                  position: i,
                  backgroundKind: const Value<String>('pdf'),
                  templateId: const Value<String?>(null),
                  backgroundMediaId: Value<String?>(mediaRow.id),
                  pdfPageIndex: Value<int?>(spec.pageIndex),
                  width: spec.width,
                  height: spec.height,
                  rotation: const Value<int>(0),
                  isInfinite: const Value<int>(0),
                  isBookmarked: const Value<int>(0),
                  ocrState: const Value<String>('skipped'),
                  ocrUpdatedAt: const Value<int?>(null),
                  createdAt: Value<int>(now),
                  updatedAt: Value<int>(now),
                ),
              );
          await _insertPdfSearch(pageId, documentId, spec.text);
        }

        return await (_db.select(
          _db.documents,
        )..where((Documents d) => d.id.equals(documentId))).getSingle();
      });
    } catch (_) {
      await media.discardIfOrphan(mediaRow.id);
      rethrow;
    }
  }

  /// #7 — Var olan belgeye PDF sayfalarını `anchor` konumuna ekler.
  ///
  /// Yeni sayfalar PDF'in kendi boyutlarını/rotasyonunu korur; konumlar tek
  /// transaction'da yoğun olarak yeniden numaralanır.
  Future<List<PageRow>> insertPagesFromFile(
    String documentId, {
    PageAnchor anchor = PageAnchor.append,
    String? anchorPageId,
    Uint8List? bytes,
    String? path,
    String? fileName,
  }) async {
    final DocumentRow? document = await (_db.select(
      _db.documents,
    )..where((Documents d) => d.id.equals(documentId))).getSingleOrNull();
    if (document == null || document.deletedAt != null) {
      throw StateError(uiText('Belge bulunamadı.'));
    }
    final PdfInspection inspection = await _analyze(bytes, path);
    final PdfPageSpec first = inspection.pages.first;
    final MediaFileRow mediaRow = await media.importPdf(
      bytes: bytes,
      path: path,
      fileName: fileName,
      width: first.width.round(),
      height: first.height.round(),
    );
    try {
      return await _db.transaction(() async {
        final DocumentRow? live = await (_db.select(
          _db.documents,
        )..where((Documents d) => d.id.equals(documentId))).getSingleOrNull();
        if (live == null || live.deletedAt != null) {
          throw StateError(uiText('Belge bulunamadı.'));
        }
        final List<PageRow> ordered =
            await (_db.select(_db.pages)
                  ..where((Pages p) => p.documentId.equals(documentId))
                  ..orderBy(<OrderingTerm Function(Pages)>[
                    (Pages p) => OrderingTerm.asc(p.position),
                    (Pages p) => OrderingTerm.asc(p.createdAt),
                    (Pages p) => OrderingTerm.asc(p.id),
                  ]))
                .get();

        int insertIndex;
        if (anchor == PageAnchor.append || ordered.isEmpty) {
          insertIndex = ordered.length;
        } else {
          final int anchorIndex = anchorPageId == null
              ? -1
              : ordered.indexWhere((PageRow p) => p.id == anchorPageId);
          if (anchorIndex < 0) {
            throw StateError(uiText('Çapa sayfa bulunamadı.'));
          }
          insertIndex = anchor == PageAnchor.before
              ? anchorIndex
              : anchorIndex + 1;
        }

        final int now = _nowMs();
        final List<PageRow> created = <PageRow>[];
        for (int i = 0; i < inspection.pages.length; i++) {
          final PdfPageSpec spec = inspection.pages[i];
          final PageRow row = PageRow(
            id: _ids.next(),
            documentId: documentId,
            position: insertIndex + i,
            backgroundKind: 'pdf',
            templateId: null,
            backgroundMediaId: mediaRow.id,
            pdfPageIndex: spec.pageIndex,
            width: spec.width,
            height: spec.height,
            rotation: 0,
            isInfinite: 0,
            isBookmarked: 0,
            ocrState: 'skipped',
            ocrUpdatedAt: null,
            createdAt: now,
            updatedAt: now,
          );
          created.add(row);
          await _db
              .into(_db.pages)
              .insert(
                PagesCompanion.insert(
                  id: row.id,
                  documentId: row.documentId,
                  position: row.position,
                  backgroundKind: const Value<String>('pdf'),
                  templateId: const Value<String?>(null),
                  backgroundMediaId: Value<String?>(mediaRow.id),
                  pdfPageIndex: Value<int?>(spec.pageIndex),
                  width: row.width,
                  height: row.height,
                  rotation: const Value<int>(0),
                  isInfinite: const Value<int>(0),
                  isBookmarked: const Value<int>(0),
                  ocrState: const Value<String>('skipped'),
                  ocrUpdatedAt: const Value<int?>(null),
                  createdAt: Value<int>(now),
                  updatedAt: Value<int>(now),
                ),
              );
          await _insertPdfSearch(row.id, documentId, spec.text);
        }

        ordered.insertAll(insertIndex, created);
        for (int i = 0; i < ordered.length; i++) {
          if (ordered[i].position != i) {
            await (_db.update(_db.pages)
                  ..where((Pages p) => p.id.equals(ordered[i].id)))
                .write(PagesCompanion(position: Value<int>(i)));
          }
        }
        await (_db.update(_db.documents)
              ..where((Documents d) => d.id.equals(documentId)))
            .write(DocumentsCompanion(updatedAt: Value<int>(now)));

        return created;
      });
    } catch (_) {
      await media.discardIfOrphan(mediaRow.id);
      rethrow;
    }
  }
}
