import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/pdf/pdf_export_mode.dart';
import 'package:x_notebook/core/pdf/pdf_models.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_content.dart';
import 'package:x_notebook/data/models/shape_style.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/import_service.dart';
import 'package:x_notebook/data/repositories/media_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/page_repository.dart';
import 'package:x_notebook/features/pdf/pdf_export_service.dart';
import 'package:x_notebook/features/pdf/pdf_page_rasterizer.dart';

import '../support/pdf_fakes.dart';
import '../support/test_database.dart';

int _countPages(Uint8List bytes) {
  final String text = latin1.decode(bytes, allowInvalid: true);
  return RegExp(r'/Type\s*/Page\b').allMatches(text).length;
}

bool _containsAscii(Uint8List bytes, String pattern) {
  final String text = latin1.decode(bytes, allowInvalid: true);
  return text.contains(pattern);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late DocumentRepository docs;
  late PageRepository pages;
  late ObjectRepository objects;
  late MediaRepository media;
  late FakePdfEngine engine;
  late FakePageRasterizer rasterizer;
  late ImportService importer;
  late PdfExport exporter;
  late Directory tempRoot;
  late Directory mediaRoot;
  late Directory exportRoot;
  late int fakeNow;

  int tick() {
    fakeNow += 10;
    return fakeNow;
  }

  setUp(() {
    fakeNow = DateTime.utc(2026, 12, 24, 13).millisecondsSinceEpoch;
    db = createMemoryDatabase();
    docs = DocumentRepository(db, clock: tick);
    pages = PageRepository(db, clock: tick);
    objects = ObjectRepository(db, clock: tick);
    tempRoot = Directory.systemTemp.createTempSync('xnotebook_export_');
    mediaRoot = Directory(p.join(tempRoot.path, 'media'));
    exportRoot = Directory(p.join(tempRoot.path, 'exports'));
    media = MediaRepository(db, clock: tick, mediaRoot: mediaRoot);
    engine = FakePdfEngine();
    rasterizer = FakePageRasterizer();
    importer = ImportService(db, engine: engine, media: media, clock: tick);
    exporter = PdfExport(
      db,
      engine: engine,
      media: media,
      outputDirectory: exportRoot,
      rasterizer: rasterizer,
      clock: tick,
    );
  });

  tearDown(() async {
    await db.close();
    if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
  });

  Future<PageRow> seedRichNotebook() async {
    final DocumentRow doc = await docs.createNotebook(
      const CreateNotebookInput(title: 'Zengin Defter'),
    );
    final PageRow page = (await pages.getPages(doc.id)).single;

    await objects.addObject(
      pageId: page.id,
      kind: 'stroke',
      bounds: const Rect.fromLTWH(60, 80, 220, 80),
      props: const StrokeStyle(
        tool: 'pen',
        color: 0xFF1B1B1B,
        width: 4,
      ).toJson(),
      ink: inkToBytes(
        encodeInkPoints(<InkPoint>[
          const InkPoint(x: 60, y: 80, pressure: 0.5, tMs: 0),
          const InkPoint(x: 180, y: 100, pressure: 0.8, tMs: 16),
          const InkPoint(x: 280, y: 160, pressure: 0.6, tMs: 32),
        ]),
      ),
    );
    await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(80, 220, 180, 120),
      props: const ShapeStyle(
        shape: 'rect',
        strokeColor: 0xFF2563A6,
        fillColor: 0x332563A6,
        strokeWidth: 3,
        dash: true,
      ).toJson(),
    );
    await objects.addObject(
      pageId: page.id,
      kind: 'text',
      bounds: const Rect.fromLTWH(70, 380, 300, 80),
      props: const TextBoxContent(
        text: 'Türkçe not: ğüşiöç İI',
        fontSize: 22,
        bold: true,
        align: 'center',
        color: 0xFFB3261E,
        highlightColor: 0xFFFFE45C,
        pinned: true,
      ).toProps(),
    );
    await objects.addObject(
      pageId: page.id,
      kind: 'sticky',
      bounds: const Rect.fromLTWH(340, 520, 168, 168),
      props: const StickyNoteContent(
        text: 'Yapışkan not içeriği',
        colorKey: 'yellow',
      ).toProps(),
    );
    final MediaFileRow image = await media.importImage(bytes: kTinyPng);
    await objects.addObject(
      pageId: page.id,
      kind: 'image',
      bounds: const Rect.fromLTWH(100, 560, 160, 120),
      props: const ImageContent().toProps(),
      mediaId: image.id,
    );
    await objects.addObject(
      pageId: page.id,
      kind: 'element',
      bounds: const Rect.fromLTWH(420, 120, 112, 112),
      props: const ElementContent(
        packKey: 'notlar',
        elementKey: 'yildiz',
      ).toProps(),
    );
    return page;
  }

  test('şablon defteri flattened ve vector PDF olarak dışa aktarılır', () async {
    await seedRichNotebook();

    final Uint8List flattened = await exporter.buildPdfBytes(
      (await db.select(db.documents).get()).single.id,
      PdfExportMode.flattened,
    );
    expect(latin1.decode(flattened.sublist(0, 5)), '%PDF-');
    expect(_countPages(flattened), 1);
    expect(
      _containsAscii(flattened, '/Image'),
      isTrue,
      reason: 'flattened sayfa görüntüsü PDF içine gömülür',
    );
    expect(rasterizer.backgroundCalls, 1);
    expect(rasterizer.fullPageCalls, 1);
    expect(rasterizer.elementCalls, 0, reason: 'flattened çıkartmayı sayfayla rasterleştirir');

    final Uint8List vector = await exporter.buildPdfBytes(
      (await db.select(db.documents).get()).single.id,
      PdfExportMode.vector,
    );
    expect(latin1.decode(vector.sublist(0, 5)), '%PDF-');
    expect(_countPages(vector), 1);
    expect(_containsAscii(vector, '/Image'), isTrue);
    expect(_containsAscii(vector, '/FontFile2'), isTrue, reason: 'Noto Sans gömülü');
    expect(rasterizer.backgroundCalls, 2);
    expect(rasterizer.fullPageCalls, 1, reason: 'vector modda tam sayfa raster yok');
    expect(rasterizer.elementCalls, 1);
    expect(vector.length, isNot(equals(flattened.length)));
  });

  test('PDF belgesi içe aktarılır, arka planı çizilir ve açıklamalarla dışa aktarılır', () async {
    engine.inspection = PdfInspection(
      pages: <PdfPageSpec>[
        fakePage(index: 0, text: 'Tarif metni'),
        fakePage(index: 1, width: 841.89, height: 595.28, text: 'İkinci sayfa'),
      ],
    );
    final DocumentRow doc = await importer.importPdf(
      bytes: kFakePdfBytes,
      fileName: 'Tarif.pdf',
    );
    final List<PageRow> docPages = await pages.getPages(doc.id);
    await objects.addObject(
      pageId: docPages[0].id,
      kind: 'text',
      bounds: const Rect.fromLTWH(40, 40, 220, 40),
      props: const TextBoxContent(text: 'Kendi notum', fontSize: 18).toProps(),
    );
    await objects.addObject(
      pageId: docPages[1].id,
      kind: 'stroke',
      bounds: const Rect.fromLTWH(10, 10, 90, 50),
      props: const StrokeStyle(
        tool: 'highlighter',
        color: 0xFFFFE66D,
        width: 18,
        opacity: 0.38,
      ).toJson(),
      ink: inkToBytes(
        encodeInkPoints(<InkPoint>[
          const InkPoint(x: 10, y: 10, pressure: 0.7, tMs: 0),
          const InkPoint(x: 100, y: 60, pressure: 0.7, tMs: 16),
        ]),
      ),
    );

    final Uint8List vector = await exporter.buildPdfBytes(
      doc.id,
      PdfExportMode.vector,
    );
    expect(_countPages(vector), 2);
    expect(engine.renderCalls, 2);
    expect(engine.renderScales, everyElement(closeTo(1.6, 0.001)));
    expect(rasterizer.requests.length, 2);
    for (final PageRasterRequest request in rasterizer.requests) {
      expect(request.pdfRaster, isNotNull);
      expect(request.page.backgroundKind, 'pdf');
    }
    expect(rasterizer.requests[0].page.width, closeTo(595.28, 0.001));
    expect(rasterizer.requests[1].page.width, closeTo(841.89, 0.001));
    expect(_containsAscii(vector, '/FontFile2'), isTrue);

    final Uint8List flattened = await exporter.buildPdfBytes(
      doc.id,
      PdfExportMode.flattened,
    );
    expect(_countPages(flattened), 2);
    expect(rasterizer.fullPageCalls, 2);
    expect(latin1.decode(flattened.sublist(0, 5)), '%PDF-');
  });

  test('export dosya adını temizler, çakışmada (1) ekler ve baytları yazar', () async {
    final DocumentRow doc = await docs.createNotebook(
      const CreateNotebookInput(title: 'Rapor'),
    );
    final File first = await exporter.export(
      doc.id,
      PdfExportMode.flattened,
    );
    final File second = await exporter.export(
      doc.id,
      PdfExportMode.flattened,
    );
    expect(p.basename(first.path), 'Rapor.pdf');
    expect(p.basename(second.path), 'Rapor (1).pdf');
    expect(first.existsSync(), isTrue);
    expect(second.existsSync(), isTrue);
    expect(latin1.decode(first.readAsBytesSync().sublist(0, 5)), '%PDF-');

    final DocumentRow renamed = await docs.rename(doc.id, 'A/B:C*?');
    final File cleaned = await exporter.export(
      renamed.id,
      PdfExportMode.vector,
    );
    expect(p.basename(cleaned.path), 'A_B_C__.pdf');
  });

  test('sayfası olmayan belge ve kaynağı kaybolmuş PDF hata verir', () async {
    final DocumentRow emptyDoc = await docs.createNotebook(
      const CreateNotebookInput(title: 'Boş'),
    );
    final PageRow onlyPage = (await pages.getPages(emptyDoc.id)).single;
    await pages.deletePage(onlyPage.id);
    await expectLater(
      exporter.buildPdfBytes(emptyDoc.id, PdfExportMode.flattened),
      throwsA(
        isA<StateError>().having(
          (StateError e) => e.message,
          'message',
          contains('sayfa yok'),
        ),
      ),
    );

    final DocumentRow pdfDoc = await importer.importPdf(
      bytes: kFakePdfBytes,
      fileName: 'kaynak.pdf',
    );
    final MediaFileRow row = (await media.getById(pdfDoc.sourceMediaId!))!;
    final File file = File(media.filePathFor(row)!);
    expect(file.existsSync(), isTrue);
    file.deleteSync();
    await expectLater(
      exporter.buildPdfBytes(pdfDoc.id, PdfExportMode.vector),
      throwsA(
        isA<StateError>().having(
          (StateError e) => e.message,
          'message',
          contains('PDF kaynağı bulunamadı'),
        ),
      ),
    );
  });
}
