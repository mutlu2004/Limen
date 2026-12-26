import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:x_notebook/core/jobs/cleanup_worker.dart';
import 'package:x_notebook/core/media/media_paths.dart';
import 'package:x_notebook/core/pdf/pdf_models.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/folder_repository.dart';
import 'package:x_notebook/data/repositories/import_service.dart';
import 'package:x_notebook/data/repositories/media_repository.dart';
import 'package:x_notebook/data/repositories/page_repository.dart';

import '../support/pdf_fakes.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late DocumentRepository docs;
  late PageRepository pages;
  late FolderRepository folders;
  late MediaRepository media;
  late FakePdfEngine engine;
  late ImportService importer;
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
    pages = PageRepository(db, clock: tick);
    folders = FolderRepository(db, clock: tick);
    tempRoot = Directory.systemTemp.createTempSync('xnotebook_m5_');
    mediaRoot = Directory(p.join(tempRoot.path, 'media'));
    media = MediaRepository(db, clock: tick, mediaRoot: mediaRoot);
    engine = FakePdfEngine();
    importer = ImportService(db, engine: engine, media: media, clock: tick);
  });

  test('Dosya yoluyla alınan PDF aynı içerik için tek kopya tutar', () async {
    final source = File(p.join(tempRoot.path, 'kitap.pdf'));
    await source.writeAsBytes(kFakePdfBytes);
    final doc = await importer.importPdf(path: source.path);
    final row = await media.importPdf(bytes: kFakePdfBytes);
    expect(doc.sourceMediaId, row.id);
    await source.delete();
    expect(await media.readBytes(row), kFakePdfBytes);
  });

  tearDown(() async {
    await db.close();
    if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
  });

  Future<List<QueryRow>> pdfSearchRows() {
    return db
        .customSelect(
          "SELECT page_id, document_id, source, content FROM page_search "
          "WHERE source = 'pdf' ORDER BY rowid",
        )
        .get();
  }

  group('MediaRepository.importPdf', () {
    test(
      'geçersiz PDF reddedilir; geçerli PDF dosya + satır olarak yazılır',
      () async {
        expect(() => media.importPdf(bytes: Uint8List(0)), throwsArgumentError);
        expect(
          () =>
              media.importPdf(bytes: Uint8List.fromList(<int>[1, 2, 3, 4, 5])),
          throwsArgumentError,
        );

        final MediaFileRow row = await media.importPdf(
          bytes: kFakePdfBytes,
          fileName: 'Ders Notları.pdf',
          width: 595,
          height: 842,
        );
        expect(row.kind, 'pdf');
        expect(row.mimeType, 'application/pdf');
        expect(row.byteSize, kFakePdfBytes.length);
        expect(row.sha256, hasLength(64));
        expect(row.width, 595);
        expect(row.height, 842);
        expect(row.storagePath, startsWith('media/2026/'));
        expect(row.storagePath, endsWith('.pdf'));

        final File file = resolveMediaFile(mediaRoot, row.storagePath);
        expect(file.existsSync(), isTrue);
        expect(file.readAsBytesSync(), kFakePdfBytes);
        expect(await media.readBytes(row), kFakePdfBytes);
        expect(await media.getById(row.id), row);

        final MediaFileRow same = await media.importPdf(
          bytes: kFakePdfBytes,
          fileName: 'kopya.pdf',
        );
        expect(same.id, row.id);
        expect((await db.select(db.mediaFiles).get()).length, 1);
        final List<File> files = mediaRoot
            .listSync(recursive: true)
            .whereType<File>()
            .toList();
        expect(files.length, 1);
      },
    );

    test(
      'discardIfOrphan referanssız medyayı satır ve dosyadan siler',
      () async {
        final MediaFileRow row = await media.importPdf(bytes: kFakePdfBytes);
        final File file = resolveMediaFile(mediaRoot, row.storagePath);
        expect(file.existsSync(), isTrue);

        await media.discardIfOrphan(row.id);
        expect(file.existsSync(), isFalse);
        expect(await db.select(db.mediaFiles).get(), isEmpty);
      },
    );
  });

  group('ImportService.importPdf (#6)', () {
    test('PDF belgesi + sayfalar + metin indeksi tek işlemde oluşur', () async {
      engine.inspection = PdfInspection(
        pages: <PdfPageSpec>[
          fakePage(index: 0, text: 'Merhaba dünya'),
          fakePage(index: 1, width: 841.89, height: 595.28, text: '   '),
        ],
      );
      final FolderRow folder = await folders.create(name: 'Dersler');

      final DocumentRow doc = await importer.importPdf(
        bytes: kFakePdfBytes,
        fileName: 'Ders Notları.pdf',
        folderId: folder.id,
      );
      expect(doc.type, 'pdf');
      expect(doc.title, 'Ders Notları');
      expect(doc.folderId, folder.id);
      expect(doc.orientation, 'portrait');
      expect(doc.paperColor, 'white');
      expect(doc.scrollDirection, 'vertical');
      expect(doc.coverKey, 'plain_brown');
      expect(doc.language, 'tr');
      expect(doc.templateId, 'kareli');
      expect(doc.sourceMediaId, isNotNull);
      expect(doc.deletedAt, isNull);

      final MediaFileRow mediaRow = (await media.getById(doc.sourceMediaId!))!;
      expect(mediaRow.kind, 'pdf');
      expect(mediaRow.width, 595);
      expect(mediaRow.height, 842);
      expect(
        resolveMediaFile(mediaRoot, mediaRow.storagePath).existsSync(),
        isTrue,
      );

      final List<PageRow> docPages = await pages.getPages(doc.id);
      expect(docPages.length, 2);
      for (int i = 0; i < docPages.length; i++) {
        final PageRow page = docPages[i];
        expect(page.position, i);
        expect(page.documentId, doc.id);
        expect(page.backgroundKind, 'pdf');
        expect(page.backgroundMediaId, mediaRow.id);
        expect(page.templateId, isNull);
        expect(page.pdfPageIndex, i);
        expect(page.rotation, 0);
        expect(page.ocrState, 'skipped');
        expect(page.isInfinite, 0);
        expect(page.isBookmarked, 0);
      }
      expect(docPages[0].width, closeTo(595.28, 0.001));
      expect(docPages[0].height, closeTo(841.89, 0.001));
      expect(docPages[1].width, closeTo(841.89, 0.001));
      expect(docPages[1].height, closeTo(595.28, 0.001));

      final List<QueryRow> searchRows = await pdfSearchRows();
      expect(searchRows.length, 1);
      expect(searchRows.single.read<String>('page_id'), docPages[0].id);
      expect(searchRows.single.read<String>('source'), 'pdf');
      expect(searchRows.single.read<String>('content'), 'Merhaba dünya');
      final List<QueryRow> matches = await db
          .customSelect(
            "SELECT page_id FROM page_search WHERE page_search MATCH 'merhaba'",
          )
          .get();
      expect(matches.map((QueryRow r) => r.read<String>('page_id')), <String>[
        docPages[0].id,
      ]);

      // Aynı dosya ikinci kez içe aktarılınca medya paylaşılır, başlık numaralanır.
      final DocumentRow second = await importer.importPdf(
        bytes: kFakePdfBytes,
        fileName: 'Ders Notları.pdf',
      );
      expect(second.title, 'Ders Notları 2');
      expect(second.sourceMediaId, mediaRow.id);
      expect((await db.select(db.mediaFiles).get()).length, 1);
      expect((await pages.getPages(second.id)).length, 2);
      expect(await pages.getPages(doc.id), hasLength(2));

      // Klasör çöpe atılınca belge kitaplık görünümünden düşer.
      await folders.trash(folder.id);
      final List<LibraryItem> visible = await docs
          .watchLibrary(folderId: null)
          .first;
      expect(
        visible.whereType<LibraryDocument>().map((LibraryDocument d) => d.id),
        isNot(contains(doc.id)),
      );
      expect(
        visible.whereType<LibraryDocument>().map((LibraryDocument d) => d.id),
        contains(second.id),
      );
    });

    test('bozuk/boş/çok büyük PDF ve geçersiz klasör hata verir', () async {
      await expectLater(
        importer.importPdf(bytes: Uint8List(0)),
        throwsA(isA<PdfImportException>()),
      );
      expect(engine.inspectCalls, 0);

      engine.inspectError = Exception('bozuk');
      await expectLater(
        importer.importPdf(bytes: kFakePdfBytes),
        throwsA(
          isA<PdfImportException>().having(
            (PdfImportException e) => e.message,
            'message',
            contains('bozuk'),
          ),
        ),
      );

      engine.inspectError = null;
      engine.inspection = PdfInspection(pages: const <PdfPageSpec>[]);
      await expectLater(
        importer.importPdf(bytes: kFakePdfBytes),
        throwsA(
          isA<PdfImportException>().having(
            (PdfImportException e) => e.message,
            'message',
            contains('sayfa bulunamadı'),
          ),
        ),
      );

      engine.inspection = PdfInspection(
        pages: <PdfPageSpec>[
          fakePage(index: 0),
          fakePage(index: 1),
          fakePage(index: 2),
        ],
      );
      final ImportService limited = ImportService(
        db,
        engine: engine,
        media: media,
        maxPages: 2,
      );
      await expectLater(
        limited.importPdf(bytes: kFakePdfBytes),
        throwsA(isA<PdfImportException>()),
      );
      expect((await db.select(db.documents).get()), isEmpty);

      engine.inspection = PdfInspection(pages: <PdfPageSpec>[fakePage()]);
      await expectLater(
        importer.importPdf(bytes: kFakePdfBytes, folderId: 'olmayan-klasör'),
        throwsStateError,
      );
      expect((await db.select(db.documents).get()), isEmpty);
      expect(await db.select(db.mediaFiles).get(), isEmpty);
    });

    test(
      'kalıcı silme sonrası CleanupWorker medya dosyası ve satırını temizler',
      () async {
        engine.inspection = PdfInspection(
          pages: <PdfPageSpec>[
            fakePage(index: 0, text: 'Aranabilir pdf metni'),
          ],
        );
        final DocumentRow doc = await importer.importPdf(
          bytes: kFakePdfBytes,
          fileName: 'temizlenecek.pdf',
        );
        final MediaFileRow row = (await media.getById(doc.sourceMediaId!))!;
        final File file = resolveMediaFile(mediaRoot, row.storagePath);
        expect(file.existsSync(), isTrue);
        expect(await pdfSearchRows(), hasLength(1));

        await docs.purge(<String>[doc.id]);
        expect(await pdfSearchRows(), isEmpty);

        final CleanupReport report = await CleanupWorker(
          db,
          mediaRoot: mediaRoot,
          clock: tick,
        ).run();
        expect(report.removedMediaRows, 1);
        expect(report.removedMediaFiles, 1);
        expect(file.existsSync(), isFalse);
        expect(await db.select(db.mediaFiles).get(), isEmpty);
      },
    );
  });

  group('ImportService.insertPagesFromFile (#7)', () {
    test(
      'PDF sayfaları çapaya eklenir, yoğun numaralanır, metin indekslenir',
      () async {
        final DocumentRow notebook = await docs.createNotebook(
          const CreateNotebookInput(title: 'Karışık Defter'),
        );
        final PageRow original = (await pages.getPages(notebook.id)).single;
        final int beforeUpdated = notebook.updatedAt;

        engine.inspection = PdfInspection(
          pages: <PdfPageSpec>[
            fakePage(index: 0, text: 'Birinci PDF metni'),
            fakePage(index: 1, width: 420, height: 595, text: 'İkinci metin'),
          ],
        );
        final List<PageRow> added = await importer.insertPagesFromFile(
          notebook.id,
          anchor: PageAnchor.before,
          anchorPageId: original.id,
          bytes: kFakePdfBytes,
          fileName: 'ek.pdf',
        );
        expect(added.length, 2);
        expect(added[0].position, 0);
        expect(added[1].position, 1);
        expect(added[0].backgroundKind, 'pdf');
        expect(added[0].backgroundMediaId, added[1].backgroundMediaId);
        expect(added[0].pdfPageIndex, 0);
        expect(added[1].pdfPageIndex, 1);
        expect(added[0].width, closeTo(595.28, 0.001));
        expect(added[1].width, 420);
        expect(added[0].templateId, isNull);
        expect(added[0].ocrState, 'skipped');

        final List<PageRow> ordered = await pages.getPages(notebook.id);
        expect(ordered.map((PageRow p) => p.id), <String>[
          added[0].id,
          added[1].id,
          original.id,
        ]);
        expect(ordered.map((PageRow p) => p.position), <int>[0, 1, 2]);
        expect(ordered.last.backgroundKind, 'template');
        final DocumentRow touched = (await docs.getDocument(notebook.id))!;
        expect(touched.updatedAt, greaterThan(beforeUpdated));
        expect(touched.type, 'notebook');

        final List<QueryRow> searchRows = await pdfSearchRows();
        expect(searchRows.length, 2);
        expect(searchRows[0].read<String>('content'), 'Birinci PDF metni');
        expect(searchRows[1].read<String>('content'), 'İkinci metin');

        // Aynı PDF sonuna eklenince medya yeniden kullanılır.
        engine.inspection = PdfInspection(
          pages: <PdfPageSpec>[
            fakePage(index: 0, width: 300, height: 400, text: 'Son ek'),
          ],
        );
        final List<PageRow> appended = await importer.insertPagesFromFile(
          notebook.id,
          bytes: kFakePdfBytes,
        );
        expect(appended.single.position, 3);
        expect(appended.single.backgroundMediaId, added[0].backgroundMediaId);
        expect((await db.select(db.mediaFiles).get()).length, 1);
        expect(
          (await pages.getPages(notebook.id)).map((PageRow p) => p.position),
          <int>[0, 1, 2, 3],
        );
      },
    );

    test('olmayan çapa/sayfa eklemez ve hatayı bildirir', () async {
      final DocumentRow notebook = await docs.createNotebook(
        const CreateNotebookInput(title: 'Çapa Testi'),
      );
      final int before = (await pages.getPages(notebook.id)).length;
      await expectLater(
        importer.insertPagesFromFile(
          notebook.id,
          anchor: PageAnchor.after,
          anchorPageId: 'olmayan-sayfa',
          bytes: kFakePdfBytes,
        ),
        throwsStateError,
      );
      expect(await pages.getPages(notebook.id), hasLength(before));
      expect(await db.select(db.mediaFiles).get(), isEmpty);
      await expectLater(
        importer.insertPagesFromFile('olmayan-belge', bytes: kFakePdfBytes),
        throwsStateError,
      );
      // Çöpteki belgeye ekleme yapılmaz.
      await docs.trash(<String>[notebook.id]);
      await expectLater(
        importer.insertPagesFromFile(notebook.id, bytes: kFakePdfBytes),
        throwsStateError,
      );
    });

    test('çapa sayfaya göre sonra ekleme sırası korunur', () async {
      engine.inspection = PdfInspection(
        pages: <PdfPageSpec>[fakePage(index: 0, text: 'x')],
      );
      final DocumentRow first = await importer.importPdf(
        bytes: kFakePdfBytes,
        fileName: 'bir.pdf',
      );
      final PageRow pdfPage = (await pages.getPages(first.id)).single;
      final DocumentRow notebook = await docs.createNotebook(
        const CreateNotebookInput(title: 'Sonra Ekle'),
      );
      final PageRow anchor = (await pages.getPages(notebook.id)).single;

      final List<PageRow> added = await importer.insertPagesFromFile(
        notebook.id,
        anchor: PageAnchor.after,
        anchorPageId: anchor.id,
        bytes: kFakePdfBytes,
      );
      final List<PageRow> ordered = await pages.getPages(notebook.id);
      expect(ordered.map((PageRow p) => p.id), <String>[
        anchor.id,
        added.single.id,
      ]);
      expect(pdfPage.backgroundMediaId, added.single.backgroundMediaId);
    });
  });
}
