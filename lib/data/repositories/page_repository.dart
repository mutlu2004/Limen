import 'package:x_notebook/core/ui_text.dart';
import 'package:drift/drift.dart';

import '../../core/ids/id_generator.dart';
import '../database/app_database.dart';
import '../models/page_geometry.dart';

/// Yeni sayfanın mevcut sayfaya göre ekleneceği konum (S23).
enum PageAnchor { before, after, append }

/// `page_search` satırının sayfa silme/geri alma için bellek kopyası.
class PageSearchEntry {
  const PageSearchEntry({required this.source, required this.content});

  final String source;
  final String content;
}

/// Silinen sayfanın geri alınabilmesi için tutulan anlık görüntü.
///
/// Sayfalar fiziksel olarak silinir; undo yalnızca bellekteki bu kopyayla
/// mümkündür (`EditHistory` benzeri, sayfa düzeyinde tek adım).
class PageSnapshot {
  const PageSnapshot({
    required this.page,
    required this.objects,
    required this.searchEntries,
  });

  final PageRow page;
  final List<PageObjectRow> objects;
  final List<PageSearchEntry> searchEntries;
}

/// Sayfa işlemleri (#23–#30): izle, ekle, taşı, çoğalt/kopyala, sil/temizle,
/// döndür, şablon değiştir, yer imi.
class PageRepository {
  PageRepository(this._db, {IdGenerator? ids, int Function()? clock})
    : _ids = ids ?? UuidV7Generator(),
      _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final IdGenerator _ids;
  final int Function() _clock;

  int _nowMs() => _clock();

  /// #23 — Sayfaları sıralı akış olarak izler.
  Stream<List<PageRow>> watchPages(String documentId) {
    return (_db.select(_db.pages)
          ..where((Pages p) => p.documentId.equals(documentId))
          ..orderBy(<OrderingTerm Function(Pages)>[
            (Pages p) => OrderingTerm.asc(p.position),
            (Pages p) => OrderingTerm.asc(p.createdAt),
            (Pages p) => OrderingTerm.asc(p.id),
          ]))
        .watch();
  }

  Future<PageRow?> getPage(String pageId) {
    return (_db.select(
      _db.pages,
    )..where((Pages p) => p.id.equals(pageId))).getSingleOrNull();
  }

  Future<List<PageRow>> getPages(String documentId) {
    return (_db.select(_db.pages)
          ..where((Pages p) => p.documentId.equals(documentId))
          ..orderBy(<OrderingTerm Function(Pages)>[
            (Pages p) => OrderingTerm.asc(p.position),
            (Pages p) => OrderingTerm.asc(p.createdAt),
            (Pages p) => OrderingTerm.asc(p.id),
          ]))
        .get();
  }

  Future<DocumentRow?> _getDocument(String documentId) {
    return (_db.select(
      _db.documents,
    )..where((Documents d) => d.id.equals(documentId))).getSingleOrNull();
  }

  Future<AppSettingsRow?> _getSettings() {
    return (_db.select(
      _db.appSettings,
    )..where((AppSettings s) => s.id.equals(1))).getSingleOrNull();
  }

  Future<bool> _templateExists(String templateId) async {
    final TemplateRow? row = await (_db.select(
      _db.templates,
    )..where((Templates t) => t.id.equals(templateId))).getSingleOrNull();
    return row != null;
  }

  Future<void> _touchDocument(String documentId, int now) async {
    await (_db.update(_db.documents)
          ..where((Documents d) => d.id.equals(documentId)))
        .write(DocumentsCompanion(updatedAt: Value<int>(now)));
  }

  Future<void> _renumberPages(List<PageRow> ordered) async {
    for (int i = 0; i < ordered.length; i++) {
      if (ordered[i].position != i) {
        await (_db.update(_db.pages)
              ..where((Pages p) => p.id.equals(ordered[i].id)))
            .write(PagesCompanion(position: Value<int>(i)));
      }
    }
  }

  Future<String> _resolveTemplateId({
    required DocumentRow document,
    required PageRow? anchorPage,
    required String? explicitTemplateId,
  }) async {
    if (explicitTemplateId != null) {
      if (!await _templateExists(explicitTemplateId)) {
        throw ArgumentError.value(
          explicitTemplateId,
          'templateId',
          uiText('Şablon bulunamadı.'),
        );
      }
      return explicitTemplateId;
    }
    if (anchorPage != null &&
        anchorPage.backgroundKind == 'template' &&
        anchorPage.templateId != null &&
        await _templateExists(anchorPage.templateId!)) {
      return anchorPage.templateId!;
    }
    final String? documentTemplate = document.templateId;
    if (documentTemplate != null && await _templateExists(documentTemplate)) {
      return documentTemplate;
    }
    final AppSettingsRow? settings = await _getSettings();
    final String? fallback = settings?.defaultTemplateId;
    if (fallback != null && await _templateExists(fallback)) return fallback;
    return 'kareli';
  }

  int _insertIndex({
    required List<PageRow> ordered,
    required PageAnchor anchor,
    required String? anchorPageId,
  }) {
    if (anchor == PageAnchor.append || ordered.isEmpty) return ordered.length;
    final int anchorIndex = ordered.indexWhere(
      (PageRow p) => p.id == anchorPageId,
    );
    if (anchorIndex < 0) {
      throw StateError(uiText('Çapa sayfa bulunamadı.'));
    }
    return anchor == PageAnchor.before ? anchorIndex : anchorIndex + 1;
  }

  /// #24 — Sayfayı önce/sonra/son olarak ekler; `position` yoğun numaralanır.
  ///
  /// Şablon seçilmediyse çapa sayfanın, sonra belgenin, sonra uygulama
  /// varsayılanının şablonunu devralır. Boyutlar çapa sayfadan (yoksa belge
  /// yönünden) alınır; yeni sayfa dönüşü 0'dır.
  Future<PageRow> insertPage(
    String documentId, {
    PageAnchor anchor = PageAnchor.append,
    String? anchorPageId,
    String? templateId,
    String backgroundKind = 'template',
    String? backgroundMediaId,
    int? pdfPageIndex,
  }) {
    return _db.transaction(() async {
      final DocumentRow? document = await _getDocument(documentId);
      if (document == null || document.deletedAt != null) {
        throw StateError(uiText('Belge bulunamadı.'));
      }
      const Set<String> kinds = <String>{'template', 'pdf', 'image', 'blank'};
      if (!kinds.contains(backgroundKind)) {
        throw ArgumentError.value(
          backgroundKind,
          'backgroundKind',
          uiText('Geçersiz arka plan türü.'),
        );
      }
      if (backgroundKind == 'pdf' &&
          (backgroundMediaId == null || pdfPageIndex == null)) {
        throw ArgumentError(
          uiText('PDF arka planı medya ve sayfa indeksi ister.'),
        );
      }
      if (backgroundKind == 'image' && backgroundMediaId == null) {
        throw ArgumentError(uiText('Resim arka planı medya ister.'));
      }

      final List<PageRow> ordered = await getPages(documentId);
      final int insertIndex = _insertIndex(
        ordered: ordered,
        anchor: anchor,
        anchorPageId: anchorPageId,
      );
      final PageRow? anchorPage = anchorPageId == null
          ? null
          : ordered.where((PageRow p) => p.id == anchorPageId).firstOrNull;

      String? resolvedTemplateId;
      if (backgroundKind == 'template') {
        resolvedTemplateId = await _resolveTemplateId(
          document: document,
          anchorPage: anchorPage,
          explicitTemplateId: templateId,
        );
      } else if (templateId != null) {
        // Şablon dışı arka planda template_id NULL kalır (şema kuralı).
        resolvedTemplateId = null;
      }

      final SizeDims dims;
      if (anchorPage != null) {
        dims = SizeDims(anchorPage.width, anchorPage.height);
      } else {
        final PageDimensions pageDims = pageDimensionsFor(document.orientation);
        dims = SizeDims(pageDims.width, pageDims.height);
      }
      final int now = _nowMs();
      final String pageId = _ids.next();
      final bool whiteboard =
          document.type == 'whiteboard' && backgroundKind == 'blank';
      final String ocrState =
          backgroundKind == 'template' || backgroundKind == 'blank'
          ? 'pending'
          : 'skipped';

      final PageRow newPage = PageRow(
        id: pageId,
        documentId: documentId,
        position: insertIndex,
        backgroundKind: backgroundKind,
        templateId: resolvedTemplateId,
        backgroundMediaId: backgroundKind == 'pdf' || backgroundKind == 'image'
            ? backgroundMediaId
            : null,
        pdfPageIndex: backgroundKind == 'pdf' ? pdfPageIndex : null,
        width: dims.width,
        height: dims.height,
        rotation: 0,
        isInfinite: whiteboard ? 1 : 0,
        isBookmarked: 0,
        ocrState: ocrState,
        ocrUpdatedAt: null,
        createdAt: now,
        updatedAt: now,
      );
      await _db
          .into(_db.pages)
          .insert(
            PagesCompanion.insert(
              id: newPage.id,
              documentId: newPage.documentId,
              position: newPage.position,
              backgroundKind: Value<String>(newPage.backgroundKind),
              templateId: Value<String?>(newPage.templateId),
              backgroundMediaId: Value<String?>(newPage.backgroundMediaId),
              pdfPageIndex: Value<int?>(newPage.pdfPageIndex),
              width: newPage.width,
              height: newPage.height,
              rotation: Value<int>(newPage.rotation),
              isInfinite: Value<int>(newPage.isInfinite),
              isBookmarked: Value<int>(newPage.isBookmarked),
              ocrState: Value<String>(newPage.ocrState),
              ocrUpdatedAt: const Value<int?>(null),
              createdAt: Value<int>(newPage.createdAt),
              updatedAt: Value<int>(newPage.updatedAt),
            ),
          );

      ordered.insert(insertIndex, newPage);
      await _renumberPages(ordered);
      await _touchDocument(documentId, now);
      return (await getPage(pageId))!;
    });
  }

  List<PageSearchEntry> _mapSearchRows(List<QueryRow> rows) {
    return rows
        .map(
          (QueryRow row) => PageSearchEntry(
            source: row.read<String>('source'),
            content: row.readNullable<String>('content') ?? '',
          ),
        )
        .toList(growable: false);
  }

  Future<List<PageSearchEntry>> _readSearchEntries(String pageId) async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT source, content FROM page_search WHERE page_id = ? ORDER BY source ASC',
          variables: <Variable<Object>>[Variable<String>(pageId)],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.pages},
        )
        .get();
    return _mapSearchRows(rows);
  }

  Future<void> _copySearchEntries({
    required String sourcePageId,
    required String targetPageId,
    required String targetDocumentId,
  }) async {
    final List<PageSearchEntry> entries = await _readSearchEntries(
      sourcePageId,
    );
    for (final PageSearchEntry entry in entries) {
      await _db.customStatement(
        'INSERT INTO page_search (page_id, document_id, source, content) VALUES (?, ?, ?, ?)',
        <Object?>[targetPageId, targetDocumentId, entry.source, entry.content],
      );
    }
  }

  Future<void> _writeSearchEntries(
    String pageId,
    String documentId,
    List<PageSearchEntry> entries,
  ) async {
    await _db.customStatement(
      'DELETE FROM page_search WHERE page_id = ?',
      <Object?>[pageId],
    );
    for (final PageSearchEntry entry in entries) {
      await _db.customStatement(
        'INSERT INTO page_search (page_id, document_id, source, content) VALUES (?, ?, ?, ?)',
        <Object?>[pageId, documentId, entry.source, entry.content],
      );
    }
  }

  Future<void> _insertObjectRows(List<PageObjectRow> rows) async {
    final Set<String> inserted = <String>{};
    List<PageObjectRow> pending = List<PageObjectRow>.of(rows);
    while (pending.isNotEmpty) {
      final List<PageObjectRow> next = <PageObjectRow>[];
      bool progressed = false;
      for (final PageObjectRow row in pending) {
        final String? parentId = row.parentId;
        if (parentId == null ||
            inserted.contains(parentId) ||
            !rows.any((PageObjectRow o) => o.id == parentId)) {
          await _db
              .into(_db.pageObjects)
              .insert(
                PageObjectsCompanion.insert(
                  id: row.id,
                  pageId: row.pageId,
                  parentId: Value<String?>(
                    parentId != null && inserted.contains(parentId)
                        ? parentId
                        : null,
                  ),
                  kind: row.kind,
                  zIndex: row.zIndex,
                  x: Value<double>(row.x),
                  y: Value<double>(row.y),
                  width: Value<double>(row.width),
                  height: Value<double>(row.height),
                  rotation: Value<double>(row.rotation),
                  mediaId: Value<String?>(row.mediaId),
                  ink: Value<Uint8List?>(row.ink),
                  props: Value<String>(row.props),
                  createdAt: Value<int>(row.createdAt),
                  updatedAt: Value<int>(row.updatedAt),
                ),
              );
          inserted.add(row.id);
          progressed = true;
        } else {
          next.add(row);
        }
      }
      if (!progressed) {
        // Bozuk ebeveyn zinciri: kalanları kök nesne olarak kurtar.
        for (final PageObjectRow row in next) {
          await _db
              .into(_db.pageObjects)
              .insert(
                PageObjectsCompanion.insert(
                  id: row.id,
                  pageId: row.pageId,
                  parentId: const Value<String?>(null),
                  kind: row.kind,
                  zIndex: row.zIndex,
                  x: Value<double>(row.x),
                  y: Value<double>(row.y),
                  width: Value<double>(row.width),
                  height: Value<double>(row.height),
                  rotation: Value<double>(row.rotation),
                  mediaId: Value<String?>(row.mediaId),
                  ink: Value<Uint8List?>(row.ink),
                  props: Value<String>(row.props),
                  createdAt: Value<int>(row.createdAt),
                  updatedAt: Value<int>(row.updatedAt),
                ),
              );
        }
        break;
      }
      pending = next;
    }
  }

  Future<void> _copyObjects({
    required String sourcePageId,
    required String targetPageId,
    required int now,
  }) async {
    final List<PageObjectRow> source =
        await (_db.select(_db.pageObjects)
              ..where((PageObjects o) => o.pageId.equals(sourcePageId))
              ..orderBy(<OrderingTerm Function(PageObjects)>[
                (PageObjects o) => OrderingTerm.asc(o.zIndex),
                (PageObjects o) => OrderingTerm.asc(o.createdAt),
                (PageObjects o) => OrderingTerm.asc(o.id),
              ]))
            .get();
    if (source.isEmpty) return;
    final Map<String, String> idMap = <String, String>{
      for (final PageObjectRow o in source) o.id: _ids.next(),
    };
    final List<PageObjectRow> copies = source
        .map(
          (PageObjectRow o) => PageObjectRow(
            id: idMap[o.id]!,
            pageId: targetPageId,
            parentId: o.parentId == null ? null : idMap[o.parentId],
            kind: o.kind,
            zIndex: o.zIndex,
            x: o.x,
            y: o.y,
            width: o.width,
            height: o.height,
            rotation: o.rotation,
            mediaId: o.mediaId,
            ink: o.ink,
            props: o.props,
            createdAt: now,
            updatedAt: now,
          ),
        )
        .toList(growable: false);
    await _insertObjectRows(copies);
  }

  /// #25 — Sayfayı hemen ardına kopyalar (nesneler + arama satırları).
  Future<PageRow> duplicatePage(String pageId) {
    return _db.transaction(() async {
      final PageRow? source = await getPage(pageId);
      if (source == null) throw StateError(uiText('Sayfa bulunamadı.'));
      final List<PageRow> ordered = await getPages(source.documentId);
      final int sourceIndex = ordered.indexWhere((PageRow p) => p.id == pageId);
      final int insertIndex = sourceIndex < 0
          ? ordered.length
          : sourceIndex + 1;
      final int now = _nowMs();
      final String newId = _ids.next();
      final PageRow copy = PageRow(
        id: newId,
        documentId: source.documentId,
        position: insertIndex,
        backgroundKind: source.backgroundKind,
        templateId: source.templateId,
        backgroundMediaId: source.backgroundMediaId,
        pdfPageIndex: source.pdfPageIndex,
        width: source.width,
        height: source.height,
        rotation: source.rotation,
        isInfinite: source.isInfinite,
        isBookmarked: 0,
        ocrState: source.ocrState,
        ocrUpdatedAt: source.ocrUpdatedAt,
        createdAt: now,
        updatedAt: now,
      );
      await _db
          .into(_db.pages)
          .insert(
            PagesCompanion.insert(
              id: copy.id,
              documentId: copy.documentId,
              position: copy.position,
              backgroundKind: Value<String>(copy.backgroundKind),
              templateId: Value<String?>(copy.templateId),
              backgroundMediaId: Value<String?>(copy.backgroundMediaId),
              pdfPageIndex: Value<int?>(copy.pdfPageIndex),
              width: copy.width,
              height: copy.height,
              rotation: Value<int>(copy.rotation),
              isInfinite: Value<int>(copy.isInfinite),
              isBookmarked: Value<int>(copy.isBookmarked),
              ocrState: Value<String>(copy.ocrState),
              ocrUpdatedAt: Value<int?>(copy.ocrUpdatedAt),
              createdAt: Value<int>(copy.createdAt),
              updatedAt: Value<int>(copy.updatedAt),
            ),
          );
      ordered.insert(insertIndex, copy);
      await _renumberPages(ordered);
      await _copyObjects(sourcePageId: pageId, targetPageId: newId, now: now);
      await _copySearchEntries(
        sourcePageId: pageId,
        targetPageId: newId,
        targetDocumentId: source.documentId,
      );
      await _touchDocument(source.documentId, now);
      return (await getPage(newId))!;
    });
  }

  /// #25 — Sayfayı başka bir belgeye (veya aynı belgeye) kopyalar.
  Future<PageRow> copyPage(
    String pageId,
    String targetDocumentId, {
    int? atIndex,
  }) {
    return _db.transaction(() async {
      final PageRow? source = await getPage(pageId);
      if (source == null) throw StateError(uiText('Sayfa bulunamadı.'));
      final DocumentRow? targetDoc = await _getDocument(targetDocumentId);
      if (targetDoc == null || targetDoc.deletedAt != null) {
        throw StateError(uiText('Hedef belge bulunamadı.'));
      }
      final List<PageRow> ordered = await getPages(targetDocumentId);
      final int insertIndex = (atIndex ?? ordered.length).clamp(
        0,
        ordered.length,
      );
      final int now = _nowMs();
      final String newId = _ids.next();
      final PageRow copy = PageRow(
        id: newId,
        documentId: targetDocumentId,
        position: insertIndex,
        backgroundKind: source.backgroundKind,
        templateId: source.templateId,
        backgroundMediaId: source.backgroundMediaId,
        pdfPageIndex: source.pdfPageIndex,
        width: source.width,
        height: source.height,
        rotation: source.rotation,
        isInfinite: source.isInfinite,
        isBookmarked: 0,
        ocrState: source.ocrState,
        ocrUpdatedAt: source.ocrUpdatedAt,
        createdAt: now,
        updatedAt: now,
      );
      await _db
          .into(_db.pages)
          .insert(
            PagesCompanion.insert(
              id: copy.id,
              documentId: copy.documentId,
              position: copy.position,
              backgroundKind: Value<String>(copy.backgroundKind),
              templateId: Value<String?>(copy.templateId),
              backgroundMediaId: Value<String?>(copy.backgroundMediaId),
              pdfPageIndex: Value<int?>(copy.pdfPageIndex),
              width: copy.width,
              height: copy.height,
              rotation: Value<int>(copy.rotation),
              isInfinite: Value<int>(copy.isInfinite),
              isBookmarked: Value<int>(copy.isBookmarked),
              ocrState: Value<String>(copy.ocrState),
              ocrUpdatedAt: Value<int?>(copy.ocrUpdatedAt),
              createdAt: Value<int>(copy.createdAt),
              updatedAt: Value<int>(copy.updatedAt),
            ),
          );
      ordered.insert(insertIndex, copy);
      await _renumberPages(ordered);
      await _copyObjects(sourcePageId: pageId, targetPageId: newId, now: now);
      await _copySearchEntries(
        sourcePageId: pageId,
        targetPageId: newId,
        targetDocumentId: targetDocumentId,
      );
      await _touchDocument(targetDocumentId, now);
      return (await getPage(newId))!;
    });
  }

  /// #26 — Sayfayı belge içinde yeni indekse taşır; sıra yoğun numaralanır.
  Future<void> movePage(String documentId, String pageId, int newIndex) {
    return _db.transaction(() async {
      final List<PageRow> ordered = await getPages(documentId);
      final int from = ordered.indexWhere((PageRow p) => p.id == pageId);
      if (from < 0) throw StateError(uiText('Sayfa bulunamadı.'));
      final int to = newIndex.clamp(0, ordered.length - 1);
      if (from == to) return;
      final PageRow moved = ordered.removeAt(from);
      ordered.insert(to, moved);
      await _renumberPages(ordered);
      await _touchDocument(documentId, _nowMs());
    });
  }

  Future<PageSnapshot> _snapshotPage(PageRow page) async {
    final List<PageObjectRow> objects =
        await (_db.select(_db.pageObjects)
              ..where((PageObjects o) => o.pageId.equals(page.id))
              ..orderBy(<OrderingTerm Function(PageObjects)>[
                (PageObjects o) => OrderingTerm.asc(o.zIndex),
                (PageObjects o) => OrderingTerm.asc(o.createdAt),
                (PageObjects o) => OrderingTerm.asc(o.id),
              ]))
            .get();
    final List<PageSearchEntry> search = await _readSearchEntries(page.id);
    return PageSnapshot(
      page: page,
      objects: List<PageObjectRow>.unmodifiable(objects),
      searchEntries: List<PageSearchEntry>.unmodifiable(search),
    );
  }

  Future<PageSnapshot> _deletePageInternal(PageRow page) async {
    final int now = _nowMs();
    final PageSnapshot snapshot = await _snapshotPage(page);
    final List<PageRow> ordered = await getPages(page.documentId);
    final int index = ordered.indexWhere((PageRow p) => p.id == page.id);
    final OpenTabRow? tab =
        await (_db.select(_db.openTabs)
              ..where((OpenTabs t) => t.documentId.equals(page.documentId)))
            .getSingleOrNull();
    final bool tabHadPage = tab?.pageId == page.id;
    final bool settingsHadPage = await () async {
      final AppSettingsRow? settings = await _getSettings();
      return settings?.lastOpenedPageId == page.id;
    }();

    await (_db.delete(
      _db.pages,
    )..where((Pages p) => p.id.equals(page.id))).go();
    final List<PageRow> remaining = ordered
        .where((PageRow p) => p.id != page.id)
        .toList(growable: false);
    await _renumberPages(remaining);

    if (remaining.isEmpty) {
      if (tabHadPage) {
        await (_db.update(_db.openTabs)
              ..where((OpenTabs t) => t.documentId.equals(page.documentId)))
            .write(const OpenTabsCompanion(pageId: Value<String?>(null)));
      }
    } else {
      final int neighborIndex = index.clamp(0, remaining.length - 1);
      final String neighborId = remaining[neighborIndex].id;
      if (tabHadPage) {
        await (_db.update(_db.openTabs)
              ..where((OpenTabs t) => t.documentId.equals(page.documentId)))
            .write(OpenTabsCompanion(pageId: Value<String?>(neighborId)));
      }
      if (settingsHadPage) {
        await (_db.update(
          _db.appSettings,
        )..where((AppSettings s) => s.id.equals(1))).write(
          AppSettingsCompanion(lastOpenedPageId: Value<String?>(neighborId)),
        );
      }
    }
    await _touchDocument(page.documentId, now);
    return snapshot;
  }

  /// #27 — Sayfayı fiziksel olarak siler (nesneler/anahat cascade).
  Future<void> deletePage(String pageId) async {
    await _db.transaction(() async {
      final PageRow? page = await getPage(pageId);
      if (page == null) return;
      await _deletePageInternal(page);
    });
  }

  /// #27 — Sayfayı siler ve geri alınabilmesi için anlık görüntüsünü döndürür.
  Future<PageSnapshot?> deletePageWithSnapshot(String pageId) {
    return _db.transaction(() async {
      final PageRow? page = await getPage(pageId);
      if (page == null) return null;
      return _deletePageInternal(page);
    });
  }

  /// Silinen sayfayı bellek kopyasından aynı kimlikle geri koyar.
  Future<PageRow> restorePageSnapshot(PageSnapshot snapshot) {
    return _db.transaction(() async {
      final PageRow source = snapshot.page;
      final DocumentRow? document = await _getDocument(source.documentId);
      if (document == null || document.deletedAt != null) {
        throw StateError(uiText('Belge bulunamadı.'));
      }
      final PageRow? existing = await getPage(source.id);
      if (existing != null) return existing;
      final int now = _nowMs();
      final List<PageRow> ordered = await getPages(source.documentId);
      final int index = source.position.clamp(0, ordered.length);
      final PageRow restored = PageRow(
        id: source.id,
        documentId: source.documentId,
        position: index,
        backgroundKind: source.backgroundKind,
        templateId: source.templateId,
        backgroundMediaId: source.backgroundMediaId,
        pdfPageIndex: source.pdfPageIndex,
        width: source.width,
        height: source.height,
        rotation: source.rotation,
        isInfinite: source.isInfinite,
        isBookmarked: source.isBookmarked,
        ocrState: source.ocrState,
        ocrUpdatedAt: source.ocrUpdatedAt,
        createdAt: source.createdAt,
        updatedAt: now,
      );
      await _db
          .into(_db.pages)
          .insert(
            PagesCompanion.insert(
              id: restored.id,
              documentId: restored.documentId,
              position: restored.position,
              backgroundKind: Value<String>(restored.backgroundKind),
              templateId: Value<String?>(restored.templateId),
              backgroundMediaId: Value<String?>(restored.backgroundMediaId),
              pdfPageIndex: Value<int?>(restored.pdfPageIndex),
              width: restored.width,
              height: restored.height,
              rotation: Value<int>(restored.rotation),
              isInfinite: Value<int>(restored.isInfinite),
              isBookmarked: Value<int>(restored.isBookmarked),
              ocrState: Value<String>(restored.ocrState),
              ocrUpdatedAt: Value<int?>(restored.ocrUpdatedAt),
              createdAt: Value<int>(restored.createdAt),
              updatedAt: Value<int>(restored.updatedAt),
            ),
          );
      ordered.insert(index, restored);
      await _renumberPages(ordered);
      await _insertObjectRows(snapshot.objects);
      await _writeSearchEntries(
        restored.id,
        restored.documentId,
        snapshot.searchEntries,
      );
      await _touchDocument(restored.documentId, now);
      return (await getPage(restored.id))!;
    });
  }

  /// #27 — Sayfadaki tüm nesneleri ve yazılan metin arama satırlarını temizler.
  Future<void> clearPage(String pageId) {
    return _db.transaction(() async {
      final PageRow? page = await getPage(pageId);
      if (page == null) return;
      final int now = _nowMs();
      await (_db.delete(
        _db.pageObjects,
      )..where((PageObjects o) => o.pageId.equals(pageId))).go();
      await _db.customStatement(
        'DELETE FROM page_search WHERE page_id = ?',
        <Object?>[pageId],
      );
      await (_db.update(
        _db.pages,
      )..where((Pages p) => p.id.equals(pageId))).write(
        PagesCompanion(
          updatedAt: Value<int>(now),
          ocrState: const Value<String>('pending'),
        ),
      );
      await _touchDocument(page.documentId, now);
    });
  }

  /// #27 — Sayfadaki belirli nesneleri (ve alt nesnelerini) siler.
  ///
  /// `ids` boşsa hiçbir şey yapılmaz; `null` verilirse sayfadaki tüm nesneler
  /// silinir. Silinen nesne sayısını döndürür.
  Future<int> deleteObjectsOnPage(String pageId, {List<String>? ids}) {
    return _db.transaction(() async {
      final PageRow? page = await getPage(pageId);
      if (page == null) return 0;
      final List<PageObjectRow> existing =
          await (_db.select(_db.pageObjects)
                ..where((PageObjects o) => o.pageId.equals(pageId))
                ..orderBy(<OrderingTerm Function(PageObjects)>[
                  (PageObjects o) => OrderingTerm.asc(o.zIndex),
                  (PageObjects o) => OrderingTerm.asc(o.createdAt),
                  (PageObjects o) => OrderingTerm.asc(o.id),
                ]))
              .get();
      if (existing.isEmpty) return 0;
      final Set<String> targets = ids == null
          ? existing.map((PageObjectRow o) => o.id).toSet()
          : ids.toSet();
      final Set<String> affected = <String>{...targets};
      bool changed = true;
      while (changed) {
        changed = false;
        for (final PageObjectRow object in existing) {
          if (object.parentId != null &&
              affected.contains(object.parentId) &&
              affected.add(object.id)) {
            changed = true;
          }
        }
      }
      final int count = affected.length;
      if (count == 0) return 0;
      final int now = _nowMs();
      await (_db.delete(
        _db.pageObjects,
      )..where((PageObjects o) => o.id.isIn(affected))).go();
      final List<PageObjectRow> remaining = existing
          .where((PageObjectRow o) => !affected.contains(o.id))
          .toList(growable: false);
      for (int i = 0; i < remaining.length; i++) {
        if (remaining[i].zIndex != i) {
          await (_db.update(_db.pageObjects)
                ..where((PageObjects o) => o.id.equals(remaining[i].id)))
              .write(PageObjectsCompanion(zIndex: Value<int>(i)));
        }
      }
      await (_db.update(
        _db.pages,
      )..where((Pages p) => p.id.equals(pageId))).write(
        PagesCompanion(
          updatedAt: Value<int>(now),
          ocrState: const Value<String>('pending'),
        ),
      );
      await _touchDocument(page.documentId, now);
      return count;
    });
  }

  /// #28 — Sayfayı 90° adımlarla döndürür (`±90`, `180`).
  Future<PageRow> rotatePage(String pageId, int delta) {
    return _db.transaction(() async {
      if (delta % 90 != 0) {
        throw ArgumentError.value(
          delta,
          'delta',
          uiText('Dönüş 90° katı olmalı.'),
        );
      }
      final PageRow? page = await getPage(pageId);
      if (page == null) throw StateError(uiText('Sayfa bulunamadı.'));
      final int next = ((page.rotation + delta) % 360 + 360) % 360;
      final int now = _nowMs();
      await (_db.update(
        _db.pages,
      )..where((Pages p) => p.id.equals(pageId))).write(
        PagesCompanion(rotation: Value<int>(next), updatedAt: Value<int>(now)),
      );
      await _touchDocument(page.documentId, now);
      return (await getPage(pageId))!;
    });
  }

  /// #29 — Sayfanın şablonunu değiştirir; sayfadaki nesneler kalır.
  Future<PageRow> setPageTemplate(String pageId, String templateId) {
    return _db.transaction(() async {
      final PageRow? page = await getPage(pageId);
      if (page == null) throw StateError(uiText('Sayfa bulunamadı.'));
      if (!await _templateExists(templateId)) {
        throw ArgumentError.value(
          templateId,
          'templateId',
          uiText('Şablon bulunamadı.'),
        );
      }
      final int now = _nowMs();
      await (_db.update(
        _db.pages,
      )..where((Pages p) => p.id.equals(pageId))).write(
        PagesCompanion(
          backgroundKind: const Value<String>('template'),
          templateId: Value<String?>(templateId),
          backgroundMediaId: const Value<String?>(null),
          pdfPageIndex: const Value<int?>(null),
          updatedAt: Value<int>(now),
          ocrState: const Value<String>('pending'),
        ),
      );
      await _touchDocument(page.documentId, now);
      return (await getPage(pageId))!;
    });
  }

  /// #30 — Sayfa yer imi (S25 "Sayfaya yer imi koy", S12 şerit).
  Future<PageRow> setBookmark(String pageId, bool value) async {
    final PageRow? page = await getPage(pageId);
    if (page == null) throw StateError(uiText('Sayfa bulunamadı.'));
    final int now = _nowMs();
    await (_db.update(
      _db.pages,
    )..where((Pages p) => p.id.equals(pageId))).write(
      PagesCompanion(
        isBookmarked: Value<int>(value ? 1 : 0),
        updatedAt: Value<int>(now),
      ),
    );
    return (await getPage(pageId))!;
  }
}

/// Sayfa ölçüleri için küçük taşıyıcı (genişlik/yükseklik).
class SizeDims {
  const SizeDims(this.width, this.height);
  final double width;
  final double height;
}
