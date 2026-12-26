import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:drift/drift.dart' show QueryRow, Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:x_notebook/core/jobs/cleanup_worker.dart';
import 'package:x_notebook/core/media/media_paths.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_content.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/media_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';

import '../support/test_database.dart';

/// Geçerli 1×1 saydam PNG (görsel kod çözücü testleri için).
final Uint8List kTinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  late AppDatabase db;
  late DocumentRepository docs;
  late ObjectRepository objects;
  late MediaRepository media;
  late Directory tempRoot;
  late Directory mediaRoot;
  late int fakeNow;

  int tick() {
    fakeNow += 10;
    return fakeNow;
  }

  setUp(() {
    fakeNow = DateTime.utc(2026, 12, 24, 12).millisecondsSinceEpoch;
    db = createMemoryDatabase();
    docs = DocumentRepository(db, clock: tick);
    objects = ObjectRepository(db, clock: tick);
    tempRoot = Directory.systemTemp.createTempSync('xnotebook_m4_');
    mediaRoot = Directory(p.join(tempRoot.path, 'media'));
    media = MediaRepository(
      db,
      clock: tick,
      mediaRoot: mediaRoot,
    );
  });

  tearDown(() async {
    await db.close();
    if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
  });

  Future<PageRow> newPage(String title) async {
    await docs.createNotebook(CreateNotebookInput(title: title));
    return (await db.select(db.pages).get()).single;
  }

  Future<List<String>> typedSearchRows() async {
    final List<QueryRow> rows = await db
        .customSelect(
          "SELECT content FROM page_search WHERE source = 'typed' ORDER BY rowid",
        )
        .get();
    return rows.map((QueryRow r) => r.read<String>('content')).toList();
  }

  group('MediaRepository (#8)', () {
    test('importImage dosyayı yazar, satırı oluşturur ve baytları geri okur', () async {
      final MediaFileRow row = await media.importImage(
        bytes: kTinyPng,
        source: 'gallery',
        mimeType: 'image/png',
        fileName: 'kucuk.png',
        width: 1,
        height: 1,
      );
      expect(row.kind, 'image');
      expect(row.mimeType, 'image/png');
      expect(row.byteSize, kTinyPng.length);
      expect(row.sha256, hasLength(64));
      expect(row.width, 1);
      expect(row.height, 1);
      expect(row.storagePath, startsWith('media/2026/'));
      expect(row.storagePath, endsWith('.png'));

      final File file = resolveMediaFile(mediaRoot, row.storagePath);
      expect(file.existsSync(), isTrue);
      expect(file.readAsBytesSync(), kTinyPng);
      expect(await media.readBytes(row), kTinyPng);
      expect(media.filePathFor(row), file.path);
      expect(await media.getById(row.id), row);
    });

    test('aynı içerik sha256 ile tekilleştirilir', () async {
      final MediaFileRow first = await media.importImage(bytes: kTinyPng);
      final MediaFileRow second = await media.importImage(
        bytes: kTinyPng,
        source: 'camera',
      );
      expect(second.id, first.id);
      final List<MediaFileRow> rows = await db.select(db.mediaFiles).get();
      expect(rows.length, 1);
      final List<FileSystemEntity> files = mediaRoot
          .listSync(recursive: true)
          .whereType<File>()
          .toList();
      expect(files.length, 1);
    });

    test('geçersiz girdiler reddedilir; mediaRoot yoksa satır yine oluşur', () async {
      expect(
        () => media.importImage(bytes: Uint8List(0)),
        throwsArgumentError,
      );
      expect(
        () => media.importImage(bytes: Uint8List.fromList(<int>[1, 2, 3, 4])),
        throwsArgumentError,
      );
      expect(
        () => media.importImage(bytes: kTinyPng, source: 'bilinmeyen'),
        throwsArgumentError,
      );
      expect(
        () => media.importImage(
          bytes: Uint8List.fromList(<int>[1, 2, 3]),
          mimeType: 'application/pdf',
        ),
        throwsArgumentError,
      );

      final MediaRepository memory = MediaRepository(db, clock: tick);
      final MediaFileRow row = await memory.importImage(bytes: kTinyPng);
      expect(await memory.readBytes(row), isNull);
      expect(memory.filePathFor(row), isNull);
    });

    test('silinen resim nesnesi sonrası CleanupWorker yetim medyayı temizler', () async {
      final PageRow page = await newPage('Medya Temizliği');
      final MediaFileRow row = await media.importImage(bytes: kTinyPng);
      final File file = resolveMediaFile(mediaRoot, row.storagePath);
      final PageObjectRow object = await objects.addObject(
        pageId: page.id,
        kind: 'image',
        bounds: const Rect.fromLTWH(100, 100, 200, 150),
        props: ImageContent(source: 'gallery').toProps(),
        mediaId: row.id,
      );
      expect(object.mediaId, row.id);
      expect(file.existsSync(), isTrue);

      await objects.deleteObjects(<String>[object.id]);
      expect(file.existsSync(), isTrue, reason: 'nesne silinince dosya anında silinmez');

      final CleanupReport report = await CleanupWorker(
        db,
        mediaRoot: mediaRoot,
        clock: tick,
      ).run();
      expect(report.removedMediaRows, 1);
      expect(report.removedMediaFiles, 1);
      expect(file.existsSync(), isFalse);
      expect(await db.select(db.mediaFiles).get(), isEmpty);
    });
  });

  group('ObjectRepository.setText (#19)', () {
    Future<PageObjectRow> addText(
      String pageId,
      String id,
      String text, {
      int? z,
    }) async {
      await db.into(db.pageObjects).insert(
        PageObjectsCompanion.insert(
          id: id,
          pageId: pageId,
          kind: 'text',
          zIndex: z ?? 0,
          props: Value<String>(
            encodeProps(TextBoxContent(text: text).toProps()),
          ),
        ),
      );
      return (db.select(db.pageObjects)
            ..where((PageObjects o) => o.id.equals(id)))
          .getSingle();
    }

    test('metin ve yapışkan not metni page_search(typed) satırını tek tx yeniler', () async {
      final PageRow page = await newPage('Arama');
      final PageObjectRow text = await objects.addObject(
        pageId: page.id,
        kind: 'text',
        bounds: const Rect.fromLTWH(40, 40, 220, 44),
        props: const TextBoxContent().toProps(),
      );
      final PageObjectRow sticky = await objects.addObject(
        pageId: page.id,
        kind: 'sticky',
        bounds: const Rect.fromLTWH(60, 200, 168, 168),
        props: const StickyNoteContent().toProps(),
      );
      expect(await typedSearchRows(), isEmpty);

      final PageObjectRow updatedText = await objects.setText(
        text.id,
        'Elma suyu tarifi',
      );
      expect(TextBoxContent.fromProps(updatedText.props).text, 'Elma suyu tarifi');
      expect(await typedSearchRows(), <String>['Elma suyu tarifi']);

      final PageObjectRow updatedSticky = await objects.setText(
        sticky.id,
        'Armut dilimleri',
      );
      expect(
        StickyNoteContent.fromProps(updatedSticky.props).text,
        'Armut dilimleri',
      );
      expect(
        await typedSearchRows(),
        <String>['Elma suyu tarifi\nArmut dilimleri'],
      );

      // Aynı sayfada kaynak başına tek satır: güncelleme satır eklemez.
      await objects.setText(text.id, 'Kiraz');
      expect(await typedSearchRows(), <String>['Kiraz\nArmut dilimleri']);

      // FTS5 sorgusu yazılan metni bulur.
      final List<QueryRow> hits = await db
          .customSelect(
            "SELECT page_id, content FROM page_search WHERE page_search MATCH 'Armut' AND source = 'typed'",
          )
          .get();
      expect(hits.length, 1);
      expect(hits.single.read<String>('page_id'), page.id);

      // Metin boşalınca satır kısalır, tümü boşalınca silinir.
      await objects.setText(sticky.id, '   ');
      expect(await typedSearchRows(), <String>['Kiraz']);
      await objects.setText(text.id, '');
      expect(await typedSearchRows(), isEmpty);

      // Biçim/stil güncellemesi metni ve arama satırını bozmaz.
      await objects.setText(text.id, 'Değişmeyen');
      await objects.updateObjects(<String>[text.id], const ObjectPatch(
        props: <String, dynamic>{
          'text': 'Değişmeyen',
          'bold': true,
          'font_size': 26.0,
        },
      ));
      expect(await typedSearchRows(), <String>['Değişmeyen']);
    });

    test('çoğaltma/silme arama satırını günceller; hatalı çağrılar reddedilir', () async {
      final PageRow page = await newPage('Kopya');
      final PageObjectRow stroke = await objects.addObject(
        pageId: page.id,
        kind: 'shape',
        bounds: const Rect.fromLTWH(10, 10, 40, 40),
        props: <String, dynamic>{
          'shape': 'rect',
          'stroke_color': 0xFF1B1B1B,
          'stroke_width': 4.0,
        },
      );
      final PageObjectRow text = await addText(page.id, 'text-1', 'Not', z: 1);
      await objects.setText(text.id, 'Not lar');

      final List<PageObjectRow> clones = await objects.duplicateObjects(
        <String>[text.id],
      );
      expect(clones.length, 1);
      expect(await typedSearchRows(), <String>['Not lar\nNot lar']);

      await objects.deleteObjects(<String>[clones.single.id]);
      expect(await typedSearchRows(), <String>['Not lar']);

      await objects.deleteObjects(<String>[text.id]);
      expect(await typedSearchRows(), isEmpty);

      expect(
        () => objects.setText(stroke.id, 'olmaz'),
        throwsArgumentError,
      );
      expect(
        () => objects.setText('bilinmeyen', 'olmaz'),
        throwsStateError,
      );
    });

    test('silinen sayfanın arama satırı tetikleyiciyle temizlenir', () async {
      final PageRow page = await newPage('Sayfa Sil');
      final PageObjectRow text = await addText(page.id, 't1', 'x');
      await objects.setText(text.id, 'Kaybolacak metin');
      expect(await typedSearchRows(), <String>['Kaybolacak metin']);
      await db.customStatement('DELETE FROM pages WHERE id = ?', <Object?>[page.id]);
      expect(await typedSearchRows(), isEmpty);
    });
  });
}
