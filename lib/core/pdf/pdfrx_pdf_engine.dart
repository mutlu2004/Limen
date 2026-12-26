import 'dart:typed_data';
import 'dart:ui' show PixelFormat, Rect, Size;

import 'package:crypto/crypto.dart';
import 'package:pdfrx/pdfrx.dart';

import 'pdf_engine.dart';
import 'pdf_models.dart';

/// Cihaz içi PDFium (`pdfrx`) tabanlı motor. Ağ kullanmaz.
class PdfrxPdfEngine implements PdfEngine {
  PdfrxPdfEngine({this.maxCachedDocuments = 4});

  final int maxCachedDocuments;
  final Map<String, PdfDocument> _documents = <String, PdfDocument>{};

  String _keyFor(Uint8List bytes, String? sourceName) {
    if (sourceName != null && sourceName.isNotEmpty) return sourceName;
    return sha256.convert(bytes).toString();
  }

  Future<PdfDocument> _documentFor(Uint8List bytes, String? sourceName) async {
    final String key = _keyFor(bytes, sourceName);
    return _cached(key, () => PdfDocument.openData(bytes, sourceName: key));
  }

  Future<PdfDocument> _file(String path) =>
      _cached(path, () => PdfDocument.openFile(path));

  Future<PdfDocument> _cached(
    String key,
    Future<PdfDocument> Function() open,
  ) async {
    final cached = _documents.remove(key);
    if (cached != null) {
      _documents[key] = cached;
      return cached;
    }
    final opened = await open();
    _documents[key] = opened;
    while (_documents.length > maxCachedDocuments) {
      final String oldestKey = _documents.keys.first;
      final PdfDocument? oldest = _documents.remove(oldestKey);
      try {
        await oldest?.dispose();
      } catch (_) {
        // Önbellekten düşen belge kapanamazsa yeni belge yine kullanılabilir.
      }
    }
    return opened;
  }

  @override
  Future<PdfInspection> inspect(Uint8List bytes, {String? sourceName}) async {
    return _inspect(await _documentFor(bytes, sourceName));
  }

  Future<PdfInspection> inspectFile(String path, int maxPages) async {
    final document = await PdfDocument.openFile(path);
    try {
      return await _inspect(
        document,
        extractText: document.pages.length <= maxPages,
      );
    } finally {
      await document.dispose();
    }
  }

  Future<PdfInspection> _inspect(
    PdfDocument document, {
    bool extractText = true,
  }) async {
    final List<PdfPageSpec> pages = <PdfPageSpec>[];
    for (final PdfPage page in document.pages) {
      String text = '';
      try {
        if (extractText) text = (await page.loadText()).fullText.trim();
      } catch (_) {
        // Metin katmanı okunamayan sayfa yine görüntülenebilir.
      }
      pages.add(
        PdfPageSpec(
          pageIndex: page.pageNumber - 1,
          width: page.width,
          height: page.height,
          text: text,
        ),
      );
    }
    return PdfInspection(pages: pages);
  }

  @override
  Future<PdfRaster?> renderPage(
    Uint8List bytes,
    int pageIndex, {
    double scale = 1.5,
    String? sourceName,
  }) async {
    return _render(await _documentFor(bytes, sourceName), pageIndex, scale);
  }

  Future<PdfRaster?> renderFile(
    String path,
    int pageIndex,
    double scale,
  ) async => _render(await _file(path), pageIndex, scale);

  Future<PdfRaster?> _render(
    PdfDocument document,
    int pageIndex,
    double scale,
  ) async {
    if (pageIndex < 0 || pageIndex >= document.pages.length) return null;
    final PdfPage page = document.pages[pageIndex];
    final double targetWidth = (page.width * scale).clamp(1.0, 4096.0);
    final double targetHeight = (page.height * scale).clamp(1.0, 4096.0);
    final PdfImage? rendered = await page.render(
      fullWidth: targetWidth,
      fullHeight: targetHeight,
    );
    if (rendered == null) return null;
    try {
      final Uint8List source = rendered.pixels;
      final Uint8List rgba;
      if (rendered.format == PixelFormat.rgba8888) {
        rgba = Uint8List.fromList(source);
      } else {
        rgba = Uint8List(source.length);
        for (int i = 0; i + 3 < source.length; i += 4) {
          rgba[i] = source[i + 2];
          rgba[i + 1] = source[i + 1];
          rgba[i + 2] = source[i];
          rgba[i + 3] = source[i + 3];
        }
      }
      return PdfRaster(
        width: rendered.width,
        height: rendered.height,
        rgba: rgba,
      );
    } finally {
      rendered.dispose();
    }
  }

  @override
  Future<List<PdfLinkInfo>> loadLinks(
    Uint8List bytes,
    int pageIndex, {
    String? sourceName,
  }) async {
    return _links(await _documentFor(bytes, sourceName), pageIndex);
  }

  Future<List<PdfLinkInfo>> linksFile(String path, int pageIndex) async =>
      _links(await _file(path), pageIndex);

  Future<List<PdfLinkInfo>> _links(PdfDocument document, int pageIndex) async {
    if (pageIndex < 0 || pageIndex >= document.pages.length) {
      return const <PdfLinkInfo>[];
    }
    final PdfPage page = document.pages[pageIndex];
    final List<PdfLink> links;
    try {
      links = await page.loadLinks();
    } catch (_) {
      return const <PdfLinkInfo>[];
    }
    final double pageWidth = page.width;
    final double pageHeight = page.height;
    if (pageWidth <= 0 || pageHeight <= 0) return const <PdfLinkInfo>[];
    final List<PdfLinkInfo> result = <PdfLinkInfo>[];
    for (final PdfLink link in links) {
      final List<PdfLinkRect> rects = <PdfLinkRect>[];
      for (final PdfRect rect in link.rects) {
        // pdfrx, PDF koordinatlarını (sol-alt köken) sayfa rotasyonuyla
        // birlikte Flutter'ın sol-üst köşe koordinatlarına çevirir.
        final Rect converted = rect.toRect(
          page: page,
          scaledPageSize: Size(pageWidth, pageHeight),
        );
        final double l = (converted.left / pageWidth).clamp(0.0, 1.0);
        final double t = (converted.top / pageHeight).clamp(0.0, 1.0);
        final double r = (converted.right / pageWidth).clamp(0.0, 1.0);
        final double b = (converted.bottom / pageHeight).clamp(0.0, 1.0);
        if (r <= l || b <= t) continue;
        rects.add(PdfLinkRect(left: l, top: t, right: r, bottom: b));
      }
      if (rects.isEmpty) continue;
      final String? url = link.url?.toString();
      final int? dest = link.dest == null
          ? null
          : (link.dest!.pageNumber - 1) >= 0
          ? link.dest!.pageNumber - 1
          : null;
      final PdfLinkInfo info = PdfLinkInfo(
        url: url,
        destinationPageIndex: dest,
        rects: rects,
      );
      if (info.hasTarget) result.add(info);
    }
    return result;
  }
}
