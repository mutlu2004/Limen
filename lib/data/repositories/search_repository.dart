import 'package:drift/drift.dart';

import '../../core/search/search_query.dart';
import '../database/app_database.dart';
import '../models/search_models.dart';

/// #32 — Belge içi arama: `page_search` FTS5 tablosu üzerinde yazılan metin,
/// PDF metni ve (S1'de doldurulacak) OCR satırlarını arar.
///
/// Sorgu metni [compileSearchQuery] ile güvenli önek ifadesine çevrilir;
/// sonuç snippet'i FTS5'in `snippet()` işleviyle eşleşme vurgulu parçalara
/// ayrılır. `page_search` sanal tablo olduğu için stream'ler `pages` ve
/// `page_objects` tablolarına bağlanır: metin yazımı/sayfa değişimi Drift'in
/// tablo güncelleme sinyaliyle yeni sonuçları yayınlar.
class SearchRepository {
  SearchRepository(this._db);

  final AppDatabase _db;

  static const String _snippetStart = '\u0001';
  static const String _snippetEnd = '\u0002';

  /// #32 — Belgede arama; sayfa sırasına göre sonuçları döndürür.
  Future<List<SearchHit>> searchInDocument(
    String documentId,
    String query, {
    SearchSourceFilter filter = SearchSourceFilter.all,
  }) async {
    final CompiledSearchQuery compiled = compileSearchQuery(query);
    if (compiled.isEmpty) return const <SearchHit>[];
    final List<QueryRow> rows = await _selectHits(
      documentId,
      compiled.ftsQuery,
      filter,
    ).get();
    return rows.map(_mapHit).toList(growable: false);
  }

  /// #32 — Canlı arama: sayfa metni/PDF içeriği değiştikçe yeniden yayınlar.
  Stream<List<SearchHit>> watchSearchInDocument(
    String documentId,
    String query, {
    SearchSourceFilter filter = SearchSourceFilter.all,
  }) {
    final CompiledSearchQuery compiled = compileSearchQuery(query);
    if (compiled.isEmpty) {
      return Stream<List<SearchHit>>.value(const <SearchHit>[]);
    }
    return _selectHits(documentId, compiled.ftsQuery, filter)
        .watch()
        .map(
          (List<QueryRow> rows) =>
              rows.map(_mapHit).toList(growable: false),
        );
  }

  /// Belgenin indeks durumu: mürekkep içeren ve OCR bekleyen sayfalar dâhil.
  Stream<SearchIndexStatus> watchIndexStatus(String documentId) {
    final Selectable<QueryRow> statement = _db.customSelect(
      '''
SELECT
  (SELECT COUNT(*) FROM pages p
    WHERE p.document_id = ? AND p.ocr_state = 'pending'
      AND EXISTS (
        SELECT 1 FROM page_objects o
        WHERE o.page_id = p.id AND o.kind = 'stroke'
      )) AS pending_ocr,
  (SELECT COUNT(DISTINCT s.page_id) FROM page_search s
    JOIN pages p2 ON p2.id = s.page_id
    WHERE p2.document_id = ? AND s.source = 'typed') AS typed_pages,
  (SELECT COUNT(DISTINCT s.page_id) FROM page_search s
    JOIN pages p2 ON p2.id = s.page_id
    WHERE p2.document_id = ? AND s.source = 'pdf') AS pdf_pages,
  (SELECT COUNT(DISTINCT s.page_id) FROM page_search s
    JOIN pages p2 ON p2.id = s.page_id
    WHERE p2.document_id = ? AND s.source = 'ocr') AS ocr_pages
''',
      variables: <Variable<Object>>[
        Variable<String>(documentId),
        Variable<String>(documentId),
        Variable<String>(documentId),
        Variable<String>(documentId),
      ],
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
        _db.pages,
        _db.pageObjects,
      },
    );
    return statement.watch().map((List<QueryRow> rows) {
      if (rows.isEmpty) return const SearchIndexStatus();
      final QueryRow row = rows.first;
      return SearchIndexStatus(
        pendingOcrPages: row.read<int>('pending_ocr'),
        indexedTypedPages: row.read<int>('typed_pages'),
        indexedPdfPages: row.read<int>('pdf_pages'),
        indexedOcrPages: row.read<int>('ocr_pages'),
      );
    });
  }

  /// Anlık indeks durumu (ilk kare ve testler için).
  Future<SearchIndexStatus> getIndexStatus(String documentId) async {
    return watchIndexStatus(documentId).first;
  }

  Selectable<QueryRow> _selectHits(
    String documentId,
    String ftsQuery,
    SearchSourceFilter filter,
  ) {
    final String? source = filter.source;
    final String sourceClause = source == null
        ? ''
        : '  AND page_search.source = ?\n';
    final List<Variable<Object>> variables = <Variable<Object>>[
      const Variable<String>(_snippetStart),
      const Variable<String>(_snippetEnd),
      Variable<String>(ftsQuery),
      Variable<String>(documentId),
      if (source != null) Variable<String>(source),
    ];
    return _db.customSelect(
      '''
SELECT page_search.page_id AS page_id,
       page_search.source AS source,
       p.position AS page_position,
       snippet(page_search, 3, ?, ?, '…', 16) AS snippet_text,
       bm25(page_search) AS score
FROM page_search
JOIN pages p ON p.id = page_search.page_id
WHERE page_search MATCH ?
  AND page_search.document_id = ?
${sourceClause}ORDER BY p.position ASC,
         CASE page_search.source
           WHEN 'typed' THEN 0
           WHEN 'pdf' THEN 1
           ELSE 2
         END ASC,
         score ASC
''',
      variables: variables,
      readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
        _db.pages,
        _db.pageObjects,
      },
    );
  }

  SearchHit _mapHit(QueryRow row) {
    final String rawSnippet = row.readNullable<String>('snippet_text') ?? '';
    return SearchHit(
      pageId: row.read<String>('page_id'),
      pagePosition: row.read<int>('page_position'),
      source: row.read<String>('source'),
      parts: _parseSnippet(rawSnippet),
      score: row.read<double>('score'),
    );
  }

  /// `snippet()` çıktısını (`\u0001eşleşme\u0002`) vurgulu parçalara böler.
  static List<SearchTextPart> _parseSnippet(String raw) {
    final List<SearchTextPart> parts = <SearchTextPart>[];
    final StringBuffer buffer = StringBuffer();
    bool matched = false;

    void flush() {
      if (buffer.isEmpty) return;
      parts.add(SearchTextPart(text: buffer.toString(), matched: matched));
      buffer.clear();
    }

    for (final int rune in raw.runes) {
      if (rune == 0x0001) {
        flush();
        matched = true;
      } else if (rune == 0x0002) {
        flush();
        matched = false;
      } else {
        buffer.writeCharCode(rune);
      }
    }
    flush();
    if (parts.isEmpty) {
      parts.add(SearchTextPart(text: raw, matched: false));
    }
    return List<SearchTextPart>.unmodifiable(parts);
  }
}
