/// Türkçe metin yardımcıları.
///
/// SQLite'ın `lower()` fonksiyonu yalnızca ASCII'yi katlar; başlık ve ad
/// aramalarında `ı/i` ve `İ/I` eşlemesi için uygulama tarafında katlama yapılır.
library;

/// Metni Türkçe kurallarına göre küçük harfe indirger.
///
/// `İ` → `i`, `I` → `ı`; kalan karakterler `toLowerCase()` ile çevrilir.
String foldTurkish(String input) {
  final StringBuffer buffer = StringBuffer();
  for (final int rune in input.runes) {
    if (rune == 0x0130) {
      buffer.write('i'); // İ
    } else if (rune == 0x0049) {
      buffer.write('ı'); // I
    } else {
      buffer.write(String.fromCharCode(rune).toLowerCase());
    }
  }
  return buffer.toString();
}

const String _turkishAlphabet = '0123456789abcçdefgğhıijklmnoöprsştuüvyz';
final List<int> _turkishAlphabetRunes = _turkishAlphabet.runes.toList(
  growable: false,
);

/// Tr-küçük harfe katlanmış metinleri Türk alfabesine göre karşılaştırır.
///
/// SQLite'ın ikili sıralaması `ç/ğ/ı/ö/ş/ü` harflerini `z`'den sonraya atar;
/// "Ad" sıralaması için uygulama tarafında bu karşılaştırıcı kullanılır.
int compareTurkishFold(String a, String b) {
  final List<int> left = foldTurkish(a).runes.toList(growable: false);
  final List<int> right = foldTurkish(b).runes.toList(growable: false);
  final int length = left.length < right.length ? left.length : right.length;
  for (int i = 0; i < length; i++) {
    final int ra = _turkishRank(left[i]);
    final int rb = _turkishRank(right[i]);
    if (ra != rb) return ra.compareTo(rb);
  }
  return left.length.compareTo(right.length);
}

int _turkishRank(int rune) {
  final int index = _turkishAlphabetRunes.indexOf(rune);
  return index >= 0 ? index : 1000 + rune;
}

/// Metni Türkçe kurallarına göre büyük harfe çevirir (`i` → `İ`, `ı` → `I`).
String upperTurkish(String input) {
  final StringBuffer buffer = StringBuffer();
  for (final int rune in input.runes) {
    if (rune == 0x0069) {
      buffer.write('İ'); // i
    } else if (rune == 0x0131) {
      buffer.write('I'); // ı
    } else {
      buffer.write(String.fromCharCode(rune).toUpperCase());
    }
  }
  return buffer.toString();
}
