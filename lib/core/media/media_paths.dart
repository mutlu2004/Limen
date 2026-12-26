/// Medya dosyalarının göreli yol kuralları (DB yalnızca `storage_path` tutar).
library;

import 'package:x_notebook/core/ui_text.dart';

import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// `media/2026/<id>.<uzantı>` biçiminde göreli depolama yolu üretir.
String mediaStoragePathFor({
  required String id,
  required String extension,
  required int nowMs,
}) {
  final int year = DateTime.fromMillisecondsSinceEpoch(nowMs, isUtc: true).year;
  final String ext = extension.toLowerCase().replaceAll(
    RegExp(r'[^a-z0-9]'),
    '',
  );
  return 'media/$year/$id.${ext.isEmpty ? 'img' : ext}';
}

/// `media_files.storage_path` değerini [root] altındaki fiziksel dosyaya çevirir.
///
/// `root` adı zaten `media` ise baştaki `media/` parçası tekrar eklenmez
/// (`CleanupWorker` ile aynı kural); kök dizin dışına çıkan yollar reddedilir.
File resolveMediaFile(Directory root, String storagePath) {
  final String rootPath = p.normalize(root.path);
  final String normalized = storagePath.replaceAll('\\', '/');
  String relative = normalized;
  if (p.basename(rootPath).toLowerCase() == 'media' &&
      normalized.startsWith('media/')) {
    relative = normalized.substring('media/'.length);
  }
  final String fullPath = p.normalize(p.join(rootPath, relative));
  if (!p.isWithin(rootPath, fullPath) || fullPath == rootPath) {
    throw ArgumentError.value(
      storagePath,
      'storagePath',
      uiText('Medya yolu kök dışında.'),
    );
  }
  return File(fullPath);
}

/// Sihirli baytlardan görsel MIME türünü sezgiler; tanınmazsa `null`.
String? sniffImageMimeType(List<int> bytes) {
  bool startsWith(List<int> magic) {
    if (bytes.length < magic.length) return false;
    for (int i = 0; i < magic.length; i++) {
      if (bytes[i] != magic[i]) return false;
    }
    return true;
  }

  if (startsWith(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return 'image/png';
  }
  if (startsWith(const <int>[0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (startsWith(const <int>[0x47, 0x49, 0x46, 0x38])) return 'image/gif';
  if (bytes.length >= 12 &&
      startsWith(const <int>[0x52, 0x49, 0x46, 0x46]) &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

/// Görsel başlığından piksel boyutunu (motor kod çözücü olmadan) okur:
/// PNG, GIF, JPEG, WebP. Tanınmazsa `null`.
({int width, int height})? imageDimensionsFromBytes(Uint8List bytes) {
  int be16(int offset) => (bytes[offset] << 8) | bytes[offset + 1];
  int be32(int offset) =>
      (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
  int le16(int offset) => bytes[offset] | (bytes[offset + 1] << 8);

  ({int width, int height})? valid(int width, int height) {
    return width > 0 && height > 0 ? (width: width, height: height) : null;
  }

  final String? mime = sniffImageMimeType(bytes);
  if (mime == 'image/png' && bytes.length >= 24) {
    return valid(be32(16), be32(20));
  }
  if (mime == 'image/gif' && bytes.length >= 10) {
    return valid(le16(6), le16(8));
  }
  if (mime == 'image/webp' && bytes.length >= 30) {
    final String chunk = String.fromCharCodes(bytes.sublist(12, 16));
    if (chunk == 'VP8X') {
      final int width = 1 + (bytes[24] | (bytes[25] << 8) | (bytes[26] << 16));
      final int height = 1 + (bytes[27] | (bytes[28] << 8) | (bytes[29] << 16));
      return valid(width, height);
    }
    if (chunk == 'VP8 ') {
      return valid(le16(26) & 0x3FFF, le16(28) & 0x3FFF);
    }
    if (chunk == 'VP8L' && bytes.length >= 25) {
      final int bits =
          bytes[21] | (bytes[22] << 8) | (bytes[23] << 16) | (bytes[24] << 24);
      final int width = (bits & 0x3FFF) + 1;
      final int height = ((bits >> 14) & 0x3FFF) + 1;
      return valid(width, height);
    }
  }
  if (mime == 'image/jpeg') {
    int i = 2;
    while (i + 9 < bytes.length) {
      if (bytes[i] != 0xFF) {
        i++;
        continue;
      }
      int marker = bytes[i + 1];
      while (marker == 0xFF && i + 2 < bytes.length) {
        i++;
        marker = bytes[i + 1];
      }
      if (marker == 0xD8 ||
          marker == 0x01 ||
          (marker >= 0xD0 && marker <= 0xD7)) {
        i += 2;
        continue;
      }
      if (marker == 0xD9 || marker == 0xDA) break;
      if (i + 4 > bytes.length) break;
      final int length = be16(i + 2);
      final bool isSof =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isSof && i + 9 <= bytes.length) {
        return valid(be16(i + 7), be16(i + 5));
      }
      if (length < 2) break;
      i += 2 + length;
    }
  }
  return null;
}

String imageExtensionForMime(String mimeType) {
  switch (mimeType.toLowerCase()) {
    case 'image/png':
      return 'png';
    case 'image/jpeg':
    case 'image/jpg':
      return 'jpg';
    case 'image/gif':
      return 'gif';
    case 'image/webp':
      return 'webp';
    case 'image/bmp':
      return 'bmp';
    default:
      return 'img';
  }
}
