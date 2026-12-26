import 'package:drift/drift.dart';

import '../../core/text/turkish.dart';
import '../database/app_database.dart';
import '../models/library_models.dart';
import 'library_mapper.dart';

/// #40 — Kitaplık genel araması: aktif belge başlıkları ve klasör adları.
///
/// Sorgu ve sütunlar tr-küçük harfe katlanmış (`title_folded` / `name_folded`)
/// değerler üzerinde `LIKE ... ESCAPE '\'` ile karşılaştırılır.
class LibrarySearchRepository {
  LibrarySearchRepository(this._db);

  final AppDatabase _db;

  Future<List<LibraryHit>> search(String query) async {
    final String folded = foldTurkish(query.trim());
    if (folded.isEmpty) return const <LibraryHit>[];
    final String escaped = folded
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    final String pattern = '%$escaped%';

    final String sql =
        '''
SELECT 'document' AS item_kind, id, title AS label, title_folded AS folded,
       updated_at, is_favorite, type, folder_id, template_id, cover_key,
       paper_color, orientation, language, NULL AS color_key,
       1 AS kind_order, 0 AS type_order
FROM v_active_documents
WHERE title_folded LIKE ? ESCAPE '\\'
UNION ALL
SELECT 'folder', id, name, name_folded,
       updated_at, is_favorite, NULL, parent_id, NULL, cover_key,
       NULL, NULL, NULL, color_key,
       0, 0
FROM v_active_folders
WHERE name_folded LIKE ? ESCAPE '\\'
ORDER BY updated_at DESC, folded ASC
''';

    final List<QueryRow> rows = await _db
        .customSelect(
          sql,
          variables: <Variable<Object>>[
            Variable<String>(pattern),
            Variable<String>(pattern),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.documents,
            _db.folders,
          },
        )
        .get();
    return rows.map(mapLibraryRow).toList(growable: false);
  }
}
