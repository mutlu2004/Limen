import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../data/database/app_database.dart';

/// #47 — `CleanupWorker.run` raporu.
class CleanupReport {
  const CleanupReport({
    this.expiredDocuments = 0,
    this.expiredFolders = 0,
    this.removedMediaRows = 0,
    this.removedMediaFiles = 0,
    this.removedSearchRows = 0,
  });

  final int expiredDocuments;
  final int expiredFolders;
  final int removedMediaRows;
  final int removedMediaFiles;
  final int removedSearchRows;

  int get expiredTrash => expiredDocuments + expiredFolders;
  int get orphanMedia => removedMediaRows;
  int get orphanSearch => removedSearchRows;

  @override
  String toString() =>
      'CleanupReport(docs: $expiredDocuments, folders: $expiredFolders, '
      'mediaRows: $removedMediaRows, mediaFiles: $removedMediaFiles, '
      'searchRows: $removedSearchRows)';
}

/// #47 — 30 günü geçen çöp, referanssız medya satırı/dosyası ve yetim arama
/// satırlarını temizler. Açılışta ve kalıcı silme/boşaltma sonrası çalışır.
class CleanupWorker {
  CleanupWorker(
    this._db, {
    this.mediaRoot,
    int Function()? clock,
    this.retention = const Duration(days: 30),
  }) : _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final Directory? mediaRoot;
  final int Function() _clock;
  final Duration retention;

  Future<CleanupReport> run({int? now}) async {
    final int at = now ?? _clock();
    final int cutoff = at - retention.inMilliseconds;

    int expiredDocs = 0;
    int expiredFolders = 0;
    int removedMediaRows = 0;
    int removedSearchRows = 0;
    final List<String> mediaPaths = <String>[];

    await _db.transaction(() async {
      final List<QueryRow> oldFolders = await _db
          .customSelect(
            'SELECT id FROM folders WHERE deleted_at IS NOT NULL AND deleted_at < ?',
            variables: <Variable<Object>>[Variable<int>(cutoff)],
            readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
              _db.folders,
            },
          )
          .get();
      if (oldFolders.isNotEmpty) {
        final List<String> ids = oldFolders
            .map((QueryRow r) => r.read<String>('id'))
            .toList(growable: false);
        await (_db.delete(
          _db.folders,
        )..where((Folders f) => f.id.isIn(ids))).go();
        expiredFolders = ids.length;
      }

      final List<QueryRow> oldDocs = await _db
          .customSelect(
            'SELECT id FROM documents WHERE deleted_at IS NOT NULL AND deleted_at < ?',
            variables: <Variable<Object>>[Variable<int>(cutoff)],
            readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
              _db.documents,
            },
          )
          .get();
      if (oldDocs.isNotEmpty) {
        final List<String> ids = oldDocs
            .map((QueryRow r) => r.read<String>('id'))
            .toList(growable: false);
        expiredDocs = await (_db.delete(
          _db.documents,
        )..where((Documents d) => d.id.isIn(ids))).go();
      }

      final List<QueryRow> orphanMedia = await _db
          .customSelect(
            '''
SELECT m.id, m.storage_path
FROM media_files m
WHERE NOT EXISTS (SELECT 1 FROM documents d WHERE d.source_media_id = m.id)
  AND NOT EXISTS (SELECT 1 FROM pages p WHERE p.background_media_id = m.id)
  AND NOT EXISTS (SELECT 1 FROM page_objects o WHERE o.media_id = m.id)
  AND NOT EXISTS (SELECT 1 FROM recordings r WHERE r.media_id = m.id)
''',
            readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
              _db.mediaFiles,
              _db.documents,
              _db.pages,
              _db.pageObjects,
              _db.recordings,
            },
          )
          .get();
      if (orphanMedia.isNotEmpty) {
        final List<String> mediaIds = <String>[];
        for (final QueryRow row in orphanMedia) {
          mediaIds.add(row.read<String>('id'));
          mediaPaths.add(row.read<String>('storage_path'));
        }
        removedMediaRows = await (_db.delete(
          _db.mediaFiles,
        )..where((MediaFiles m) => m.id.isIn(mediaIds))).go();
      }

      final List<QueryRow> orphanSearch = await _db
          .customSelect(
            'SELECT COUNT(*) AS c FROM page_search WHERE page_id NOT IN (SELECT id FROM pages)',
            readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.pages},
          )
          .get();
      removedSearchRows = orphanSearch.isEmpty
          ? 0
          : orphanSearch.first.read<int>('c');
      if (removedSearchRows > 0) {
        await _db.customStatement(
          'DELETE FROM page_search WHERE page_id NOT IN (SELECT id FROM pages)',
        );
      }
    });

    int removedMediaFiles = 0;
    final Directory? root = mediaRoot;
    if (root != null) {
      final String rootPath = p.normalize(root.path);
      for (final String storagePath in mediaPaths) {
        final List<String> relativeCandidates = <String>[
          storagePath,
          if ((p.basename(rootPath) == 'media') &&
              (storagePath.startsWith('media/') ||
                  storagePath.startsWith('media\\')))
            storagePath.substring('media/'.length),
        ];
        for (final String relative in relativeCandidates) {
          final String fullPath = p.normalize(p.join(rootPath, relative));
          if (!p.isWithin(rootPath, fullPath) || fullPath == rootPath) {
            continue;
          }
          try {
            final File file = File(fullPath);
            if (await file.exists()) {
              await file.delete();
              removedMediaFiles++;
              break;
            }
          } on FileSystemException {
            // Dosya başka bir süreç tarafından tutuluyorsa sonraki açılışta
            // yeniden denenir.
          }
        }
      }
    }

    return CleanupReport(
      expiredDocuments: expiredDocs,
      expiredFolders: expiredFolders,
      removedMediaRows: removedMediaRows,
      removedMediaFiles: removedMediaFiles,
      removedSearchRows: removedSearchRows,
    );
  }
}
