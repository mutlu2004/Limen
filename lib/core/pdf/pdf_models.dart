/// PDF içe aktarma, arka plan çizimi ve bağlantılar için motor-bağımsız modeller.
library;

import 'dart:typed_data';

/// PDF'teki tek bir sayfanın içe aktarma sırasında okunan özeti.
class PdfPageSpec {
  const PdfPageSpec({
    required this.pageIndex,
    required this.width,
    required this.height,
    this.text = '',
  });

  /// 0 tabanlı sayfa sırası (`pages.pdf_page_index`).
  final int pageIndex;

  /// Görüntülenen (varsa PDF rotasyonu uygulanmış) sayfa genişliği, pt.
  final double width;

  /// Görüntülenen sayfa yüksekliği, pt.
  final double height;

  /// Metin katmanı; taranmış sayfalarda boş olabilir.
  final String text;
}

/// [PdfEngine.inspect] sonucu.
class PdfInspection {
  const PdfInspection({required this.pages});

  final List<PdfPageSpec> pages;
}

/// Sayfa üzerindeki bağlantı dikdörtgeni; sol-üst köşeye göre 0..1 normalize.
class PdfLinkRect {
  const PdfLinkRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;
}

/// Dış URL veya PDF içi sayfa hedefi taşıyan bağlantı.
class PdfLinkInfo {
  const PdfLinkInfo({
    this.url,
    this.destinationPageIndex,
    required this.rects,
  });

  final String? url;

  /// PDF içi hedef sayfa; 0 tabanlı.
  final int? destinationPageIndex;
  final List<PdfLinkRect> rects;

  bool get hasTarget =>
      (url != null && url!.isNotEmpty) || destinationPageIndex != null;
}

/// PDF sayfasının piksel çıktısı (RGBA8888, satır sırası yukarıdan aşağıya).
class PdfRaster {
  const PdfRaster({
    required this.width,
    required this.height,
    required this.rgba,
  });

  final int width;
  final int height;
  final Uint8List rgba;
}
