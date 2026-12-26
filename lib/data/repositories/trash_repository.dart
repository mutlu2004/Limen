import 'package:drift/drift.dart';

import '../../core/text/turkish.dart';
import '../database/app_database.dart';
import '../models/library_models.dart';
import 'tab_repository.dart';

/// #39 — Çöp listesi (`deleted_at IS NOT NULL`) ve çöpü boşaltma.
///
/// Klasör çöpü alt ağacı görünümlerden düşer; listede yalnız doğrudan çöpe
/// atılmış klasörler/belgeler görünür. Fiziksel silme FK CASCADE kullanır.
class TrashRepository {
  TrashRepository(this._db);

  final AppDatabase _db;

  Stream<List<TrashItem>> watch({
    TrashFilter filter = TrashFilter.any,
    LibrarySort sort = LibrarySort.date,
  }) {
    String docWhere = 'deleted_at IS NOT NULL';
    String folderWhere = 'deleted_at IS NOT NULL';
    final List<Variable<Object>> variables = <Variable<Object>>[];

    switch (filter) {
      case TrashFilter.any:
        break;
      case TrashFilter.folder:
        docWhere = '0';
        break;
      case TrashFilter.notebook:
      case TrashFilter.pdf:
      case TrashFilter.whiteboard:
      case TrashFilter.textdoc:
        docWhere = 'deleted_at IS NOT NULL AND type = ?';
        folderWhere = '0';
        variables.add(Variable<String>(filter.name));
    }

    final String orderBy = switch (sort) {
      LibrarySort.date =>
        'ORDER BY deleted_at DESC, kind ASC, folded ASC',
      LibrarySort.name => 'ORDER BY folded ASC, deleted_at DESC',
      LibrarySort.type =>
        'ORDER BY type_order ASC, deleted_at DESC, folded ASC',
    };

    final String sql =
        '''
SELECT 'document' AS kind, id, title AS label, deleted_at, type,
       is_favorite, NULL AS color_key, cover_key, title_folded AS folded,
       CASE type WHEN 'notebook' THEN 1 WHEN 'pdf' THEN 2
                 WHEN 'whiteboard' THEN 3 WHEN 'textdoc' THEN 4 ELSE 9 END AS type_order
FROM documents WHERE $docWhere
UNION ALL
SELECT 'folder', id, name, deleted_at, NULL,
       is_favorite, color_key, cover_key, name_folded,
       0
FROM folders WHERE $folderWhere
$orderBy
''';

    final Stream<List<TrashItem>> stream = _db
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
          (List<QueryRow> rows) => rows
              .map(
                (QueryRow row) => TrashItem(
                  kind: row.read<String>('kind'),
                  id: row.read<String>('id'),
                  title: row.read<String>('label'),
                  deletedAt: row.read<int>('deleted_at'),
                  type: row.readNullable<String>('type'),
                  isFavorite: row.read<int>('is_favorite') == 1,
                  colorKey: row.readNullable<String>('color_key'),
                  coverKey: row.readNullable<String>('cover_key'),
                ),
              )
              .toList(growable: false),
        );
    if (sort != LibrarySort.name) return stream;
    return stream.map((List<TrashItem> items) {
      final List<TrashItem> sorted = List<TrashItem>.of(items);
      sorted.sort((TrashItem a, TrashItem b) {
        final int c = compareTurkishFold(a.title, b.title);
        if (c != 0) return c;
        return b.deletedAt.compareTo(a.deletedAt);
      });
      return List<TrashItem>.unmodifiable(sorted);
    });
  }

  Future<List<String>> _affectedDocumentIds() async {
    final List<QueryRow> rows = await _db
        .customSelect(
          '''
WITH RECURSIVE tree(id) AS (
  SELECT id FROM folders WHERE deleted_at IS NOT NULL
  UNION ALL
  SELECT f.id FROM folders f JOIN tree t ON f.parent_id = t.id
)
SELECT d.id AS document_id
FROM documents d
JOIN tree t ON t.id = d.folder_id
UNION
SELECT id FROM documents WHERE deleted_at IS NOT NULL
''',
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.folders,
            _db.documents,
          },
        )
        .get();
    return rows
        .map((QueryRow r) => r.read<String>('document_id'))
        .toList(growable: false);
  }

  /// #39 — Çöpteki tüm belge ve klasörleri fiziksel olarak siler.
  Future<void> emptyTrash() {
    return _db.transaction(() async {
      final List<String> docIds = await _affectedDocumentIds();
      if (docIds.isNotEmpty) {
        await closeOpenTabsForDocuments(_db, docIds);
      }
      await (_db.delete(
        _db.folders,
      )..where((Folders f) => f.deletedAt.isNotNull())).go();
      await (_db.delete(
        _db.documents,
      )..where((Documents d) => d.deletedAt.isNotNull())).go();
    });
  }

  Future<void> restoreItem(TrashItem item) {
    if (item.isFolder) {
      return (_db.update(_db.folders)
            ..where((Folders f) => f.id.equals(item.id) & f.deletedAt.isNotNull()))
          .write(const FoldersCompanion(deletedAt: Value<int?>(null)));
    }
    return (_db.update(_db.documents)
          ..where(
            (Documents d) => d.id.equals(item.id) & d.deletedAt.isNotNull(),
          ))
        .write(const DocumentsCompanion(deletedAt: Value<int?>(null)));
  }

  Future<void> purgeItem(TrashItem item) {
    return _db.transaction(() async {
      if (item.isFolder) {
        final List<QueryRow> rows = await _db
            .customSelect(
              '''
WITH RECURSIVE tree(id) AS (
  SELECT id FROM folders WHERE id = ?
  UNION ALL
  SELECT f.id FROM folders f JOIN tree t ON f.parent_id = t.id
)
SELECT d.id AS document_id FROM documents d JOIN tree t ON t.id = d.folder_id
''',
              variables: <Variable<Object>>[Variable<String>(item.id)],
              readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
                _db.folders,
                _db.documents,
              },
            )
            .get();
        await closeOpenTabsForDocuments(
          _db,
          rows.map((QueryRow r) => r.read<String>('document_id')),
        );
        await (_db.delete(
          _db.folders,
        )..where((Folders f) => f.id.equals(item.id))).go();
      } else {
        await closeOpenTabsForDocuments(_db, <String>[item.id]);
        await (_db.delete(
          _db.documents,
        )..where((Documents d) => d.id.equals(item.id))).go();
      }
    });
  }
}
