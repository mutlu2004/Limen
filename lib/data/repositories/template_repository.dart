import '../database/app_database.dart';

/// #5 — 18 tohum şablonu kategori sırasına göre izler.
class TemplateRepository {
  TemplateRepository(this._db);

  final AppDatabase _db;

  static const Map<String, int> _categoryOrder = <String, int>{
    'temel': 0,
    'yazim': 1,
    'planlayici': 2,
    'muzik': 3,
  };

  Stream<List<TemplateRow>> watchCatalog() {
    return _db.select(_db.templates).watch().map((List<TemplateRow> rows) {
      final List<TemplateRow> sorted = List<TemplateRow>.of(rows);
      sorted.sort((TemplateRow a, TemplateRow b) {
        final int c = (_categoryOrder[a.category] ?? 99).compareTo(
          _categoryOrder[b.category] ?? 99,
        );
        if (c != 0) return c;
        return a.sortOrder.compareTo(b.sortOrder);
      });
      return List<TemplateRow>.unmodifiable(sorted);
    });
  }

  Future<TemplateRow?> getById(String id) {
    return (_db.select(
      _db.templates,
    )..where((Templates t) => t.id.equals(id))).getSingleOrNull();
  }
}
