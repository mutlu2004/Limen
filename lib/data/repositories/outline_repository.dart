import 'package:x_notebook/core/ui_text.dart';
import 'package:drift/drift.dart';

import '../../core/ids/id_generator.dart';
import '../database/app_database.dart';

/// #31 — Ana hat girişleri (`outline_entries`): listele, ekle, kaldır, sırala.
///
/// Bir sayfa aynı belgenin anahattında en fazla bir kez yer alır (şema UNIQUE).
class OutlineRepository {
  OutlineRepository(this._db, {IdGenerator? ids, int Function()? clock})
    : _ids = ids ?? UuidV7Generator(),
      _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final IdGenerator _ids;
  final int Function() _clock;

  int _nowMs() => _clock();

  Stream<List<OutlineEntryRow>> watchOutline(String documentId) {
    return (_db.select(_db.outlineEntries)
          ..where((OutlineEntries e) => e.documentId.equals(documentId))
          ..orderBy(<OrderingTerm Function(OutlineEntries)>[
            (OutlineEntries e) => OrderingTerm.asc(e.position),
            (OutlineEntries e) => OrderingTerm.asc(e.createdAt),
            (OutlineEntries e) => OrderingTerm.asc(e.id),
          ]))
        .watch();
  }

  Future<List<OutlineEntryRow>> list(String documentId) {
    return (_db.select(_db.outlineEntries)
          ..where((OutlineEntries e) => e.documentId.equals(documentId))
          ..orderBy(<OrderingTerm Function(OutlineEntries)>[
            (OutlineEntries e) => OrderingTerm.asc(e.position),
            (OutlineEntries e) => OrderingTerm.asc(e.createdAt),
            (OutlineEntries e) => OrderingTerm.asc(e.id),
          ]))
        .get();
  }

  Future<OutlineEntryRow?> getByPage(String pageId) {
    return (_db.select(
      _db.outlineEntries,
    )..where((OutlineEntries e) => e.pageId.equals(pageId))).getSingleOrNull();
  }

  /// Sayfayı anahata ekler. Sayfa zaten anahatta ise mevcut girişi döndürür
  /// (başlık verilmişse günceller).
  Future<OutlineEntryRow> add(String pageId, {String? headingText}) {
    return _db.transaction(() async {
      final PageRow? page = await (_db.select(
        _db.pages,
      )..where((Pages p) => p.id.equals(pageId))).getSingleOrNull();
      if (page == null) throw StateError(uiText('Sayfa bulunamadı.'));

      final OutlineEntryRow? existing =
          await (_db.select(_db.outlineEntries)
                ..where((OutlineEntries e) => e.pageId.equals(pageId)))
              .getSingleOrNull();
      final int now = _nowMs();
      final String heading = (headingText ?? '').trim();
      if (existing != null) {
        if (headingText != null && heading != existing.headingText) {
          await (_db.update(
            _db.outlineEntries,
          )..where((OutlineEntries e) => e.id.equals(existing.id))).write(
            OutlineEntriesCompanion(
              headingText: Value<String>(heading),
              updatedAt: Value<int>(now),
            ),
          );
          return await (_db.select(
            _db.outlineEntries,
          )..where((OutlineEntries e) => e.id.equals(existing.id))).getSingle();
        }
        return existing;
      }

      final List<OutlineEntryRow> entries = await list(page.documentId);
      final int nextPosition = entries.isEmpty
          ? 0
          : entries
                    .map((OutlineEntryRow e) => e.position)
                    .reduce((int a, int b) => a > b ? a : b) +
                1;
      final String id = _ids.next();
      await _db
          .into(_db.outlineEntries)
          .insert(
            OutlineEntriesCompanion.insert(
              id: id,
              documentId: page.documentId,
              pageId: pageId,
              headingText: Value<String>(heading),
              position: nextPosition,
              createdAt: Value<int>(now),
              updatedAt: Value<int>(now),
            ),
          );
      return await (_db.select(
        _db.outlineEntries,
      )..where((OutlineEntries e) => e.id.equals(id))).getSingle();
    });
  }

  Future<OutlineEntryRow?> setHeading(String id, String headingText) async {
    final int now = _nowMs();
    await (_db.update(
      _db.outlineEntries,
    )..where((OutlineEntries e) => e.id.equals(id))).write(
      OutlineEntriesCompanion(
        headingText: Value<String>(headingText.trim()),
        updatedAt: Value<int>(now),
      ),
    );
    return (_db.select(
      _db.outlineEntries,
    )..where((OutlineEntries e) => e.id.equals(id))).getSingleOrNull();
  }

  /// Girişi kaldırır (sayfa silinince zaten cascade ile gider).
  Future<void> remove(String id) async {
    await (_db.delete(
      _db.outlineEntries,
    )..where((OutlineEntries e) => e.id.equals(id))).go();
  }

  Future<void> removeByPage(String pageId) async {
    await (_db.delete(
      _db.outlineEntries,
    )..where((OutlineEntries e) => e.pageId.equals(pageId))).go();
  }

  /// Girişleri verilen sıraya göre yoğun `position` değerleriyle yeniden yazar.
  /// Listede olmayan girişler mevcut sıralarıyla sona eklenir.
  Future<void> reorder(List<String> orderedIds) {
    return _db.transaction(() async {
      if (orderedIds.isEmpty) return;
      final OutlineEntryRow? first =
          await (_db.select(_db.outlineEntries)
                ..where((OutlineEntries e) => e.id.equals(orderedIds.first)))
              .getSingleOrNull();
      if (first == null) return;
      final List<OutlineEntryRow> all = await list(first.documentId);
      final List<String> ordered = <String>[
        ...orderedIds.where(
          (String id) => all.any((OutlineEntryRow e) => e.id == id),
        ),
        ...all
            .map((OutlineEntryRow e) => e.id)
            .where((String id) => !orderedIds.contains(id)),
      ];
      final int now = _nowMs();
      for (int i = 0; i < ordered.length; i++) {
        final OutlineEntryRow entry = all.firstWhere(
          (OutlineEntryRow e) => e.id == ordered[i],
        );
        if (entry.position != i) {
          await (_db.update(
            _db.outlineEntries,
          )..where((OutlineEntries e) => e.id.equals(entry.id))).write(
            OutlineEntriesCompanion(
              position: Value<int>(i),
              updatedAt: Value<int>(now),
            ),
          );
        }
      }
    });
  }
}
