import 'dart:io';

import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Override, Ref;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:x_notebook/app/providers.dart';
import 'package:x_notebook/core/pdf/pdf_models.dart';
import 'package:x_notebook/core/pdf/pdf_pick_service.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/media_repository.dart';
import 'package:x_notebook/data/repositories/page_repository.dart';
import 'package:x_notebook/features/editor/pdf_page_widgets.dart';
import 'package:x_notebook/features/pdf/pdf_export_service.dart';

import '../support/app_pump.dart';
import '../support/pdf_fakes.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(finder);
  await pumpUi(tester);
}

Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  String reason = 'öğe gelmedi',
}) async {
  await pumpUntil(
    tester,
    () async => finder.evaluate().isNotEmpty,
    reason: reason,
  );
  await tester.pump(const Duration(milliseconds: 350));
  await pumpUi(tester, frames: 4);
}

Future<void> waitUntil(
  WidgetTester tester,
  Future<bool> Function() condition, {
  String reason = 'koşul sağlanmadı',
}) async {
  await pumpUntil(tester, condition, reason: reason);
  await pumpUi(tester, frames: 4);
}

Finder menuButtonIn(String cardKey, String tooltip) {
  return find.descendant(
    of: find.byKey(ValueKey<String>(cardKey)),
    matching: find.byTooltip(tooltip),
  );
}

class M5Harness {
  M5Harness({
    required this.db,
    required this.engine,
    required this.picker,
    required this.exportService,
    required this.shareService,
    required this.linkService,
    required this.rasterizer,
    required this.tempRoot,
    required this.mediaRoot,
    required this.exportRoot,
    required this.clock,
  });

  final AppDatabase db;
  final FakePdfEngine engine;
  final FakePdfPickService picker;
  final FakeExportService exportService;
  final FakeShareService shareService;
  final FakePdfLinkService linkService;
  final FakePageRasterizer rasterizer;
  final Directory tempRoot;
  final Directory mediaRoot;
  final Directory exportRoot;
  final int Function() clock;

  Future<void> dispose() async {
    await db.close();
    if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
  }

  List<Override> overrides() {
    return <Override>[
      pdfEngineProvider.overrideWithValue(engine),
      pdfPickServiceProvider.overrideWithValue(picker),
      exportServiceProvider.overrideWithValue(exportService),
      shareServiceProvider.overrideWithValue(shareService),
      pdfLinkServiceProvider.overrideWithValue(linkService),
      mediaRootProvider.overrideWithValue(mediaRoot),
      exportRootProvider.overrideWithValue(exportRoot),
      pdfExportProvider.overrideWith(
        (Ref ref) => PdfExport(
          db,
          engine: engine,
          media: MediaRepository(db, clock: clock, mediaRoot: mediaRoot),
          outputDirectory: exportRoot,
          rasterizer: rasterizer,
          clock: clock,
        ),
      ),
    ];
  }
}

Future<M5Harness> pumpM5App(
  WidgetTester tester, {
  Size size = const Size(1440, 900),
  FakePdfEngine? engine,
}) async {
  final AppDatabase db = newTestDatabase();
  final FakePdfEngine pdfEngine = engine ?? FakePdfEngine();
  final FakePdfPickService picker = FakePdfPickService();
  final FakeExportService exportService = FakeExportService();
  final FakeShareService shareService = FakeShareService();
  final FakePdfLinkService linkService = FakePdfLinkService();
  final FakePageRasterizer rasterizer = FakePageRasterizer();
  final Directory tempRoot = Directory.systemTemp.createTempSync(
    'xnotebook_m5_widget_',
  );
  final Directory mediaRoot = Directory(p.join(tempRoot.path, 'media'));
  final Directory exportRoot = Directory(p.join(tempRoot.path, 'exports'));
  int now = testNowMs;
  int clock() {
    now += 10;
    return now;
  }

  final M5Harness harness = M5Harness(
    db: db,
    engine: pdfEngine,
    picker: picker,
    exportService: exportService,
    shareService: shareService,
    linkService: linkService,
    rasterizer: rasterizer,
    tempRoot: tempRoot,
    mediaRoot: mediaRoot,
    exportRoot: exportRoot,
    clock: clock,
  );
  await pumpLibraryApp(
    tester,
    db,
    size: size,
    clock: clock,
    overrides: harness.overrides(),
  );
  return harness;
}

Future<void> finishM5App(WidgetTester tester, M5Harness h) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await pumpUi(tester, frames: 4);
  await h.dispose();
}

Finder canvasByPage(String pageId) => find.descendant(
  of: find.byKey(ValueKey<String>('page-canvas-$pageId')),
  matching: find.byKey(const ValueKey<String>('ink-canvas')),
);

Future<void> drawStrokeOnPage(
  WidgetTester tester,
  String pageId, {
  List<Offset> logicalPoints = const <Offset>[
    Offset(80, 120),
    Offset(160, 150),
    Offset(240, 130),
  ],
}) async {
  final Rect rect = tester.getRect(canvasByPage(pageId));
  const Size a4 = Size(595.28, 841.89);
  Offset toScreen(Offset logical) => Offset(
    rect.left + logical.dx / a4.width * rect.width,
    rect.top + logical.dy / a4.height * rect.height,
  );
  final List<Offset> screen = logicalPoints.map(toScreen).toList();
  final TestGesture gesture = await tester.startGesture(
    screen.first,
    kind: PointerDeviceKind.stylus,
    pointer: 41,
  );
  for (int i = 1; i < screen.length; i++) {
    for (int s = 1; s <= 4; s++) {
      await gesture.moveTo(Offset.lerp(screen[i - 1], screen[i], s / 4)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
  }
  await gesture.up();
  await pumpUi(tester);
}

Future<void> openPdfDocumentViaNewMenu(WidgetTester tester, M5Harness h) async {
  h.engine.inspection = PdfInspection(
    pages: <PdfPageSpec>[
      fakePage(index: 0, text: 'İçe aktarılan PDF metni'),
      fakePage(index: 1, width: 841.89, height: 595.28, text: 'İkinci sayfa'),
    ],
  );
  h.picker.next = PickedPdf(bytes: kFakePdfBytes, name: 'Ders Notları.pdf');
  await tester.tap(find.text('Yeni'));
  await pumpUi(tester);
  await tester.tap(find.text('İçe aktar'));
  await pumpUi(tester);
  await waitFor(
    tester,
    find.byKey(const ValueKey<String>('ink-canvas')),
    reason: 'PDF belgesi editörde açılmadı',
  );
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('300 sayfalık PDF yalnız görünür tuvalleri oluşturur', (
    tester,
  ) async {
    final h = await pumpM5App(tester);
    h.engine.inspection = PdfInspection(
      pages: List.generate(300, (i) => fakePage(index: i)),
    );
    h.picker.next = PickedPdf(bytes: kFakePdfBytes, name: 'Kitap.pdf');
    await tester.tap(find.text('Yeni'));
    await pumpUi(tester);
    await tester.tap(find.text('İçe aktar'));
    await pumpUi(tester);
    final canvases = find.byKey(
      const ValueKey<String>('ink-canvas'),
      skipOffstage: false,
    );
    await waitFor(tester, canvases);
    expect((await h.db.select(h.db.pages).get()).length, 300);
    expect(canvases.evaluate().length, lessThan(6));
    expect(h.engine.renderCalls, lessThan(12));
    final center =
        tester.getRect(canvases.first).topCenter + const Offset(0, 240);
    await tester.longPressAt(center);
    await tester.pumpAndSettle();
    final a = await tester.startGesture(center - const Offset(100, 0));
    final b = await tester.startGesture(center + const Offset(100, 0));
    await tester.pump();
    await a.moveBy(const Offset(50, 0));
    await b.moveBy(const Offset(-50, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    final view = tester
        .widget<Transform>(find.byKey(const ValueKey('canvas-view-transform')))
        .transform;
    expect(view.entry(1, 1), closeTo(0.5, 0.01));
    expect(view.entry(1, 3), closeTo(0, 0.01));
    final gap =
        tester.getRect(canvases.at(1)).top -
        tester.getRect(canvases.first).bottom;
    expect(gap, inInclusiveRange(0, 5));
    await finishM5App(tester, h);
  });

  testWidgets(
    'S07 İçe aktar → PDF sayfaları, mürekkep/yapışkan not açıklaması ve salt okunur bağlantı',
    (WidgetTester tester) async {
      final M5Harness h = await pumpM5App(tester);
      h.engine.links = const <PdfLinkInfo>[
        PdfLinkInfo(
          url: 'https://example.com/tarif',
          rects: <PdfLinkRect>[
            PdfLinkRect(left: 0.1, top: 0.1, right: 0.55, bottom: 0.2),
          ],
        ),
        PdfLinkInfo(
          destinationPageIndex: 1,
          rects: <PdfLinkRect>[
            PdfLinkRect(left: 0.6, top: 0.1, right: 0.9, bottom: 0.2),
          ],
        ),
      ];
      await openPdfDocumentViaNewMenu(tester, h);
      expect(h.picker.calls, 1);

      final List<DocumentRow> documents = await h.db
          .select(h.db.documents)
          .get();
      expect(documents.length, 1);
      final DocumentRow doc = documents.single;
      expect(doc.type, 'pdf');
      expect(doc.title, 'Ders Notları');
      expect(doc.sourceMediaId, isNotNull);
      final PageRepository pageRepo = PageRepository(h.db, clock: h.clock);
      final List<PageRow> pages = await pageRepo.getPages(doc.id);
      expect(pages.length, 2);
      expect(pages[0].backgroundKind, 'pdf');
      expect(pages[1].backgroundKind, 'pdf');
      expect(pages[1].width, closeTo(841.89, 0.001));

      final List<QueryRow> searchRows = await h.db
          .customSelect("SELECT content FROM page_search WHERE source = 'pdf'")
          .get();
      expect(searchRows.length, 2);

      await waitFor(
        tester,
        find.byType(PdfPageBackground),
        reason: 'PDF arka planı çizilmedi',
      );
      expect(
        tester
            .widget<PdfPageBackground>(find.byType(PdfPageBackground).first)
            .pageIndex,
        0,
      );
      final scroll = tester
          .widget<ListView>(
            find.byKey(const ValueKey<String>('canvas-scroll-vertical')),
          )
          .controller!;
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await pumpUi(tester);
      expect(
        tester
            .widget<PdfPageBackground>(find.byType(PdfPageBackground).last)
            .pageIndex,
        1,
      );
      scroll.jumpTo(0);
      await pumpUi(tester);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => h.engine.renderCalls >= 2,
        reason: 'PDF sayfaları rasterleştirilmedi',
      );
      // Görsel kodlama motoru gerçek olay döngüsünde tamamlanır.
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(
          ValueKey<String>('pdf-page-image-${pages[0].backgroundMediaId!}-0'),
        ),
        reason: 'PDF sayfa görüntüsü çizilmedi',
      );

      // PDF sayfası üzerine kalemle çizim.
      await drawStrokeOnPage(tester, pages[0].id);
      await waitUntil(
        tester,
        () async => (await h.db.select(h.db.pageObjects).get()).any(
          (PageObjectRow o) => o.pageId == pages[0].id && o.kind == 'stroke',
        ),
        reason: 'PDF üzerine çizgi eklenmedi',
      );

      // PDF sayfasına yapışkan not.
      await tester.tap(find.byTooltip('Yapışkan notlar'));
      await pumpUi(tester);
      final Rect rect = tester.getRect(canvasByPage(pages[0].id));
      await tester.tapAt(rect.topLeft + const Offset(120, 260));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => (await h.db.select(h.db.pageObjects).get()).any(
          (PageObjectRow o) => o.pageId == pages[0].id && o.kind == 'sticky',
        ),
        reason: 'PDF sayfasına yapışkan not eklenmedi',
      );

      // Belge menüsünden salt okunur görünüm: PDF bağlantıları tıklanabilir olur.
      await tester.tap(find.byTooltip('Belge menüsü'));
      await pumpUi(tester);
      await tester.tap(find.text('Salt okunur görünüm'));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('read-only-pill')),
        reason: 'salt okunur görünüm açılmadı',
      );
      final String mediaId = pages[0].backgroundMediaId!;
      final Finder link = find.byKey(
        ValueKey<String>('pdf-link-${mediaId}_0_0'),
      );
      await waitFor(tester, link, reason: 'PDF bağlantısı görünmedi');
      await tester.tap(link);
      await waitUntil(
        tester,
        () async => h.linkService.opened.contains('https://example.com/tarif'),
        reason: 'PDF dış bağlantısı açılmadı',
      );

      // İkinci bağlantı belge içi sayfa hedefi; hata vermeden işlenir.
      final Finder internalLink = find.byKey(
        ValueKey<String>('pdf-link-${mediaId}_0_1'),
      );
      await tester.tap(internalLink);
      await pumpUi(tester);
      expect(find.text('Bağlantı açılamadı.'), findsNothing);
      expect(
        find.text('Bağlantılı sayfa bu belgede bulunamadı.'),
        findsNothing,
      );

      // 390 px dar düzende de taşma olmadan çizilir; paylaşım belge menüsünden erişilir.
      tester.view.physicalSize = const Size(390, 844);
      await pumpUi(tester);
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Paylaş ve dışa aktar'), findsNothing);
      await tester.tap(find.byTooltip('Belge menüsü'));
      await pumpUi(tester);
      expect(
        find.byKey(const ValueKey<String>('document-share-export')),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);
      await finishM5App(tester, h);
    },
  );

  testWidgets(
    'S23 İçe aktar: PDF sayfaları açık belgeye eklenir; hata durumunda sayfa eklenmez',
    (WidgetTester tester) async {
      final M5Harness h = await pumpM5App(tester);
      final DocumentRepository docs = DocumentRepository(h.db, clock: h.clock);
      final PageRepository pageRepo = PageRepository(h.db, clock: h.clock);
      final DocumentRow notebook = await docs.createNotebook(
        const CreateNotebookInput(title: 'Karışık Defter'),
      );
      final PageRow original = (await pageRepo.getPages(notebook.id)).single;
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(ValueKey<String>('doc-card-${notebook.id}')),
      );
      await tester.tap(find.byKey(ValueKey<String>('doc-card-${notebook.id}')));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('ink-canvas')),
        reason: 'defter açılmadı',
      );
      await waitFor(tester, find.byTooltip('Sayfa ekle'));

      h.engine.inspection = PdfInspection(
        pages: <PdfPageSpec>[
          fakePage(index: 0, text: 'Eklenen PDF metni'),
          fakePage(index: 1, width: 400, height: 500, text: 'İkinci ek'),
        ],
      );
      h.picker.next = PickedPdf(bytes: kFakePdfBytes, name: 'ek.pdf');
      await tester.tap(find.byTooltip('Sayfa ekle'));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('add-page-current-template')),
      );
      await tester.tap(find.text('İçe aktar'));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => (await pageRepo.getPages(notebook.id)).length == 3,
        reason: 'PDF sayfaları eklenmedi',
      );
      final List<PageRow> afterInsert = await pageRepo.getPages(notebook.id);
      expect(afterInsert[0].id, original.id);
      expect(afterInsert[1].backgroundKind, 'pdf');
      expect(afterInsert[2].backgroundKind, 'pdf');
      expect(afterInsert[1].width, closeTo(595.28, 0.001));
      expect(afterInsert[2].width, 400);
      expect(
        afterInsert[1].backgroundMediaId,
        afterInsert[2].backgroundMediaId,
      );
      await waitFor(
        tester,
        find.byType(PdfPageBackground),
        reason: 'eklenen PDF sayfası çizilmedi',
      );

      // Bozuk PDF seçimi yeni sayfa eklemez, hata şeridi gösterir.
      h.picker.next = PickedPdf(bytes: kFakePdfBytes, name: 'bozuk.pdf');
      h.engine.inspectError = Exception('bozuk');
      await tester.tap(find.byTooltip('Sayfa ekle'));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('add-page-current-template')),
      );
      await tester.tap(find.text('İçe aktar'));
      await waitFor(
        tester,
        find.textContaining('PDF açılamadı'),
        reason: 'hata şeridi görünmedi',
      );
      expect((await pageRepo.getPages(notebook.id)).length, 3);
      h.engine.inspectError = null;

      tester.view.physicalSize = const Size(390, 844);
      await pumpUi(tester);
      expect(tester.takeException(), isNull);
      await finishM5App(tester, h);
    },
  );

  testWidgets('S14 paylaş/dışa aktar ve S02 kart menüsü PDF eylemleri', (
    WidgetTester tester,
  ) async {
    final M5Harness h = await pumpM5App(tester);
    final DocumentRepository docs = DocumentRepository(h.db, clock: h.clock);
    final DocumentRow doc = await docs.createNotebook(
      const CreateNotebookInput(title: 'Rapor'),
    );
    await pumpUi(tester);
    await waitFor(tester, find.byKey(ValueKey<String>('doc-card-${doc.id}')));
    await tester.tap(find.byKey(ValueKey<String>('doc-card-${doc.id}')));
    await waitFor(
      tester,
      find.byKey(const ValueKey<String>('ink-canvas')),
      reason: 'editör açılmadı',
    );
    await waitFor(tester, find.byTooltip('Paylaş ve dışa aktar'));

    // S14 → cihaza kaydet, vektör biçimde.
    await tester.tap(find.byTooltip('Paylaş ve dışa aktar'));
    await pumpUi(tester);
    await waitFor(
      tester,
      find.byKey(const ValueKey<String>('share-export-save')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('share-export-save')));
    await waitFor(
      tester,
      find.byKey(const ValueKey<String>('pdf-export-dialog')),
    );
    expect(find.text('Düz PDF'), findsOneWidget);
    expect(find.text('Vektör PDF'), findsOneWidget);
    await tester.tap(find.text('Vektör PDF'));
    await pumpUi(tester);
    await tester.tap(find.byKey(const ValueKey<String>('pdf-export-confirm')));
    await waitUntil(
      tester,
      () async => h.exportService.fileNames.length == 1,
      reason: 'PDF kaydedilmedi',
    );
    expect(h.exportService.fileNames.single, 'Rapor.pdf');
    final List<int> savedBytes = h.exportService.payloads.single;
    expect(String.fromCharCodes(savedBytes.take(5)), '%PDF-');
    expect(
      h.rasterizer.fullPageCalls,
      0,
      reason: 'vektör modda tam sayfa raster yok',
    );
    expect(h.rasterizer.backgroundCalls, 1);
    await waitUntil(
      tester,
      () async => find
          .byKey(const ValueKey<String>('pdf-export-dialog'))
          .evaluate()
          .isEmpty,
      reason: 'dışa aktarma modalı kapanmadı',
    );
    await waitFor(tester, find.text('PDF cihaza kaydedildi.'));

    // S14 → paylaş.
    await tester.tap(find.byTooltip('Paylaş ve dışa aktar'));
    await pumpUi(tester);
    await waitFor(
      tester,
      find.byKey(const ValueKey<String>('share-export-share')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('share-export-share')));
    await waitFor(
      tester,
      find.byKey(const ValueKey<String>('pdf-export-dialog')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('pdf-export-confirm')));
    await waitUntil(
      tester,
      () async => h.shareService.paths.length == 1,
      reason: 'PDF paylaşılmadı',
    );
    expect(p.basename(h.shareService.paths.single), 'Rapor (1).pdf');
    expect(File(h.shareService.paths.single).existsSync(), isTrue);
    expect(h.shareService.texts.single, contains('Rapor'));
    await waitUntil(
      tester,
      () async => find
          .byKey(const ValueKey<String>('pdf-export-dialog'))
          .evaluate()
          .isEmpty,
      reason: 'paylaşım modalı kapanmadı',
    );

    // Kitaplığa dön, S02 kart menüsünden dışa aktar ve paylaş.
    await tester.tap(find.byTooltip('Kitaplığa dön'));
    await waitFor(
      tester,
      find.byKey(ValueKey<String>('doc-card-${doc.id}')),
      reason: 'kitaplığa dönülmedi',
    );
    final String cardKey = 'doc-card-${doc.id}';

    await tester.tap(menuButtonIn(cardKey, 'Belge seçenekleri'));
    await pumpUi(tester);
    await tester.tap(find.text('PDF olarak dışa aktar'));
    await waitFor(
      tester,
      find.byKey(const ValueKey<String>('pdf-export-dialog')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('pdf-export-confirm')));
    await waitUntil(
      tester,
      () async => h.exportService.fileNames.length == 2,
      reason: 'kart menüsünden kaydedilmedi',
    );
    expect(h.exportService.fileNames.last, 'Rapor (2).pdf');
    expect(h.rasterizer.fullPageCalls, greaterThan(0));
    await waitUntil(
      tester,
      () async => find
          .byKey(const ValueKey<String>('pdf-export-dialog'))
          .evaluate()
          .isEmpty,
      reason: 'kart menüsü modalı kapanmadı',
    );

    await tester.tap(menuButtonIn(cardKey, 'Belge seçenekleri'));
    await pumpUi(tester);
    await tester.tap(find.text('Paylaş...'));
    await waitFor(
      tester,
      find.byKey(const ValueKey<String>('pdf-export-dialog')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('pdf-export-confirm')));
    await waitUntil(
      tester,
      () async => h.shareService.paths.length == 2,
      reason: 'kart menüsünden paylaşılmadı',
    );
    expect(p.basename(h.shareService.paths.last), 'Rapor (3).pdf');
    await finishM5App(tester, h);
  });

  testWidgets(
    'PDF dışa aktarma hata durumu: sayfası olmayan belgede açıklayıcı hata, modal açık kalır',
    (WidgetTester tester) async {
      final M5Harness h = await pumpM5App(tester);
      final DocumentRepository docs = DocumentRepository(h.db, clock: h.clock);
      final PageRepository pageRepo = PageRepository(h.db, clock: h.clock);
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Boş Defter'),
      );
      final PageRow page = (await pageRepo.getPages(doc.id)).single;
      await pageRepo.deletePage(page.id);
      await pumpUi(tester);
      await waitFor(tester, find.byKey(ValueKey<String>('doc-card-${doc.id}')));
      await tester.tap(find.byKey(ValueKey<String>('doc-card-${doc.id}')));
      await waitFor(
        tester,
        find.byTooltip('Paylaş ve dışa aktar'),
        reason: 'boş belge editörü açılmadı',
      );
      await tester.tap(find.byTooltip('Paylaş ve dışa aktar'));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('share-export-save')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('share-export-save')));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('pdf-export-dialog')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('pdf-export-confirm')),
      );
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('pdf-export-error')),
        reason: 'hata mesajı gösterilmedi',
      );
      expect(find.textContaining('dışa aktarılacak sayfa yok'), findsOneWidget);
      expect(h.exportService.fileNames, isEmpty);
      expect(
        find.byKey(const ValueKey<String>('pdf-export-dialog')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey<String>('pdf-export-cancel')));
      await pumpUi(tester);
      expect(
        find.byKey(const ValueKey<String>('pdf-export-dialog')),
        findsNothing,
      );
      await finishM5App(tester, h);
    },
  );
}
