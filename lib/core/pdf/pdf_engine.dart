/// PDF okuma/rasterleştirme/bağlantı motoru soyutlaması.
///
/// Üretimde `pdfrx` (PDFium) ile gerçeklenir; testler sahte motor enjekte eder.
library;

import 'dart:typed_data';

import 'pdf_models.dart';

abstract class PdfEngine {
  /// Sayfa sayısı, boyutları ve metin katmanını okur.
  ///
  /// Bozuk/şifreli/beklenmeyen dosyada hata fırlatır.
  Future<PdfInspection> inspect(Uint8List bytes, {String? sourceName});

  /// [pageIndex] sayfasını [scale] katında rasterleştirir.
  Future<PdfRaster?> renderPage(
    Uint8List bytes,
    int pageIndex, {
    double scale = 1.5,
    String? sourceName,
  });

  /// Sayfanın bağlantılarını sol-üst köşe normalize dikdörtgenlerle döndürür.
  Future<List<PdfLinkInfo>> loadLinks(
    Uint8List bytes,
    int pageIndex, {
    String? sourceName,
  });
}
