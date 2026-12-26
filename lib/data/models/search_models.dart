/// Belge içi arama (S13) sonuç modelleri.
library;

import 'package:x_notebook/core/ui_text.dart';

/// S13 kaynak filtresi ("Tüm Sonuçlar" varsayılanı).
enum SearchSourceFilter { all, typed, pdf, ocr }

extension SearchSourceFilterX on SearchSourceFilter {
  /// Filtre düğmesinde ve menü satırında görünen etiket.
  String get label => switch (this) {
    SearchSourceFilter.all => uiText('Tüm Sonuçlar'),
    SearchSourceFilter.typed => uiText('Yazılan metin'),
    SearchSourceFilter.pdf => uiText('PDF metni'),
    SearchSourceFilter.ocr => uiText('El yazısı'),
  };

  /// `page_search.source` değeri; `all` için null.
  String? get source => switch (this) {
    SearchSourceFilter.all => null,
    SearchSourceFilter.typed => 'typed',
    SearchSourceFilter.pdf => 'pdf',
    SearchSourceFilter.ocr => 'ocr',
  };

  static SearchSourceFilter fromSource(String source) {
    switch (source) {
      case 'typed':
        return SearchSourceFilter.typed;
      case 'pdf':
        return SearchSourceFilter.pdf;
      case 'ocr':
        return SearchSourceFilter.ocr;
      default:
        return SearchSourceFilter.all;
    }
  }
}

/// Sorgu + kaynak filtresi (provider ailesi anahtarı).
class DocumentSearchQuery {
  const DocumentSearchQuery({
    required this.documentId,
    required this.query,
    this.filter = SearchSourceFilter.all,
  });

  final String documentId;
  final String query;
  final SearchSourceFilter filter;

  @override
  bool operator ==(Object other) =>
      other is DocumentSearchQuery &&
      other.documentId == documentId &&
      other.query == query &&
      other.filter == filter;

  @override
  int get hashCode => Object.hash(documentId, query, filter);
}

/// Snippet içindeki düz metin ya da FTS5 eşleşmesi.
class SearchTextPart {
  const SearchTextPart({required this.text, required this.matched});

  final String text;
  final bool matched;
}

/// Tek bir `page_search` satırından gelen sonuç (sayfa başına kaynak başına bir).
class SearchHit {
  const SearchHit({
    required this.pageId,
    required this.pagePosition,
    required this.source,
    required this.parts,
    required this.score,
  });

  final String pageId;

  /// Sayfanın belge içindeki sıfır tabanlı konumu.
  final int pagePosition;

  /// `typed`, `pdf` veya `ocr`.
  final String source;
  final List<SearchTextPart> parts;
  final double score;

  /// Kullanıcıya gösterilen 1 tabanlı sayfa numarası.
  int get pageNumber => pagePosition + 1;

  String get sourceLabel => switch (source) {
    'typed' => uiText('Yazılan metin'),
    'pdf' => uiText('PDF metni'),
    'ocr' => uiText('El yazısı'),
    _ => source,
  };

  /// Vurgu işaretlerinden arındırılmış snippet metni.
  String get snippetText =>
      parts.map((SearchTextPart part) => part.text).join();
}

/// Belgenin arama indeksi durumu (OCR kuyruğunda bekleyen mürekkepli sayfalar).
class SearchIndexStatus {
  const SearchIndexStatus({
    this.pendingOcrPages = 0,
    this.indexedTypedPages = 0,
    this.indexedPdfPages = 0,
    this.indexedOcrPages = 0,
  });

  final int pendingOcrPages;
  final int indexedTypedPages;
  final int indexedPdfPages;
  final int indexedOcrPages;

  bool get hasPendingOcr => pendingOcrPages > 0;

  int get indexedSourceCount =>
      (indexedTypedPages > 0 ? 1 : 0) +
      (indexedPdfPages > 0 ? 1 : 0) +
      (indexedOcrPages > 0 ? 1 : 0);

  @override
  bool operator ==(Object other) =>
      other is SearchIndexStatus &&
      other.pendingOcrPages == pendingOcrPages &&
      other.indexedTypedPages == indexedTypedPages &&
      other.indexedPdfPages == indexedPdfPages &&
      other.indexedOcrPages == indexedOcrPages;

  @override
  int get hashCode => Object.hash(
    pendingOcrPages,
    indexedTypedPages,
    indexedPdfPages,
    indexedOcrPages,
  );
}
