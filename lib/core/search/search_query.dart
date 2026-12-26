/// Belge içi arama sorgusu yardımcıları (FTS5 `page_search`, S13).
///
/// Kullanıcının yazdığı serbest metin FTS5 operatörlerinden arındırılır:
/// noktalama işaretleri ayırıcıdır, her terim önek (`*`) olarak aranır.
/// `unicode61 remove_diacritics 2` Türkçe `ç ğ ö ş ü` harflerini katlar ama
/// `ı/i` ayrımını korur; bu yüzden her terim için `i/ı` varyantları üretilir
/// ve sorgu `(varyant* OR ...)` grupları hâlinde birleştirilir.
library;

import '../text/turkish.dart';

/// Tek bir arama teriminin FTS5 sorgusuna dönüştürülmüş hali.
class CompiledSearchQuery {
  const CompiledSearchQuery({required this.ftsQuery, required this.tokens});

  /// FTS5 `MATCH` ifadesi; boş sorguda boş dizedir.
  final String ftsQuery;

  /// Tr-küçük harfe indirgenmiş kullanıcı terimleri (vurgulama için).
  final List<String> tokens;

  bool get isEmpty => ftsQuery.isEmpty;
}

/// Kullanıcı metnini güvenli FTS5 önek sorgusuna çevirir.
CompiledSearchQuery compileSearchQuery(String raw) {
  final List<String> tokens = tokenizeSearchText(raw);
  if (tokens.isEmpty) {
    return const CompiledSearchQuery(ftsQuery: '', tokens: <String>[]);
  }
  final List<String> groups = <String>[
    for (final String token in tokens) _ftsGroupFor(token),
  ];
  return CompiledSearchQuery(
    ftsQuery: groups.join(' AND '),
    tokens: List<String>.unmodifiable(tokens),
  );
}

/// Serbest metni tr-küçük harfe indirip harf/rakam dizilerine böler.
List<String> tokenizeSearchText(String raw) {
  final String folded = foldTurkish(raw);
  final List<String> tokens = <String>[];
  final StringBuffer current = StringBuffer();
  for (final int rune in folded.runes) {
    if (_isTokenRune(rune)) {
      current.writeCharCode(rune);
    } else if (current.isNotEmpty) {
      tokens.add(current.toString());
      current.clear();
    }
  }
  if (current.isNotEmpty) tokens.add(current.toString());
  return tokens;
}

/// İ/ı duyarsız, diyakritikleri atılmış karşılaştırma biçimi.
///
/// `page_search` FTS5 eşleşmesi için değil, sayfadaki metin/yapışkan not
/// nesnelerinden hangilerinin sonuçla eşleştiğini bulmak (tuval vurgusu)
/// ve sorgu önerilerini karşılaştırmak için kullanılır.
String foldSearchText(String input) {
  final String folded = foldTurkish(input);
  final StringBuffer buffer = StringBuffer();
  for (final int rune in folded.runes) {
    buffer.write(_searchFoldTable[rune] ?? String.fromCharCode(rune));
  }
  return buffer.toString();
}

/// Metin, tr-küçük harf ve `ı/i` duyarsız olarak tüm terimleri içeriyor mu?
bool matchesSearchTokens(String content, List<String> tokens) {
  if (tokens.isEmpty) return false;
  final String haystack = foldSearchText(content);
  for (final String token in tokens) {
    final String needle = foldSearchText(token);
    if (needle.isEmpty || !haystack.contains(needle)) return false;
  }
  return true;
}

const Map<int, String> _searchFoldTable = <int, String>{
  0x00E7: 'c', // ç
  0x011F: 'g', // ğ
  0x0131: 'i', // ı
  0x00F6: 'o', // ö
  0x015F: 's', // ş
  0x00FC: 'u', // ü
  0x00E2: 'a', // â
  0x00EE: 'i', // î
  0x00FB: 'u', // û
};

bool _isTokenRune(int rune) {
  if (rune >= 0x30 && rune <= 0x39) return true;
  final String char = String.fromCharCode(rune);
  return char.toLowerCase() != char.toUpperCase();
}

String _ftsGroupFor(String token) {
  final List<String> variants = _iVariants(token);
  if (variants.length == 1) return '${variants.single}*';
  return '(${variants.map((String variant) => '$variant*').join(' OR ')})';
}

List<String> _iVariants(String token) {
  final List<int> runes = token.runes.toList(growable: false);
  List<List<int>> variants = <List<int>>[runes];
  for (int i = 0; i < runes.length; i++) {
    final int rune = runes[i];
    if (rune != 0x69 && rune != 0x0131) continue;
    final int flipped = rune == 0x69 ? 0x0131 : 0x69;
    final List<List<int>> next = <List<int>>[];
    for (final List<int> variant in variants) {
      next.add(variant);
      final List<int> alternative = List<int>.of(variant);
      alternative[i] = flipped;
      next.add(alternative);
    }
    variants = next;
    if (variants.length >= 16) break;
  }
  final List<String> result = <String>[];
  final Set<String> seen = <String>{};
  for (final List<int> variant in variants) {
    final String value = String.fromCharCodes(variant);
    if (seen.add(value)) result.add(value);
  }
  return result;
}
