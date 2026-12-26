import 'package:x_notebook/core/ui_text.dart';
import 'package:drift/drift.dart';

import '../../core/ids/id_generator.dart';
import '../../core/text/turkish.dart';
import '../database/app_database.dart';
import '../models/library_models.dart';
import '../models/page_geometry.dart';
import 'library_mapper.dart';
import 'tab_repository.dart';

/// Belge işlemleri: oluşturma (#1), kitaplık akışı (#2), açılış kaydı (#43),
/// favori/çöp/yeniden adlandırma/taşıma/çoğaltma (#38, #41).
class DocumentRepository {
  DocumentRepository(this._db, {IdGenerator? ids, int Function()? clock})
    : _ids = ids ?? UuidV7Generator(),
      _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final IdGenerator _ids;
  final int Function() _clock;

  int _nowMs() => _clock();

  /// #1 — Defter + ilk sayfa (şablon) + açık sekme tek transaction'da.
  Future<DocumentRow> createNotebook(CreateNotebookInput input) {
    return _db.transaction(() async {
      final int now = _nowMs();
      final AppSettingsRow? defaults = await (_db.select(
        _db.appSettings,
      )..where((AppSettings t) => t.id.equals(1))).getSingleOrNull();

      final String templateId =
          input.templateId ?? defaults?.defaultTemplateId ?? 'kareli';
      final String orientation =
          input.orientation ?? defaults?.defaultOrientation ?? 'portrait';
      final String coverKey =
          input.coverKey ?? defaults?.defaultCoverKey ?? 'plain_brown';
      final String paperColor =
          input.paperColor ?? defaults?.defaultPaperColor ?? 'yellow';
      final String language =
          input.language ?? defaults?.defaultLanguage ?? 'tr';
      final String type = input.type;

      if (input.folderId != null && !await _isFolderActive(input.folderId!)) {
        throw StateError(uiText('Hedef klasör bulunamadı.'));
      }

      final String requested = (input.title ?? '').trim();
      final String title = await _uniqueTitle(
        requested.isEmpty ? uiText('İsimsiz Defter') : requested,
      );

      final String documentId = _ids.next();
      await _db
          .into(_db.documents)
          .insert(
            DocumentsCompanion.insert(
              id: documentId,
              folderId: Value<String?>(input.folderId),
              type: type,
              title: title,
              titleFolded: foldTurkish(title),
              templateId: Value<String?>(templateId),
              coverKey: Value<String>(coverKey),
              paperColor: Value<String>(paperColor),
              orientation: Value<String>(orientation),
              language: Value<String>(language),
              scrollDirection: const Value<String>('vertical'),
              sourceMediaId: const Value<String?>(null),
              isFavorite: const Value<int>(0),
              lastOpenedAt: const Value<int?>(null),
              deletedAt: const Value<int?>(null),
              createdAt: Value<int>(now),
              updatedAt: Value<int>(now),
            ),
          );

      final PageDimensions dims = pageDimensionsFor(orientation);
      final bool whiteboard = type == 'whiteboard';
      final String pageId = _ids.next();
      await _db
          .into(_db.pages)
          .insert(
            PagesCompanion.insert(
              id: pageId,
              documentId: documentId,
              position: 0,
              backgroundKind: Value<String>(whiteboard ? 'blank' : 'template'),
              templateId: Value<String?>(templateId),
              backgroundMediaId: const Value<String?>(null),
              pdfPageIndex: const Value<int?>(null),
              width: dims.width,
              height: dims.height,
              rotation: const Value<int>(0),
              isInfinite: Value<int>(whiteboard ? 1 : 0),
              isBookmarked: const Value<int>(0),
              ocrState: const Value<String>('pending'),
              ocrUpdatedAt: const Value<int?>(null),
              createdAt: Value<int>(now),
              updatedAt: Value<int>(now),
            ),
          );

      await _touchOpenedTx(documentId: documentId, pageId: pageId, now: now);

      return await (_db.select(
        _db.documents,
      )..where((Documents d) => d.id.equals(documentId))).getSingle();
    });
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

  Future<String> _uniqueTitle(String base, {String? excludeId}) async {
    String candidate = base;
    int n = 2;
    while (true) {
      final String folded = foldTurkish(candidate);
      final DocumentRow? existing =
          await (_db.select(_db.documents)
                ..where(
                  (Documents d) =>
                      d.titleFolded.equals(folded) &
                      d.deletedAt.isNull() &
                      (excludeId == null
                          ? const Constant(true)
                          : d.id.equals(excludeId).not()),
                )
                ..limit(1))
              .getSingleOrNull();
      if (existing == null) return candidate;
      candidate = '$base $n';
      n++;
    }
  }

  Future<String> _uniqueCopyTitle(String base) async {
    int n = 1;
    while (true) {
      final String candidate = '$base ($n)';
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
      n++;
    }
  }

  /// #2 — Aktif klasör ve belgeleri reaktif listeler (`v_active_*`).
  Stream<List<LibraryItem>> watchLibrary({
    String? folderId,
    LibrarySort sort = LibrarySort.date,
    bool favoritesOnly = false,
    bool allFolders = false,
  }) {
    final String docFilter = allFolders
        ? (favoritesOnly ? 'WHERE is_favorite = 1' : '')
        : (folderId == null
              ? 'WHERE folder_id IS NULL${favoritesOnly ? ' AND is_favorite = 1' : ''}'
              : 'WHERE folder_id = ?${favoritesOnly ? ' AND is_favorite = 1' : ''}');
    final String folderFilter = allFolders
        ? (favoritesOnly ? 'WHERE is_favorite = 1' : '')
        : (folderId == null
              ? 'WHERE parent_id IS NULL${favoritesOnly ? ' AND is_favorite = 1' : ''}'
              : 'WHERE parent_id = ?${favoritesOnly ? ' AND is_favorite = 1' : ''}');

    final String orderBy = switch (sort) {
      LibrarySort.date =>
        'ORDER BY kind_order ASC, updated_at DESC, folded ASC',
      LibrarySort.name =>
        'ORDER BY kind_order ASC, folded ASC, updated_at DESC',
      LibrarySort.type =>
        'ORDER BY kind_order ASC, type_order ASC, folded ASC, updated_at DESC',
    };

    final String sql =
        '''
SELECT 'document' AS item_kind, id, title AS label, title_folded AS folded,
       updated_at, is_favorite, type, folder_id, template_id, cover_key,
       paper_color, orientation, language, NULL AS color_key,
       1 AS kind_order,
       CASE type WHEN 'notebook' THEN 1 WHEN 'pdf' THEN 2
                 WHEN 'whiteboard' THEN 3 WHEN 'textdoc' THEN 4 ELSE 9 END AS type_order
FROM v_active_documents $docFilter
UNION ALL
SELECT 'folder', id, name, name_folded,
       updated_at, is_favorite, NULL, parent_id, NULL, cover_key,
       NULL, NULL, NULL, color_key,
       0, 0
FROM v_active_folders $folderFilter
$orderBy
''';
    final List<Variable<Object>> variables = <Variable<Object>>[
      if (!allFolders && folderId != null) ...<Variable<Object>>[
        Variable<String>(folderId),
        Variable<String>(folderId),
      ],
    ];
    final Stream<List<LibraryItem>> stream = _db
        .customSelect(
          sql,
          variables: variables,
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.documents,
            _db.folders,
          },
        )
        .watch()
        .map(
          (List<QueryRow> rows) =>
              rows.map(mapLibraryRow).toList(growable: false),
        );
    if (sort != LibrarySort.name) return stream;
    return stream.map((List<LibraryItem> items) {
      final List<LibraryItem> sorted = List<LibraryItem>.of(items);
      sorted.sort((LibraryItem a, LibraryItem b) {
        final bool aFolder = a is LibraryFolder;
        final bool bFolder = b is LibraryFolder;
        if (aFolder != bFolder) return aFolder ? -1 : 1;
        final int c = compareTurkishFold(a.title, b.title);
        if (c != 0) return c;
        return b.updatedAt.compareTo(a.updatedAt);
      });
      return List<LibraryItem>.unmodifiable(sorted);
    });
  }

  /// S03 — Tüm ağaçtaki favori belge ve klasörler.
  Stream<List<LibraryItem>> watchFavorites({
    LibrarySort sort = LibrarySort.date,
  }) {
    return watchLibrary(sort: sort, favoritesOnly: true, allFolders: true);
  }

  Stream<DocumentRow?> watchDocument(String documentId) {
    return (_db.select(
      _db.documents,
    )..where((Documents d) => d.id.equals(documentId))).watchSingleOrNull();
  }

  /// #45 — Belgeye özel kaydırma yönü (Dikey / Yatay).
  ///
  /// Görünüm tercihi içerik düzenlemesi sayılmaz; `updated_at` değişmez.
  Future<DocumentRow> setScrollDirection(
    String documentId,
    String direction,
  ) async {
    if (direction != 'vertical' && direction != 'horizontal') {
      throw ArgumentError.value(
        direction,
        'direction',
        uiText('Geçersiz kaydırma yönü.'),
      );
    }
    final DocumentRow? existing = await getDocument(documentId);
    if (existing == null) throw StateError(uiText('Belge bulunamadı.'));
    if (existing.scrollDirection != direction) {
      await (_db.update(_db.documents)
            ..where((Documents d) => d.id.equals(documentId)))
          .write(DocumentsCompanion(scrollDirection: Value<String>(direction)));
    }
    return (await getDocument(documentId))!;
  }

  /// Aktif belgeleri (klasör çöpü dışındakiler) güncellenme sırasıyla döndürür.
  Future<List<DocumentRow>> listActiveDocuments() async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT * FROM v_active_documents ORDER BY updated_at DESC, id ASC',
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.documents,
            _db.folders,
          },
        )
        .get();
    return rows.map(_mapDocumentRow).toList(growable: false);
  }

  /// Belge `v_active_documents` içinde mi (silinmemiş ve klasörü aktif)?
  Future<bool> isActive(String documentId) async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT 1 AS ok FROM v_active_documents WHERE id = ? LIMIT 1',
          variables: <Variable<Object>>[Variable<String>(documentId)],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.documents,
            _db.folders,
          },
        )
        .get();
    return rows.isNotEmpty;
  }

  DocumentRow _mapDocumentRow(QueryRow row) {
    return DocumentRow(
      id: row.read<String>('id'),
      folderId: row.readNullable<String>('folder_id'),
      type: row.read<String>('type'),
      title: row.read<String>('title'),
      titleFolded: row.read<String>('title_folded'),
      templateId: row.readNullable<String>('template_id'),
      coverKey: row.read<String>('cover_key'),
      paperColor: row.read<String>('paper_color'),
      orientation: row.read<String>('orientation'),
      language: row.read<String>('language'),
      scrollDirection: row.read<String>('scroll_direction'),
      sourceMediaId: row.readNullable<String>('source_media_id'),
      isFavorite: row.read<int>('is_favorite'),
      lastOpenedAt: row.readNullable<int>('last_opened_at'),
      deletedAt: row.readNullable<int>('deleted_at'),
      createdAt: row.read<int>('created_at'),
      updatedAt: row.read<int>('updated_at'),
    );
  }

  Future<DocumentRow?> getDocument(String documentId) {
    return (_db.select(
      _db.documents,
    )..where((Documents d) => d.id.equals(documentId))).getSingleOrNull();
  }

  Future<PageRow?> getFirstPage(String documentId) {
    return (_db.select(_db.pages)
          ..where((Pages p) => p.documentId.equals(documentId))
          ..orderBy(<OrderingTerm Function(Pages)>[
            (Pages p) => OrderingTerm.asc(p.position),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// #43 — Son açılan belge/sayfa, `last_opened_at` ve sekme kaydı.
  Future<void> touchOpened(String documentId, {String? pageId}) {
    return _db.transaction(() async {
      final DocumentRow? doc = await getDocument(documentId);
      if (doc == null) return;
      final int now = _nowMs();
      String? resolvedPageId = pageId;
      if (resolvedPageId == null) {
        final OpenTabRow? tab =
            await (_db.select(_db.openTabs)
                  ..where((OpenTabs t) => t.documentId.equals(documentId)))
                .getSingleOrNull();
        resolvedPageId = tab?.pageId ?? (await getFirstPage(documentId))?.id;
      }
      await _touchOpenedTx(
        documentId: documentId,
        pageId: resolvedPageId,
        now: now,
      );
    });
  }

  Future<void> _touchOpenedTx({
    required String documentId,
    required String? pageId,
    required int now,
  }) async {
    await (_db.update(_db.documents)
          ..where((Documents d) => d.id.equals(documentId)))
        .write(DocumentsCompanion(lastOpenedAt: Value<int>(now)));

    // Tek aktif sekme: önce diğerlerini kapat.
    await _db
        .update(_db.openTabs)
        .write(const OpenTabsCompanion(isActive: Value<int>(0)));
    final OpenTabRow? existing =
        await (_db.select(_db.openTabs)
              ..where((OpenTabs t) => t.documentId.equals(documentId)))
            .getSingleOrNull();
    if (existing != null) {
      await (_db.update(
        _db.openTabs,
      )..where((OpenTabs t) => t.documentId.equals(documentId))).write(
        OpenTabsCompanion(
          isActive: const Value<int>(1),
          pageId: Value<String?>(pageId ?? existing.pageId),
        ),
      );
    } else {
      final List<OpenTabRow> tabs = await _db.select(_db.openTabs).get();
      final int nextPosition = tabs.isEmpty
          ? 0
          : tabs
                    .map((OpenTabRow t) => t.position)
                    .reduce((int a, int b) => a > b ? a : b) +
                1;
      await _db
          .into(_db.openTabs)
          .insert(
            OpenTabsCompanion.insert(
              documentId: documentId,
              position: nextPosition,
              pageId: Value<String?>(pageId),
              scrollOffset: const Value<double>(0),
              isActive: const Value<int>(1),
              openedAt: Value<int>(now),
            ),
          );
    }

    await (_db.update(
      _db.appSettings,
    )..where((AppSettings s) => s.id.equals(1))).write(
      AppSettingsCompanion(
        lastOpenedDocumentId: Value<String?>(documentId),
        lastOpenedPageId: Value<String?>(pageId),
        updatedAt: Value<int>(now),
      ),
    );
  }

  /// Yıldız durumunu değiştirir (S02/S03/S24).
  Future<void> setFavorite(String id, bool value) async {
    await (_db.update(_db.documents)
          ..where((Documents d) => d.id.equals(id) & d.deletedAt.isNull()))
        .write(DocumentsCompanion(isFavorite: Value<int>(value ? 1 : 0)));
  }

  /// #38 — Belgeleri çöpe taşır ve açık sekmelerini kapatır.
  Future<void> trash(Iterable<String> ids) async {
    final List<String> list = ids.toSet().toList(growable: false);
    if (list.isEmpty) return;
    await _db.transaction(() async {
      final int now = _nowMs();
      await (_db.update(_db.documents)
            ..where((Documents d) => d.id.isIn(list) & d.deletedAt.isNull()))
          .write(DocumentsCompanion(deletedAt: Value<int?>(now)));
      await closeOpenTabsForDocuments(_db, list);

      final AppSettingsRow? settings = await (_db.select(
        _db.appSettings,
      )..where((AppSettings s) => s.id.equals(1))).getSingleOrNull();
      if (settings != null &&
          settings.lastOpenedDocumentId != null &&
          list.contains(settings.lastOpenedDocumentId)) {
        await (_db.update(
          _db.appSettings,
        )..where((AppSettings s) => s.id.equals(1))).write(
          const AppSettingsCompanion(
            lastOpenedDocumentId: Value<String?>(null),
            lastOpenedPageId: Value<String?>(null),
          ),
        );
      }
    });
  }

  /// #38 — Çöpteki belgeleri geri alır.
  Future<void> restore(Iterable<String> ids) async {
    final List<String> list = ids.toSet().toList(growable: false);
    if (list.isEmpty) return;
    await (_db.update(_db.documents)
          ..where((Documents d) => d.id.isIn(list) & d.deletedAt.isNotNull()))
        .write(const DocumentsCompanion(deletedAt: Value<int?>(null)));
  }

  /// #38 — Belgeleri kalıcı olarak siler (sayfa/nesne/sekme CASCADE).
  Future<void> purge(Iterable<String> ids) async {
    final List<String> list = ids.toSet().toList(growable: false);
    if (list.isEmpty) return;
    await _db.transaction(() async {
      await closeOpenTabsForDocuments(_db, list);
      await (_db.delete(
        _db.documents,
      )..where((Documents d) => d.id.isIn(list))).go();
    });
  }

  /// #41 — Belgeyi yeniden adlandırır; çakışan ad numaralanır.
  Future<DocumentRow> rename(String id, String title) async {
    final String trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(title, 'title', uiText('Başlık boş olamaz.'));
    }
    return _db.transaction(() async {
      final DocumentRow? existing = await getDocument(id);
      if (existing == null) throw StateError(uiText('Belge bulunamadı.'));
      final int now = _nowMs();
      final String unique = await _uniqueTitle(trimmed, excludeId: id);
      await (_db.update(
        _db.documents,
      )..where((Documents d) => d.id.equals(id))).write(
        DocumentsCompanion(
          title: Value<String>(unique),
          titleFolded: Value<String>(foldTurkish(unique)),
          updatedAt: Value<int>(now),
        ),
      );
      return (await getDocument(id))!;
    });
  }

  /// #41 — Belgeyi klasöre taşır (`null` = kitaplık kökü).
  Future<DocumentRow> move(String id, String? folderId) async {
    return _db.transaction(() async {
      final DocumentRow? existing = await getDocument(id);
      if (existing == null) throw StateError(uiText('Belge bulunamadı.'));
      if (folderId != null && !await _isFolderActive(folderId)) {
        throw StateError(uiText('Hedef klasör bulunamadı.'));
      }
      final int now = _nowMs();
      await (_db.update(
        _db.documents,
      )..where((Documents d) => d.id.equals(id))).write(
        DocumentsCompanion(
          folderId: Value<String?>(folderId),
          updatedAt: Value<int>(now),
        ),
      );
      return (await getDocument(id))!;
    });
  }

  /// #41 — Belgeyi sayfa ve nesneleriyle çoğaltır; medya satırları paylaşılır.
  Future<DocumentRow> duplicate(String id) {
    return _db.transaction(() async {
      final DocumentRow? source = await getDocument(id);
      if (source == null) throw StateError(uiText('Belge bulunamadı.'));
      final int now = _nowMs();
      final String newId = _ids.next();
      final String title = await _uniqueCopyTitle(source.title);

      await _db
          .into(_db.documents)
          .insert(
            DocumentsCompanion.insert(
              id: newId,
              folderId: Value<String?>(source.folderId),
              type: source.type,
              title: title,
              titleFolded: foldTurkish(title),
              templateId: Value<String?>(source.templateId),
              coverKey: Value<String>(source.coverKey),
              paperColor: Value<String>(source.paperColor),
              orientation: Value<String>(source.orientation),
              language: Value<String>(source.language),
              scrollDirection: Value<String>(source.scrollDirection),
              sourceMediaId: Value<String?>(source.sourceMediaId),
              isFavorite: const Value<int>(0),
              lastOpenedAt: const Value<int?>(null),
              deletedAt: const Value<int?>(null),
              createdAt: Value<int>(now),
              updatedAt: Value<int>(now),
            ),
          );

      final List<PageRow> pages =
          await (_db.select(_db.pages)
                ..where((Pages p) => p.documentId.equals(id))
                ..orderBy(<OrderingTerm Function(Pages)>[
                  (Pages p) => OrderingTerm.asc(p.position),
                  (Pages p) => OrderingTerm.asc(p.id),
                ]))
              .get();

      final Map<String, String> pageIdMap = <String, String>{};
      for (final PageRow page in pages) {
        final String newPageId = _ids.next();
        pageIdMap[page.id] = newPageId;
        await _db
            .into(_db.pages)
            .insert(
              PagesCompanion.insert(
                id: newPageId,
                documentId: newId,
                position: page.position,
                backgroundKind: Value<String>(page.backgroundKind),
                templateId: Value<String?>(page.templateId),
                backgroundMediaId: Value<String?>(page.backgroundMediaId),
                pdfPageIndex: Value<int?>(page.pdfPageIndex),
                width: page.width,
                height: page.height,
                rotation: Value<int>(page.rotation),
                isInfinite: Value<int>(page.isInfinite),
                isBookmarked: Value<int>(page.isBookmarked),
                ocrState: Value<String>(page.ocrState),
                ocrUpdatedAt: Value<int?>(page.ocrUpdatedAt),
                createdAt: Value<int>(now),
                updatedAt: Value<int>(now),
              ),
            );

        final List<PageObjectRow> objects =
            await (_db.select(_db.pageObjects)
                  ..where((PageObjects o) => o.pageId.equals(page.id))
                  ..orderBy(<OrderingTerm Function(PageObjects)>[
                    (PageObjects o) => OrderingTerm.asc(o.zIndex),
                    (PageObjects o) => OrderingTerm.asc(o.id),
                  ]))
                .get();
        final Map<String, String> objectIdMap = <String, String>{
          for (final PageObjectRow object in objects) object.id: _ids.next(),
        };
        for (final PageObjectRow object in objects) {
          await _db
              .into(_db.pageObjects)
              .insert(
                PageObjectsCompanion.insert(
                  id: objectIdMap[object.id]!,
                  pageId: newPageId,
                  parentId: Value<String?>(
                    object.parentId == null
                        ? null
                        : objectIdMap[object.parentId],
                  ),
                  kind: object.kind,
                  zIndex: object.zIndex,
                  x: Value<double>(object.x),
                  y: Value<double>(object.y),
                  width: Value<double>(object.width),
                  height: Value<double>(object.height),
                  rotation: Value<double>(object.rotation),
                  mediaId: Value<String?>(object.mediaId),
                  ink: Value<Uint8List?>(object.ink),
                  props: Value<String>(object.props),
                  createdAt: Value<int>(now),
                  updatedAt: Value<int>(now),
                ),
              );
        }
      }

      // Sayfa içi arama satırları varsa yeni sayfalara kopyalanır.
      final List<QueryRow> searchRows = await _db
          .customSelect(
            'SELECT page_id, source, content FROM page_search WHERE document_id = ?',
            variables: <Variable<Object>>[Variable<String>(id)],
          )
          .get();
      for (final QueryRow row in searchRows) {
        final String? newPageId = pageIdMap[row.read<String>('page_id')];
        if (newPageId == null) continue;
        await _db.customStatement(
          'INSERT INTO page_search (page_id, document_id, source, content) VALUES (?, ?, ?, ?)',
          <Object?>[
            newPageId,
            newId,
            row.read<String>('source'),
            row.read<String>('content'),
          ],
        );
      }

      return (await getDocument(newId))!;
    });
  }
}
