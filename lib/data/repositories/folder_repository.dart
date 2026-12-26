import 'package:x_notebook/core/ui_text.dart';
import 'package:drift/drift.dart';

import '../../core/ids/id_generator.dart';
import '../../core/text/turkish.dart';
import '../database/app_database.dart';
import 'tab_repository.dart';

/// Klasör işlemleri (#9–#12): oluştur, adlandır, taşı, yıldızla, çöpe at,
/// geri al, kalıcı sil. Alt ağaç görünürlüğü `v_active_*` görünümleriyle yönetilir.
class FolderRepository {
  FolderRepository(this._db, {IdGenerator? ids, int Function()? clock})
    : _ids = ids ?? UuidV7Generator(),
      _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final IdGenerator _ids;
  final int Function() _clock;

  int _nowMs() => _clock();

  Future<FolderRow?> getById(String id) {
    return (_db.select(
      _db.folders,
    )..where((Folders f) => f.id.equals(id))).getSingleOrNull();
  }

  Stream<FolderRow?> watchById(String id) {
    return (_db.select(
      _db.folders,
    )..where((Folders f) => f.id.equals(id))).watchSingleOrNull();
  }

  Future<bool> _isActive(String id) async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT 1 AS ok FROM v_active_folders WHERE id = ? LIMIT 1',
          variables: <Variable<Object>>[Variable<String>(id)],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.folders},
        )
        .get();
    return rows.isNotEmpty;
  }

  /// Aktif klasör ağacını (görünüm üzerinden) döndürür; taşıma seçici kullanır.
  Future<List<FolderRow>> listActive() async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT * FROM v_active_folders ORDER BY name_folded ASC, id ASC',
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.folders},
        )
        .get();
    return rows.map(_mapFolderRow).toList(growable: false);
  }

  /// Kökten hedefe doğru aktif klasör zinciri (S15 başlık yolu).
  Future<List<FolderRow>> breadcrumb(String folderId) async {
    final List<FolderRow> chain = <FolderRow>[];
    final Set<String> seen = <String>{};
    String? cursor = folderId;
    while (cursor != null && seen.add(cursor)) {
      final FolderRow? row = await getById(cursor);
      if (row == null) break;
      chain.add(row);
      cursor = row.parentId;
    }
    return chain.reversed.toList(growable: false);
  }

  FolderRow _mapFolderRow(QueryRow row) {
    return FolderRow(
      id: row.read<String>('id'),
      parentId: row.readNullable<String>('parent_id'),
      name: row.read<String>('name'),
      nameFolded: row.read<String>('name_folded'),
      colorKey: row.readNullable<String>('color_key'),
      coverKey: row.readNullable<String>('cover_key'),
      isFavorite: row.read<int>('is_favorite'),
      deletedAt: row.readNullable<int>('deleted_at'),
      createdAt: row.read<int>('created_at'),
      updatedAt: row.read<int>('updated_at'),
    );
  }

  Future<String> _uniqueName(
    String base, {
    required String? parentId,
    String? excludeId,
  }) async {
    String candidate = base;
    int n = 2;
    while (true) {
      final String folded = foldTurkish(candidate);
      final FolderRow? existing =
          await (_db.select(_db.folders)
                ..where(
                  (Folders f) =>
                      f.nameFolded.equals(folded) &
                      f.deletedAt.isNull() &
                      (parentId == null
                          ? f.parentId.isNull()
                          : f.parentId.equals(parentId)) &
                      (excludeId == null
                          ? const Constant(true)
                          : f.id.equals(excludeId).not()),
                )
                ..limit(1))
              .getSingleOrNull();
      if (existing == null) return candidate;
      candidate = '$base $n';
      n++;
    }
  }

  /// #9 — Klasör oluşturur; `parentId` doluysa iç içe klasör olur.
  Future<FolderRow> create({
    String? parentId,
    required String name,
    String? colorKey,
    String? coverKey,
  }) {
    return _db.transaction(() async {
      final String trimmed = name.trim();
      if (trimmed.isEmpty) {
        throw ArgumentError.value(
          name,
          'name',
          uiText('Klasör adı boş olamaz.'),
        );
      }
      if (parentId != null && !await _isActive(parentId)) {
        throw StateError(uiText('Üst klasör bulunamadı.'));
      }
      final String unique = await _uniqueName(trimmed, parentId: parentId);
      final int now = _nowMs();
      final String id = _ids.next();
      await _db
          .into(_db.folders)
          .insert(
            FoldersCompanion.insert(
              id: id,
              parentId: Value<String?>(parentId),
              name: unique,
              nameFolded: foldTurkish(unique),
              colorKey: Value<String?>(colorKey),
              coverKey: Value<String?>(coverKey),
              isFavorite: const Value<int>(0),
              deletedAt: const Value<int?>(null),
              createdAt: Value<int>(now),
              updatedAt: Value<int>(now),
            ),
          );
      return (await getById(id))!;
    });
  }

  /// #10 — Klasörü yeniden adlandırır.
  Future<FolderRow> rename(String id, String name) {
    return _db.transaction(() async {
      final String trimmed = name.trim();
      if (trimmed.isEmpty) {
        throw ArgumentError.value(
          name,
          'name',
          uiText('Klasör adı boş olamaz.'),
        );
      }
      final FolderRow? existing = await getById(id);
      if (existing == null) throw StateError(uiText('Klasör bulunamadı.'));
      final String unique = await _uniqueName(
        trimmed,
        parentId: existing.parentId,
        excludeId: id,
      );
      final int now = _nowMs();
      await (_db.update(
        _db.folders,
      )..where((Folders f) => f.id.equals(id))).write(
        FoldersCompanion(
          name: Value<String>(unique),
          nameFolded: Value<String>(foldTurkish(unique)),
          updatedAt: Value<int>(now),
        ),
      );
      return (await getById(id))!;
    });
  }

  /// #10 — Klasörü taşır; kendine/alt ağacına taşımayı reddeder.
  Future<FolderRow> move(String id, String? newParentId) {
    return _db.transaction(() async {
      final FolderRow? existing = await getById(id);
      if (existing == null) throw StateError(uiText('Klasör bulunamadı.'));
      if (newParentId == id) {
        throw StateError(uiText('Klasör kendi içine taşınamaz.'));
      }
      if (newParentId != null) {
        if (!await _isActive(newParentId)) {
          throw StateError(uiText('Hedef klasör bulunamadı.'));
        }
        final Set<String> seen = <String>{};
        String? cursor = newParentId;
        while (cursor != null && seen.add(cursor)) {
          if (cursor == id) {
            throw StateError(uiText('Klasör kendi alt klasörüne taşınamaz.'));
          }
          cursor = (await getById(cursor))?.parentId;
        }
      }
      final int now = _nowMs();
      await (_db.update(
        _db.folders,
      )..where((Folders f) => f.id.equals(id))).write(
        FoldersCompanion(
          parentId: Value<String?>(newParentId),
          updatedAt: Value<int>(now),
        ),
      );
      return (await getById(id))!;
    });
  }

  /// #11 — Klasör yıldızı.
  Future<void> setFavorite(String id, bool value) async {
    await (_db.update(_db.folders)
          ..where((Folders f) => f.id.equals(id) & f.deletedAt.isNull()))
        .write(FoldersCompanion(isFavorite: Value<int>(value ? 1 : 0)));
  }

  Future<List<String>> _subtreeDocumentIds(String folderId) async {
    final List<QueryRow> rows = await _db
        .customSelect(
          '''
WITH RECURSIVE tree(id) AS (
  SELECT id FROM folders WHERE id = ?
  UNION ALL
  SELECT f.id FROM folders f JOIN tree t ON f.parent_id = t.id
)
SELECT d.id AS document_id
FROM documents d
JOIN tree t ON t.id = d.folder_id
''',
          variables: <Variable<Object>>[Variable<String>(folderId)],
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

  /// #12 — Klasörü çöpe atar; alt ağaç görünümlerden düşer.
  Future<void> trash(String id) {
    return _db.transaction(() async {
      final FolderRow? existing = await getById(id);
      if (existing == null || existing.deletedAt != null) return;
      final int now = _nowMs();
      await (_db.update(_db.folders)..where((Folders f) => f.id.equals(id)))
          .write(FoldersCompanion(deletedAt: Value<int?>(now)));
      final List<String> docIds = await _subtreeDocumentIds(id);
      await closeOpenTabsForDocuments(_db, docIds);
      final AppSettingsRow? settings = await (_db.select(
        _db.appSettings,
      )..where((AppSettings s) => s.id.equals(1))).getSingleOrNull();
      if (settings != null &&
          settings.lastOpenedDocumentId != null &&
          docIds.contains(settings.lastOpenedDocumentId)) {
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

  /// #12 — Klasörü çöpten geri alır; içeriği kendiliğinden görünür olur.
  Future<void> restore(String id) async {
    await (_db.update(_db.folders)
          ..where((Folders f) => f.id.equals(id) & f.deletedAt.isNotNull()))
        .write(const FoldersCompanion(deletedAt: Value<int?>(null)));
  }

  /// #12 — Klasörü alt ağacıyla kalıcı olarak siler.
  Future<void> purge(String id) {
    return _db.transaction(() async {
      final FolderRow? existing = await getById(id);
      if (existing == null) return;
      final List<String> docIds = await _subtreeDocumentIds(id);
      await closeOpenTabsForDocuments(_db, docIds);
      await (_db.delete(
        _db.folders,
      )..where((Folders f) => f.id.equals(id))).go();
    });
  }
}
