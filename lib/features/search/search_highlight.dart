import '../../data/models/search_models.dart';

/// S13 sonuçtan sayfaya atlayınca tuvalde gösterilen geçici arama vurgusu.
///
/// `typed` sonuçlarında eşleşen metin kutusu/yapışkan notların kimlikleri
/// [objectIds] içinde tutulur ve tuval kaplaması bu nesneleri çerçeveler.
/// PDF/OCR gibi nesne konumu olmayan kaynaklarda `objectIds` boştur; tuval
/// üstünde kaynak etiketli bir eşleşme şeridi gösterilir.
class SearchCanvasHighlight {
  const SearchCanvasHighlight({
    required this.pageId,
    required this.sourceLabel,
    required this.pageNumber,
    required this.excerpt,
    this.objectIds = const <String>{},
  });

  factory SearchCanvasHighlight.fromHit(
    SearchHit hit, {
    Set<String> objectIds = const <String>{},
  }) {
    return SearchCanvasHighlight(
      pageId: hit.pageId,
      sourceLabel: hit.sourceLabel,
      pageNumber: hit.pageNumber,
      excerpt: hit.snippetText,
      objectIds: Set<String>.unmodifiable(objectIds),
    );
  }

  final String pageId;
  final String sourceLabel;
  final int pageNumber;
  final String excerpt;
  final Set<String> objectIds;

  bool get highlightsObjects => objectIds.isNotEmpty;

  /// Özet şeridinde gösterilen kısa alıntı (tek satır).
  String get shortExcerpt {
    final String normalized = excerpt.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= 64) return normalized;
    return '${normalized.substring(0, 63)}…';
  }
}
