import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../../core/pdf/pdf_engine.dart';
import '../../core/pdf/pdfrx_pdf_engine.dart';
import '../../core/pdf/pdf_models.dart';
import '../../core/pdf/pdf_raster_image.dart';
import '../../data/repositories/media_repository.dart';

/// PDF sayfa görüntüleri ve bağlantılarının önbelleği.
///
/// Sayfalar `PdfEngine` ile rasterleştirilir, sonuçlar `ui.Image` olarak
/// tutulur; küçük resimler ve tuval aynı önbelleği paylaşır.
class PdfPageLoader extends ChangeNotifier {
  PdfPageLoader({
    required this.media,
    required this.engine,
    this.maxImages = 6,
  });

  final MediaRepository media;
  final PdfEngine engine;
  final int maxImages;

  final Map<_PdfImageKey, ui.Image> _images = <_PdfImageKey, ui.Image>{};
  final List<_PdfImageKey> _lru = <_PdfImageKey>[];
  final Set<_PdfImageKey> _loadingImages = <_PdfImageKey>{};
  final Set<_PdfImageKey> _failedImages = <_PdfImageKey>{};

  final Map<_PdfPageKey, List<PdfLinkInfo>> _links =
      <_PdfPageKey, List<PdfLinkInfo>>{};
  final Set<_PdfPageKey> _loadingLinks = <_PdfPageKey>{};
  final Set<_PdfPageKey> _failedLinks = <_PdfPageKey>{};
  final Map<_PdfPageKey, int> _linkGeneration = <_PdfPageKey, int>{};

  bool _disposed = false;
  Future<void> _queue = Future<void>.value();

  void _schedule(Future<void> Function() work) {
    _queue = _queue.then((_) async {
      if (!_disposed) await work();
    });
  }

  int _bucket(int targetWidth) =>
      (targetWidth.clamp(96, 2048) / 64).round().clamp(2, 32) * 64;

  /// Önbellekteki görsel; yoksa yüklemeyi başlatır ve `null` döner.
  ui.Image? imageFor({
    required String mediaId,
    required int pageIndex,
    required double pageWidthPt,
    int targetWidth = 1400,
  }) {
    final _PdfImageKey key = _PdfImageKey(
      mediaId: mediaId,
      pageIndex: pageIndex,
      bucket: _bucket(targetWidth),
    );
    final ui.Image? cached = _images[key];
    if (cached != null) {
      _touch(key);
      return cached;
    }
    if (!_loadingImages.contains(key) && !_failedImages.contains(key)) {
      _loadingImages.add(key);
      _schedule(() => _loadImage(key, pageWidthPt));
    }
    return null;
  }

  bool isImageFailed({
    required String mediaId,
    required int pageIndex,
    int targetWidth = 1400,
  }) {
    final _PdfImageKey key = _PdfImageKey(
      mediaId: mediaId,
      pageIndex: pageIndex,
      bucket: _bucket(targetWidth),
    );
    return _failedImages.contains(key);
  }

  void retryImage({
    required String mediaId,
    required int pageIndex,
    int targetWidth = 1400,
  }) {
    final _PdfImageKey key = _PdfImageKey(
      mediaId: mediaId,
      pageIndex: pageIndex,
      bucket: _bucket(targetWidth),
    );
    if (_failedImages.remove(key)) notifyListeners();
  }

  void _touch(_PdfImageKey key) {
    _lru.remove(key);
    _lru.add(key);
  }

  Future<void> _loadImage(_PdfImageKey key, double pageWidthPt) async {
    try {
      final row = await media.getById(key.mediaId);
      if (row == null || _disposed) {
        _failedImages.add(key);
        return;
      }
      final scale = key.bucket / math.max(1.0, pageWidthPt);
      final path = media.filePathFor(row);
      final reader = engine;
      final raster = reader is PdfrxPdfEngine && path != null
          ? await reader.renderFile(path, key.pageIndex, scale)
          : await reader.renderPage(
              (await media.readBytes(row))!,
              key.pageIndex,
              scale: scale,
              sourceName: key.mediaId,
            );
      if (raster == null) {
        _failedImages.add(key);
        return;
      }
      final ui.Image image = await pdfRasterToUiImage(raster);
      if (_disposed) {
        image.dispose();
        return;
      }
      _images[key] = image;
      _touch(key);
      // Küçük resimler ile tam sayfalar birbirini önbellekten atmasın.
      final small = key.bucket <= 320;
      bool sameSize(_PdfImageKey item) => (item.bucket <= 320) == small;
      while (_lru.where(sameSize).length > (small ? 48 : maxImages)) {
        final oldest = _lru.firstWhere(sameSize);
        _lru.remove(oldest);
        _images.remove(oldest)?.dispose();
      }
    } catch (_) {
      _failedImages.add(key);
    } finally {
      _loadingImages.remove(key);
      if (!_disposed) notifyListeners();
    }
  }

  /// Sayfanın bağlantıları; yükleniyorsa `null`, yüklenemediyse boş liste.
  List<PdfLinkInfo>? linksFor({
    required String mediaId,
    required int pageIndex,
  }) {
    final _PdfPageKey key = _PdfPageKey(mediaId, pageIndex);
    final List<PdfLinkInfo>? cached = _links[key];
    if (cached != null) return cached;
    if (_failedLinks.contains(key)) return const <PdfLinkInfo>[];
    if (!_loadingLinks.contains(key)) {
      _loadingLinks.add(key);
      final int generation = (_linkGeneration[key] ?? 0) + 1;
      _linkGeneration[key] = generation;
      _schedule(() => _loadLinks(key, generation));
    }
    return null;
  }

  Future<void> _loadLinks(_PdfPageKey key, int generation) async {
    try {
      final row = await media.getById(key.mediaId);
      if (row == null || _disposed) {
        _failedLinks.add(key);
        return;
      }
      final path = media.filePathFor(row);
      final reader = engine;
      _links[key] = reader is PdfrxPdfEngine && path != null
          ? await reader.linksFile(path, key.pageIndex)
          : await reader.loadLinks(
              (await media.readBytes(row))!,
              key.pageIndex,
              sourceName: key.mediaId,
            );
    } catch (_) {
      _failedLinks.add(key);
    } finally {
      _loadingLinks.remove(key);
      if (!_disposed && _linkGeneration[key] == generation) {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final ui.Image image in _images.values) {
      image.dispose();
    }
    _images.clear();
    _lru.clear();
    super.dispose();
  }
}

class _PdfImageKey {
  const _PdfImageKey({
    required this.mediaId,
    required this.pageIndex,
    required this.bucket,
  });

  final String mediaId;
  final int pageIndex;
  final int bucket;

  @override
  bool operator ==(Object other) =>
      other is _PdfImageKey &&
      other.mediaId == mediaId &&
      other.pageIndex == pageIndex &&
      other.bucket == bucket;

  @override
  int get hashCode => Object.hash(mediaId, pageIndex, bucket);
}

class _PdfPageKey {
  const _PdfPageKey(this.mediaId, this.pageIndex);

  final String mediaId;
  final int pageIndex;

  @override
  bool operator ==(Object other) =>
      other is _PdfPageKey &&
      other.mediaId == mediaId &&
      other.pageIndex == pageIndex;

  @override
  int get hashCode => Object.hash(mediaId, pageIndex);
}
