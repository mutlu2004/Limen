import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../../data/repositories/media_repository.dart';

/// Resim nesnelerinin `ui.Image` önbelleği: baytlar [MediaRepository] üzerinden
/// diskten okunur, hazır olunca dinleyicilere haber verilir.
class MediaImageLoader extends ChangeNotifier {
  MediaImageLoader(this._media);

  final MediaRepository _media;
  final Map<String, ui.Image> _images = <String, ui.Image>{};
  final Set<String> _loading = <String>{};
  final Set<String> _failed = <String>{};
  Map<String, ui.Image> _snapshot = const <String, ui.Image>{};
  bool _disposed = false;

  Map<String, ui.Image> get images => _snapshot;

  /// Önbellekteki görsel; yoksa yüklemeyi başlatır ve `null` döner.
  ui.Image? imageFor(String? mediaId) {
    if (mediaId == null) return null;
    final ui.Image? cached = _images[mediaId];
    if (cached != null) return cached;
    if (!_loading.contains(mediaId) && !_failed.contains(mediaId)) {
      _loading.add(mediaId);
      unawaited(_load(mediaId));
    }
    return null;
  }

  /// Sayfa/panel çiziminden önce görselleri sıcak tutar.
  void ensureLoaded(Iterable<String?> mediaIds) {
    for (final String? id in mediaIds) {
      imageFor(id);
    }
  }

  Future<void> _load(String mediaId) async {
    try {
      final row = await _media.getById(mediaId);
      final bytes = row == null ? null : await _media.readBytes(row);
      if (bytes == null || bytes.isEmpty) {
        _failed.add(mediaId);
        return;
      }
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frame = await codec.getNextFrame();
      final ui.Image image = frame.image;
      codec.dispose();
      if (_disposed) {
        image.dispose();
        return;
      }
      _images[mediaId] = image;
      _snapshot = Map<String, ui.Image>.unmodifiable(_images);
      notifyListeners();
    } catch (_) {
      _failed.add(mediaId);
    } finally {
      _loading.remove(mediaId);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final ui.Image image in _images.values) {
      image.dispose();
    }
    _images.clear();
    super.dispose();
  }
}
