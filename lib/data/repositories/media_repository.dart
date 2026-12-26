import 'package:x_notebook/core/ui_text.dart';

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data' show BytesBuilder;

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../../core/ids/id_generator.dart';
import '../../core/media/media_paths.dart';
import '../database/app_database.dart';

/// #8 — `MediaRepo.importImage`: resmi uygulama medya dizinine yazar ve
/// `media_files(kind='image')` satırını oluşturur.
///
/// Aynı içerik (sha256) ikinci kez içe aktarılırsa mevcut satır paylaşılır.
/// Dosyalar DB'de değil, `mediaRoot` altında göreli `storage_path` ile tutulur.
class MediaRepository {
  MediaRepository(
    this._db, {
    IdGenerator? ids,
    int Function()? clock,
    this.mediaRoot,
  }) : _ids = ids ?? UuidV7Generator(),
       _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final IdGenerator _ids;
  final int Function() _clock;
  final Directory? mediaRoot;

  static const Set<String> _imageMimes = <String>{
    'image/png',
    'image/jpeg',
    'image/jpg',
    'image/gif',
    'image/webp',
    'image/bmp',
  };

  /// #8 — Görsel baytlarını `media_files` + disk dosyası olarak saklar.
  Future<MediaFileRow> importImage({
    required Uint8List bytes,
    String source = 'gallery',
    String? mimeType,
    String? fileName,
    int? width,
    int? height,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError.value(
        bytes,
        'bytes',
        uiText('Görsel içeriği boş olamaz.'),
      );
    }
    if (source != 'gallery' && source != 'camera') {
      throw ArgumentError.value(
        source,
        'source',
        uiText('Bilinmeyen görsel kaynağı.'),
      );
    }
    final String? sniffed = sniffImageMimeType(bytes);
    String mime =
        (sniffed ?? _mimeFromName(fileName) ?? mimeType?.toLowerCase() ?? '')
            .toLowerCase();
    if (mime == 'image/jpg') mime = 'image/jpeg';
    if (!_imageMimes.contains(mime) || !mime.startsWith('image/')) {
      throw ArgumentError.value(
        mimeType ?? fileName ?? sniffed,
        'mimeType',
        uiText('Yalnızca resim dosyaları içe aktarılabilir.'),
      );
    }
    final String digest = sha256.convert(bytes).toString();
    final MediaFileRow? existing =
        await (_db.select(_db.mediaFiles)
              ..where(
                (MediaFiles m) =>
                    m.kind.equals('image') & m.sha256.equals(digest),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) {
      await _ensureFile(existing, bytes);
      return existing;
    }

    final String id = _ids.next();
    final int now = _clock();
    final String storagePath = mediaStoragePathFor(
      id: id,
      extension: imageExtensionForMime(mime),
      nowMs: now,
    );
    final ({int width, int height})? sniffedSize = imageDimensionsFromBytes(
      bytes,
    );
    final int? resolvedWidth = width != null && width > 0
        ? width
        : sniffedSize?.width;
    final int? resolvedHeight = height != null && height > 0
        ? height
        : sniffedSize?.height;
    final MediaFileRow row = MediaFileRow(
      id: id,
      kind: 'image',
      storagePath: storagePath,
      mimeType: mime,
      byteSize: bytes.length,
      sha256: digest,
      width: resolvedWidth,
      height: resolvedHeight,
      durationMs: null,
      createdAt: now,
      updatedAt: now,
    );
    await _ensureFile(row, bytes);
    await _db.into(_db.mediaFiles).insert(row);
    return row;
  }

  /// PDF baytlarını `media_files(kind='pdf')` + disk dosyası olarak saklar.
  ///
  /// Aynı içerik (sha256) daha önce içe aktarıldıysa mevcut satır paylaşılır.
  /// `%PDF-` başlığı olmayan/boş içerik reddedilir.
  Future<MediaFileRow> importPdf({
    Uint8List? bytes,
    String? path,
    String? fileName,
    int? width,
    int? height,
  }) async {
    if ((bytes == null) == (path == null)) {
      throw ArgumentError(uiText('Tek PDF kaynağı gerekli.'));
    }
    final file = path == null ? null : File(path);
    final size = file == null ? bytes!.length : await file.length();
    final header = file == null
        ? bytes!
        : await file
              .openRead(0, size.clamp(0, 1024))
              .fold<BytesBuilder>(
                BytesBuilder(),
                (builder, chunk) => builder..add(chunk),
              )
              .then((b) => b.takeBytes());
    if (!_looksLikePdf(header)) {
      throw ArgumentError.value(
        fileName ?? 'pdf',
        'bytes',
        uiText('Geçerli bir PDF dosyası değil.'),
      );
    }
    final digest = file == null
        ? sha256.convert(bytes!).toString()
        : await Isolate.run(
            () async => (await sha256.bind(file.openRead()).first).toString(),
          );
    Future<void> store(MediaFileRow row) async {
      if (file == null) return _ensureFile(row, bytes!);
      final target = filePathFor(row);
      if (target == null) throw StateError(uiText('Medya dizini bulunamadı.'));
      final destination = File(target);
      if (await destination.exists() && await destination.length() == size) {
        return;
      }
      await destination.parent.create(recursive: true);
      final partial = File('$target.part');
      try {
        await file.copy(partial.path);
        await partial.rename(target);
      } finally {
        if (await partial.exists()) await partial.delete();
      }
    }

    final MediaFileRow? existing =
        await (_db.select(_db.mediaFiles)
              ..where(
                (MediaFiles m) =>
                    m.kind.equals('pdf') & m.sha256.equals(digest),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) {
      await store(existing);
      return existing;
    }

    final String id = _ids.next();
    final int now = _clock();
    final String storagePath = mediaStoragePathFor(
      id: id,
      extension: 'pdf',
      nowMs: now,
    );
    final MediaFileRow row = MediaFileRow(
      id: id,
      kind: 'pdf',
      storagePath: storagePath,
      mimeType: 'application/pdf',
      byteSize: size,
      sha256: digest,
      width: width != null && width > 0 ? width : null,
      height: height != null && height > 0 ? height : null,
      durationMs: null,
      createdAt: now,
      updatedAt: now,
    );
    try {
      await store(row);
      await _db.into(_db.mediaFiles).insert(row);
    } catch (_) {
      _deleteFile(row);
      rethrow;
    }
    return row;
  }

  bool _looksLikePdf(Uint8List bytes) {
    final int limit = bytes.length < 1024 ? bytes.length : 1024;
    const List<int> magic = <int>[0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
    for (int i = 0; i + magic.length <= limit; i++) {
      bool match = true;
      for (int j = 0; j < magic.length; j++) {
        if (bytes[i + j] != magic[j]) {
          match = false;
          break;
        }
      }
      if (match) return true;
    }
    return false;
  }

  /// İçe aktarma geri alındığında referanssız kalan medya satırı/dosyasını
  /// temizler. Başka belge/sayfa/nesne/kayıt kullanıyorsa dokunmaz.
  Future<void> discardIfOrphan(String mediaId) async {
    final List<QueryRow> refs = await _db
        .customSelect(
          '''
SELECT 1 FROM documents WHERE source_media_id = ?1
UNION ALL SELECT 1 FROM pages WHERE background_media_id = ?1
UNION ALL SELECT 1 FROM page_objects WHERE media_id = ?1
UNION ALL SELECT 1 FROM recordings WHERE media_id = ?1
LIMIT 1
''',
          variables: <Variable<Object>>[Variable<String>(mediaId)],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.documents,
            _db.pages,
            _db.pageObjects,
            _db.recordings,
          },
        )
        .get();
    if (refs.isNotEmpty) return;
    final MediaFileRow? row = await getById(mediaId);
    if (row == null) return;
    await (_db.delete(
      _db.mediaFiles,
    )..where((MediaFiles m) => m.id.equals(mediaId))).go();
    _deleteFile(row);
  }

  void _deleteFile(MediaFileRow row) {
    final Directory? root = mediaRoot;
    if (root == null) return;
    try {
      final File file = resolveMediaFile(root, row.storagePath);
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException {
      // Dosya silinemezse sonraki CleanupWorker turunda yeniden denenir.
    } on ArgumentError {
      // Geçersiz göreli yol: dokunulmaz.
    }
  }

  String? _mimeFromName(String? fileName) {
    if (fileName == null) return null;
    final String lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.bmp')) return 'image/bmp';
    return null;
  }

  Future<void> _ensureFile(MediaFileRow row, Uint8List bytes) async {
    final Directory? root = mediaRoot;
    if (root == null) return;
    try {
      final File file = resolveMediaFile(root, row.storagePath);
      if (file.existsSync()) return;
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes, flush: true);
    } on FileSystemException catch (error) {
      throw StateError(
        (isEnglish
            ? 'Could not save image: ${error.message}'
            : 'Görsel dosyası yazılamadı: ${error.message}'),
      );
    }
  }

  Future<MediaFileRow?> getById(String id) {
    return (_db.select(
      _db.mediaFiles,
    )..where((MediaFiles m) => m.id.equals(id))).getSingleOrNull();
  }

  Stream<MediaFileRow?> watch(String id) {
    return (_db.select(
      _db.mediaFiles,
    )..where((MediaFiles m) => m.id.equals(id))).watchSingleOrNull();
  }

  /// Kayıtlı görselin fiziksel dosya yolu (`mediaRoot` yoksa `null`).
  String? filePathFor(MediaFileRow row) {
    final Directory? root = mediaRoot;
    if (root == null) return null;
    try {
      return resolveMediaFile(root, row.storagePath).path;
    } on ArgumentError {
      return null;
    }
  }

  /// Kayıtlı görselin baytlarını diskten okur; dosya yoksa `null`.
  Future<Uint8List?> readBytes(MediaFileRow row) async {
    final String? path = filePathFor(row);
    if (path == null) return null;
    try {
      final File file = File(path);
      if (!file.existsSync()) return null;
      return file.readAsBytesSync();
    } on FileSystemException {
      return null;
    }
  }
}
