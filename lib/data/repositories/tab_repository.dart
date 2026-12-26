import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../models/library_models.dart';

/// #42 — Açık belge sekmeleri (`open_tabs`). Tek aktif sekme DB kısıtıyla korunur.
class TabRepository {
  TabRepository(this._db, {int Function()? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final int Function() _clock;

  Stream<List<OpenTabView>> watchTabs() {
    return _db
        .customSelect(
          '''
SELECT t.document_id, t.position, t.page_id, t.is_active, t.opened_at, d.title
FROM open_tabs t
JOIN documents d ON d.id = t.document_id
ORDER BY t.position ASC
''',
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.openTabs,
            _db.documents,
          },
        )
        .watch()
        .map(
          (List<QueryRow> rows) => rows
              .map(
                (QueryRow row) => OpenTabView(
                  documentId: row.read<String>('document_id'),
                  title: row.read<String>('title'),
                  position: row.read<int>('position'),
                  pageId: row.readNullable<String>('page_id'),
                  isActive: row.read<int>('is_active') == 1,
                  openedAt: row.read<int>('opened_at'),
                ),
              )
              .toList(growable: false),
        );
  }

  Future<OpenTabRow?> getTab(String documentId) {
    return (_db.select(_db.openTabs)
          ..where((OpenTabs t) => t.documentId.equals(documentId)))
        .getSingleOrNull();
  }

  Future<void> open(String documentId, {String? pageId}) {
    return _db.transaction(() async {
      final int now = _clock();
      final OpenTabRow? existing =
          await (_db.select(_db.openTabs)
                ..where((OpenTabs t) => t.documentId.equals(documentId)))
              .getSingleOrNull();

      await _db
          .update(_db.openTabs)
          .write(const OpenTabsCompanion(isActive: Value<int>(0)));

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
    });
  }

  /// Tek belge sekmesi modu (`open_as_tabs = 0`): diğer sekmeleri kapatır,
  /// bu belgeyi tek etkin sekme yapar.
  Future<void> openExclusive(String documentId, {String? pageId}) {
    return _db.transaction(() async {
      final int now = _clock();
      final OpenTabRow? existing =
          await (_db.select(_db.openTabs)
                ..where((OpenTabs t) => t.documentId.equals(documentId)))
              .getSingleOrNull();
      await (_db.delete(
        _db.openTabs,
      )..where((OpenTabs t) => t.documentId.equals(documentId).not())).go();
      if (existing != null) {
        await (_db.update(
          _db.openTabs,
        )..where((OpenTabs t) => t.documentId.equals(documentId))).write(
          OpenTabsCompanion(
            position: const Value<int>(0),
            isActive: const Value<int>(1),
            pageId: Value<String?>(pageId ?? existing.pageId),
          ),
        );
      } else {
        await _db
            .into(_db.openTabs)
            .insert(
              OpenTabsCompanion.insert(
                documentId: documentId,
                position: 0,
                pageId: Value<String?>(pageId),
                scrollOffset: const Value<double>(0),
                isActive: const Value<int>(1),
                openedAt: Value<int>(now),
              ),
            );
      }
    });
  }

  Future<void> activate(String documentId) async {
    await _db.transaction(() async {
      await _db
          .update(_db.openTabs)
          .write(const OpenTabsCompanion(isActive: Value<int>(0)));
      await (_db.update(_db.openTabs)
            ..where((OpenTabs t) => t.documentId.equals(documentId)))
          .write(const OpenTabsCompanion(isActive: Value<int>(1)));
    });
  }

  Future<void> close(String documentId) {
    return _db.transaction(
      () => closeOpenTabsForDocuments(_db, <String>[documentId]),
    );
  }
}

/// Açık sekmeleri transaction içinde kapatır; kalan son sekmeyi etkinleştirir
/// ve sıraları yoğunlaştırır. Belge/klasör çöpe atma işlemleri de kullanır.
Future<void> closeOpenTabsForDocuments(
  AppDatabase db,
  Iterable<String> documentIds,
) async {
  final Set<String> ids = documentIds.toSet();
  if (ids.isEmpty) return;

  final List<OpenTabRow> targets = await (db.select(
    db.openTabs,
  )..where((OpenTabs t) => t.documentId.isIn(ids))).get();
  if (targets.isEmpty) return;

  final bool closedActive = targets.any((OpenTabRow t) => t.isActive == 1);
  await (db.delete(
    db.openTabs,
  )..where((OpenTabs t) => t.documentId.isIn(ids))).go();

  if (closedActive) {
    final List<OpenTabRow> remaining =
        await (db.select(db.openTabs)
              ..orderBy(<OrderingTerm Function(OpenTabs)>[
                (OpenTabs t) => OrderingTerm.desc(t.position),
              ])
              ..limit(1))
            .get();
    if (remaining.isNotEmpty) {
      await (db.update(db.openTabs)..where(
            (OpenTabs t) => t.documentId.equals(remaining.first.documentId),
          ))
          .write(const OpenTabsCompanion(isActive: Value<int>(1)));
    }
  }

  final List<OpenTabRow> remaining =
      await (db.select(db.openTabs)..orderBy(<OrderingTerm Function(OpenTabs)>[
            (OpenTabs t) => OrderingTerm.asc(t.position),
          ]))
          .get();
  for (int i = 0; i < remaining.length; i++) {
    if (remaining[i].position != i) {
      await (db.update(db.openTabs)..where(
            (OpenTabs t) => t.documentId.equals(remaining[i].documentId),
          ))
          .write(OpenTabsCompanion(position: Value<int>(i)));
    }
  }
}
