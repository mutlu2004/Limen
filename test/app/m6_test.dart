import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:x_notebook/app/providers.dart';
import 'package:x_notebook/core/pdf/pdf_models.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_content.dart';
import 'package:x_notebook/data/models/search_models.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/import_service.dart';
import 'package:x_notebook/data/repositories/media_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/page_repository.dart';
import 'package:x_notebook/data/repositories/search_repository.dart';
import 'package:x_notebook/data/repositories/tab_repository.dart';
import 'package:x_notebook/features/editor/canvas_overlay.dart';
import 'package:x_notebook/features/editor/page_sidebar.dart';

import '../support/app_pump.dart';
import '../support/pdf_fakes.dart';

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
  await tester.pump(const Duration(milliseconds: 250));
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

class M6Harness {
  M6Harness({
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
    ];
  }
}

M6Harness createM6Harness() {
  final AppDatabase db = newTestDatabase();
  final FakePdfEngine engine = FakePdfEngine();
  final FakePdfPickService picker = FakePdfPickService();
  final FakeExportService exportService = FakeExportService();
  final FakeShareService shareService = FakeShareService();
  final FakePdfLinkService linkService = FakePdfLinkService();
  final FakePageRasterizer rasterizer = FakePageRasterizer();
  final Directory tempRoot = Directory.systemTemp.createTempSync(
    'xnotebook_m6_widget_',
  );
  final Directory mediaRoot = Directory(p.join(tempRoot.path, 'media'));
  final Directory exportRoot = Directory(p.join(tempRoot.path, 'exports'));
  int now = testNowMs;
  int clock() {
    now += 10;
    return now;
  }

  return M6Harness(
    db: db,
    engine: engine,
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
}

Future<void> pumpM6App(
  WidgetTester tester,
  M6Harness h, {
  Size size = const Size(1440, 900),
  List<Override> extraOverrides = const <Override>[],
}) async {
  await pumpLibraryApp(
    tester,
    h.db,
    size: size,
    clock: h.clock,
    overrides: <Override>[...h.overrides(), ...extraOverrides],
  );
}

Future<void> finishM6App(WidgetTester tester, M6Harness h) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await pumpUi(tester, frames: 4);
  await h.dispose();
}

Finder searchFieldFinder() {
  return find.descendant(
    of: find.byKey(const ValueKey<String>('search-field')),
    matching: find.byType(TextField),
  );
}

Future<void> enterSearch(WidgetTester tester, String text) async {
  await tester.enterText(searchFieldFinder(), text);
  await tester.pump();
}

Future<void> openDoc(WidgetTester tester, String docId) async {
  await waitFor(tester, find.byKey(ValueKey<String>('doc-card-$docId')));
  await tester.tap(find.byKey(ValueKey<String>('doc-card-$docId')));
  await waitFor(
    tester,
    find.byKey(const ValueKey<String>('ink-canvas')),
    reason: 'editör açılmadı',
  );
}

Future<PageObjectRow> addTextBox(
  M6Harness h,
  String pageId,
  String text, {
  double y = 80,
}) {
  return ObjectRepository(h.db, clock: h.clock).addObject(
    pageId: pageId,
    kind: 'text',
    bounds: Rect.fromLTWH(40, y, 300, 56),
    props: TextBoxContent(text: text).toProps(),
  );
}

Future<PageObjectRow> addSticky(
  M6Harness h,
  String pageId,
  String text, {
  double y = 300,
}) {
  return ObjectRepository(h.db, clock: h.clock).addObject(
    pageId: pageId,
    kind: 'sticky',
    bounds: Rect.fromLTWH(40, y, 168, 168),
    props: StickyNoteContent(text: text).toProps(),
  );
}

Future<void> addInkStroke(M6Harness h, String pageId) {
  return ObjectRepository(h.db, clock: h.clock).addStroke(
    pageId,
    Float32List.fromList(<double>[
      80, 120, 1, 0,
      160, 150, 1, 16,
      240, 130, 1, 32,
    ]),
    const StrokeStyle(color: 0xFF1B1B1B, width: 4),
  );
}

CanvasOverlayPainter overlayPainter(WidgetTester tester, String pageId) {
  final Finder finder = find.descendant(
    of: find.byKey(ValueKey<String>('page-canvas-$pageId')),
    matching: find.byKey(const ValueKey<String>('canvas-overlay-layer')),
  );
  final CustomPaint paint = tester.widget<CustomPaint>(finder);
  return paint.painter! as CanvasOverlayPainter;
}

Future<String?> tabPageId(M6Harness h, String docId) async {
  final OpenTabRow? tab = await TabRepository(
    h.db,
    clock: h.clock,
  ).getTab(docId);
  return tab?.pageId;
}

class _ThrowingSearchRepository extends SearchRepository {
  _ThrowingSearchRepository(super.db);

  @override
  Stream<List<SearchHit>> watchSearchInDocument(
    String documentId,
    String query, {
    SearchSourceFilter filter = SearchSourceFilter.all,
  }) {
    return Stream<List<SearchHit>>.error(StateError('arama motoru hatası'));
  }

  @override
  Stream<SearchIndexStatus> watchIndexStatus(String documentId) {
    return Stream<SearchIndexStatus>.value(const SearchIndexStatus());
  }
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'S13 belge içi arama: boş durum, 150 ms gecikme, sonuçlar, kaynak filtresi, sayfaya atlama ve vurgu',
    (WidgetTester tester) async {
      final M6Harness h = createM6Harness();
      final DocumentRepository docs = DocumentRepository(h.db, clock: h.clock);
      final PageRepository pages = PageRepository(h.db, clock: h.clock);
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Arama Defteri'),
      );
      final PageRow page1 = (await pages.getPages(doc.id)).single;
      final PageRow page2 = await pages.insertPage(
        doc.id,
        anchor: PageAnchor.append,
      );
      final PageObjectRow textA = await addTextBox(
        h,
        page1.id,
        'Bütçe planı ve hedefler',
        y: 80,
      );
      final PageObjectRow stickyC = await addSticky(
        h,
        page2.id,
        'Alışveriş planı',
        y: 300,
      );
      await addTextBox(h, page2.id, 'Işık ölçümü raporu', y: 80);
      await addInkStroke(h, page1.id);
      await h.db.customStatement(
        "INSERT INTO page_search (page_id, document_id, source, content) "
        "VALUES (?, ?, 'ocr', ?)",
        <Object?>[page1.id, doc.id, 'Plan için el yazısı notu'],
      );

      await pumpM6App(tester, h);
      await openDoc(tester, doc.id);

      // Araç çubuğundaki arama düğmesi paneli açar; boş durum taze kopyadır.
      expect(find.byKey(const ValueKey<String>('editor-search-button')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('editor-search-button')));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('search-panel')),
        reason: 'arama paneli açılmadı',
      );
      expect(find.text('Ara'), findsWidgets);
      expect(find.text('Aradığın her şey tek yerde'), findsOneWidget);
      expect(
        find.text(
          'Bu belgedeki yazılı metinleri, el yazısını ve PDF içeriğini tara.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('search-filter-button')),
        findsOneWidget,
      );
      expect(find.text('Tüm Sonuçlar'), findsOneWidget);

      // Yazarken 150 ms gecikme boyunca iskelet görünür, hemen sonuç gelmez.
      await enterSearch(tester, 'PLAN');
      expect(
        find.byKey(const ValueKey<String>('search-skeleton')),
        findsOneWidget,
      );
      expect(find.byKey(ValueKey<String>('search-result-${page1.id}-typed')), findsNothing);
      expect(find.text('Aradığın her şey tek yerde'), findsNothing);

      await tester.pump(const Duration(milliseconds: 220));
      final Finder typedPage1 = find.byKey(
        ValueKey<String>('search-result-${page1.id}-typed'),
      );
      final Finder ocrPage1 = find.byKey(
        ValueKey<String>('search-result-${page1.id}-ocr'),
      );
      final Finder typedPage2 = find.byKey(
        ValueKey<String>('search-result-${page2.id}-typed'),
      );
      await waitFor(tester, typedPage2, reason: 'arama sonuçları gelmedi');
      expect(typedPage1, findsOneWidget);
      expect(ocrPage1, findsOneWidget);
      expect(find.text('3 sonuç'), findsOneWidget);
      expect(find.text('Sayfa 1'), findsWidgets);
      expect(find.text('Sayfa 2'), findsWidgets);
      expect(find.text('Yazılan metin'), findsWidgets);
      expect(find.text('El yazısı'), findsWidgets);

      // Eşleşen sözcük snippet içinde vurgulanır (kalın/accent span).
      final List<Text> snippetTexts = tester
          .widgetList<Text>(
            find.descendant(of: typedPage1, matching: find.byType(Text)),
          )
          .toList();
      final Text snippet = snippetTexts.firstWhere(
        (Text t) => t.textSpan != null,
      );
      final List<InlineSpan> spans = (snippet.textSpan! as TextSpan).children!;
      expect(
        spans.any(
          (InlineSpan s) =>
              (s as TextSpan).style?.fontWeight == FontWeight.w700 &&
              (s.text ?? '').toLowerCase().contains('plan'),
        ),
        isTrue,
      );
      expect(snippet.data ?? snippet.textSpan!.toPlainText(), contains('plan'));
      expect(find.textContaining('plan'), findsWidgets);

      // Mürekkepli sayfa OCR beklediği için "El yazısı taraması beklemede" görünür.
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('search-indexing-notice')),
        reason: 'OCR indeksleme uyarısı görünmedi',
      );
      expect(find.text('El yazısı taraması beklemede'), findsOneWidget);
      expect(find.text('1 sayfadaki el yazısı henüz aramaya dahil değil.'), findsOneWidget);

      // Sonuca dokun: sayfa 2 etkinleşir, eşleşen yapışkan not çerçevelenir.
      await tester.tap(typedPage2);
      await waitUntil(
        tester,
        () async {
          if (await tabPageId(h, doc.id) != page2.id) return false;
          final List<PageObjectRow> rows =
              overlayPainter(tester, page2.id).searchHighlightRows;
          return rows.length == 1 && rows.single.id == stickyC.id;
        },
        reason: 'sonuç sayfaya atlamadı ya da eşleşen nesne vurgulanmadı',
      );
      expect(
        overlayPainter(tester, page2.id).searchHighlightRows.single.id,
        isNot(textA.id),
      );

      // Kaynak filtresi: El yazısı yalnız OCR satırını bırakır, vurguyu temizler.
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-button')));
      await pumpUi(tester);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('search-filter-ocr')),
        reason: 'kaynak filtresi menüsü açılmadı',
      );
      expect(find.byKey(const ValueKey<String>('search-filter-all')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('search-filter-typed')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('search-filter-pdf')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('search-filter-ocr')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-ocr')));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async =>
            find.byKey(ValueKey<String>('search-result-${page1.id}-ocr')).evaluate().isNotEmpty &&
            find.byKey(ValueKey<String>('search-result-${page2.id}-typed')).evaluate().isEmpty,
        reason: 'El yazısı filtresi uygulanmadı',
      );
      expect(find.text('1 sonuç'), findsOneWidget);
      expect(typedPage1, findsNothing);
      expect(typedPage2, findsNothing);
      expect(
        overlayPainter(tester, page2.id).searchHighlightRows,
        isEmpty,
        reason: 'filtre değişince tuval vurgusu temizlenmedi',
      );

      // Eşleşme olmayan filtre: kopya, eylem ve tüm kaynaklara dönüş.
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-button')));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('search-filter-pdf')));
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-pdf')));
      await pumpUi(tester);
      await waitFor(tester, find.text('"PLAN" için sonuç yok'), reason: 'boş filtre sonucu görünmedi');
      expect(find.textContaining('PDF metni kaynağında eşleşme bulunamadı.'), findsOneWidget);
      expect(find.text('Tüm sonuçlarda ara'), findsOneWidget);
      await tester.tap(find.text('Tüm sonuçlarda ara'));
      await pumpUi(tester);
      await waitFor(tester, typedPage2, reason: 'tüm sonuçlara dönülemedi');
      expect(find.text('3 sonuç'), findsOneWidget);

      // Sonuç yok (tüm kaynaklar) → aramayı temizle → boş durum.
      await enterSearch(tester, 'zzzz');
      await tester.pump(const Duration(milliseconds: 220));
      await waitFor(tester, find.text('"zzzz" için sonuç yok'), reason: 'sonuç yok durumu görünmedi');
      expect(find.text('Aramayı temizle'), findsOneWidget);
      await tester.tap(find.text('Aramayı temizle'));
      await pumpUi(tester);
      await waitFor(tester, find.text('Aradığın her şey tek yerde'));
      expect(searchFieldFinder(), findsOneWidget);
      expect(tester.widget<TextField>(searchFieldFinder()).controller!.text, isEmpty);

      // Escape paneli kapatır; araç çubuğu düğmesi yeniden açar, X kapatır.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => find.byKey(const ValueKey<String>('search-panel')).evaluate().isEmpty,
        reason: 'Escape arama panelini kapatmadı',
      );
      await tester.tap(find.byKey(const ValueKey<String>('editor-search-button')));
      await waitFor(tester, find.byKey(const ValueKey<String>('search-panel')));
      expect(find.text('Aradığın her şey tek yerde'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('search-panel-close')));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => find.byKey(const ValueKey<String>('search-panel')).evaluate().isEmpty,
        reason: 'X düğmesi arama panelini kapatmadı',
      );

      // Sayfa paneli ile arama paneli birbirini dışlar.
      await tester.tap(find.byTooltip('Sayfa panelini aç'));
      await pumpUi(tester);
      expect(find.byType(PageSidebar), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('editor-search-button')));
      await waitFor(tester, find.byKey(const ValueKey<String>('search-panel')));
      expect(find.byType(PageSidebar), findsNothing);
      await tester.tap(find.byTooltip('Sayfa panelini aç'));
      await pumpUi(tester);
      expect(find.byType(PageSidebar), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('search-panel')), findsNothing);
      await tester.tap(find.byTooltip('Sayfa panelini kapat'));
      await pumpUi(tester);

      // Salt okunur görünümde de arama düğmesi/paneli çalışır; sonuç sayfaya atlar.
      await tester.tap(find.byTooltip('Belge menüsü'));
      await pumpUi(tester);
      await waitFor(tester, find.text('Salt okunur görünüm'));
      await tester.tap(find.text('Salt okunur görünüm'));
      await waitFor(tester, find.byKey(const ValueKey<String>('read-only-pill')));
      expect(find.byKey(const ValueKey<String>('editor-search-button')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('editor-search-button')));
      await waitFor(tester, find.byKey(const ValueKey<String>('search-panel')));
      await enterSearch(tester, 'plan');
      await tester.pump(const Duration(milliseconds: 220));
      await waitFor(tester, typedPage2, reason: 'salt okunurda arama sonuçları gelmedi');
      await tester.tap(typedPage1);
      await waitUntil(
        tester,
        () async {
          if (await tabPageId(h, doc.id) != page1.id) return false;
          final List<PageObjectRow> rows =
              overlayPainter(tester, page1.id).searchHighlightRows;
          return rows.isNotEmpty && rows.any((PageObjectRow r) => r.id == textA.id);
        },
        reason: 'salt okunurda sonuç sayfaya atlamadı',
      );
      expect(tester.takeException(), isNull);
      await finishM6App(tester, h);
    },
  );

  testWidgets(
    'S13 PDF metni araması: kaynak filtresi (PDF/Yazılan), sayfaya atlama ve eşleşme şeridi',
    (WidgetTester tester) async {
      final M6Harness h = createM6Harness();
      h.engine.inspection = PdfInspection(
        pages: <PdfPageSpec>[
          fakePage(index: 0, text: 'Yıllık bütçe raporu'),
          fakePage(
            index: 1,
            width: 841.89,
            height: 595.28,
            text: 'Uygulama planı ikinci sayfa',
          ),
        ],
      );
      final ImportService imports = ImportService(
        h.db,
        engine: h.engine,
        media: MediaRepository(h.db, clock: h.clock, mediaRoot: h.mediaRoot),
        clock: h.clock,
      );
      final DocumentRow pdfDoc = await imports.importPdf(
        bytes: kFakePdfBytes,
        fileName: 'Ders.pdf',
        title: 'Ders PDF',
      );
      final PageRepository pages = PageRepository(h.db, clock: h.clock);
      final List<PageRow> pdfPages = await pages.getPages(pdfDoc.id);
      final PageObjectRow typedNote = await addTextBox(
        h,
        pdfPages[0].id,
        'Plan notu',
        y: 80,
      );

      await pumpM6App(tester, h);
      await openDoc(tester, pdfDoc.id);
      await waitFor(tester, find.byTooltip('Paylaş ve dışa aktar'));

      await tester.tap(find.byKey(const ValueKey<String>('editor-search-button')));
      await waitFor(tester, find.byKey(const ValueKey<String>('search-panel')));
      await enterSearch(tester, 'plan');
      await tester.pump(const Duration(milliseconds: 220));
      final Finder typedTile = find.byKey(
        ValueKey<String>('search-result-${pdfPages[0].id}-typed'),
      );
      final Finder pdfTile = find.byKey(
        ValueKey<String>('search-result-${pdfPages[1].id}-pdf'),
      );
      await waitFor(tester, pdfTile, reason: 'PDF metin sonucu gelmedi');
      expect(typedTile, findsOneWidget);
      expect(find.text('2 sonuç'), findsOneWidget);

      // Önce sayfa 1'deki yazılı metin, sonra sayfa 2'deki PDF metni sıralanır.
      expect(
        tester.getTopLeft(typedTile).dy,
        lessThan(tester.getTopLeft(pdfTile).dy),
      );

      // PDF sonucuna dokun: sayfa 2'ye atlar ve tuvalde eşleşme şeridi çıkar.
      await tester.tap(pdfTile);
      await waitUntil(
        tester,
        () async => await tabPageId(h, pdfDoc.id) == pdfPages[1].id,
        reason: 'PDF sonucu sayfa 2ye atlamadı',
      );
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('search-match-chip')),
        reason: 'PDF eşleşme şeridi görünmedi',
      );
      final Finder chip = find.byKey(const ValueKey<String>('search-match-chip'));
      expect(
        find.descendant(of: chip, matching: find.textContaining('PDF metni')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: chip, matching: find.textContaining('Sayfa 2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: chip, matching: find.textContaining('planı')),
        findsOneWidget,
      );
      expect(
        overlayPainter(tester, pdfPages[1].id).searchHighlightRows,
        isEmpty,
      );

      // PDF metni filtresi yalnız PDF sonucunu bırakır.
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-button')));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('search-filter-pdf')));
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-pdf')));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async =>
            pdfTile.evaluate().isNotEmpty && typedTile.evaluate().isEmpty,
        reason: 'PDF filtresi uygulanmadı',
      );
      expect(find.text('1 sonuç'), findsOneWidget);

      // Yazılan metin filtresi yazılı sonucu gösterir; sayfa 1'e atlar ve
      // eşleşen metin kutusunu vurgular.
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-button')));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('search-filter-typed')));
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-typed')));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async =>
            typedTile.evaluate().isNotEmpty && pdfTile.evaluate().isEmpty,
        reason: 'Yazılan metin filtresi uygulanmadı',
      );
      await tester.tap(typedTile);
      await waitUntil(
        tester,
        () async {
          if (await tabPageId(h, pdfDoc.id) != pdfPages[0].id) return false;
          final List<PageObjectRow> rows =
              overlayPainter(tester, pdfPages[0].id).searchHighlightRows;
          return rows.length == 1 && rows.single.id == typedNote.id;
        },
        reason: 'yazılı sonuç sayfa 1e atlamadı ya da metin vurgulanmadı',
      );
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('search-match-chip')), findsNothing);

      // El yazısı filtresinde sonuç yok; kopya kaynak adını söyler.
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-button')));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('search-filter-ocr')));
      await tester.tap(find.byKey(const ValueKey<String>('search-filter-ocr')));
      await pumpUi(tester);
      await waitFor(tester, find.text('"plan" için sonuç yok'));
      expect(find.textContaining('El yazısı kaynağında eşleşme bulunamadı.'), findsOneWidget);
      await tester.tap(find.text('Tüm sonuçlarda ara'));
      await pumpUi(tester);
      await waitFor(tester, pdfTile, reason: 'tüm sonuçlara dönülemedi');
      expect(find.text('2 sonuç'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await finishM6App(tester, h);
    },
  );

  testWidgets(
    'S13 390 px dar düzen: arama belge menüsünden açılır, panel tuvali örter, sonuçta kapanıp sayfaya atlar',
    (WidgetTester tester) async {
      final M6Harness h = createM6Harness();
      final DocumentRepository docs = DocumentRepository(h.db, clock: h.clock);
      final PageRepository pages = PageRepository(h.db, clock: h.clock);
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Dar Arama'),
      );
      final PageRow page1 = (await pages.getPages(doc.id)).single;
      final PageRow page2 = await pages.insertPage(
        doc.id,
        anchor: PageAnchor.append,
      );
      await addTextBox(h, page1.id, 'Plan ilk sayfa', y: 80);
      final PageObjectRow text2 = await addTextBox(
        h,
        page2.id,
        'İkinci sayfa plan notu',
        y: 80,
      );

      await pumpM6App(tester, h, size: const Size(390, 844));
      await openDoc(tester, doc.id);
      expect(tester.takeException(), isNull);

      // Dar düzende araç çubuğunda arama düğmesi yerine belge menüsünde satır.
      expect(find.byKey(const ValueKey<String>('editor-search-button')), findsNothing);
      expect(find.byTooltip('Diğer araçlar'), findsOneWidget);
      expect(find.byTooltip('Lasso'), findsOneWidget);
      expect(find.byTooltip('Kalem'), findsOneWidget);
      expect(find.byTooltip('Silgi'), findsOneWidget);

      await tester.tap(find.byTooltip('Belge menüsü'));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('document-search')));
      expect(find.text('Belgede ara'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('document-search')));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('search-panel')),
        reason: 'dar düzende arama paneli açılmadı',
      );
      final Rect panelRect = tester.getRect(
        find.byKey(const ValueKey<String>('search-panel')),
      );
      expect(panelRect.width, lessThanOrEqualTo(340));
      expect(panelRect.right, lessThanOrEqualTo(390));
      expect(tester.takeException(), isNull);

      await enterSearch(tester, 'plan');
      await tester.pump(const Duration(milliseconds: 220));
      final Finder page2Tile = find.byKey(
        ValueKey<String>('search-result-${page2.id}-typed'),
      );
      await waitFor(tester, page2Tile, reason: 'dar düzende sonuç gelmedi');
      expect(find.text('2 sonuç'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Sonuca dokun: panel kapanır, sayfa 2 etkinleşir ve vurgu kalır.
      await tester.tap(page2Tile);
      await waitUntil(
        tester,
        () async {
          if (find.byKey(const ValueKey<String>('search-panel')).evaluate().isNotEmpty) {
            return false;
          }
          if (await tabPageId(h, doc.id) != page2.id) return false;
          final List<PageObjectRow> rows =
              overlayPainter(tester, page2.id).searchHighlightRows;
          return rows.length == 1 && rows.single.id == text2.id;
        },
        reason: 'dar düzende sonuç sayfaya atlamadı ya da panel kapanmadı',
      );
      expect(tester.takeException(), isNull);

      // Yeniden açınca sorgu sıfırdan başlar (boş durum) ve Escape kapatır.
      await tester.tap(find.byTooltip('Belge menüsü'));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('document-search')));
      await tester.tap(find.byKey(const ValueKey<String>('document-search')));
      await waitFor(tester, find.byKey(const ValueKey<String>('search-panel')));
      expect(find.text('Aradığın her şey tek yerde'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => find.byKey(const ValueKey<String>('search-panel')).evaluate().isEmpty,
        reason: 'dar düzende Escape paneli kapatmadı',
      );
      expect(tester.takeException(), isNull);
      await finishM6App(tester, h);
    },
  );

  testWidgets(
    'S13 hata durumu: arama motoru hata verince açıklayıcı boş durum ve tekrar dene',
    (WidgetTester tester) async {
      final M6Harness h = createM6Harness();
      final DocumentRepository docs = DocumentRepository(h.db, clock: h.clock);
      final PageRepository pages = PageRepository(h.db, clock: h.clock);
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Hatalı Arama'),
      );
      final PageRow page = (await pages.getPages(doc.id)).single;
      await addTextBox(h, page.id, 'plan metni', y: 80);

      await pumpM6App(
        tester,
        h,
        extraOverrides: <Override>[
          searchRepositoryProvider.overrideWithValue(
            _ThrowingSearchRepository(h.db),
          ),
        ],
      );
      await openDoc(tester, doc.id);
      await tester.tap(find.byKey(const ValueKey<String>('editor-search-button')));
      await waitFor(tester, find.byKey(const ValueKey<String>('search-panel')));
      await enterSearch(tester, 'plan');
      await tester.pump(const Duration(milliseconds: 220));
      await waitFor(tester, find.text('Arama tamamlanamadı'), reason: 'hata durumu görünmedi');
      expect(find.textContaining('Bu belgedeki metin taranamadı.'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsOneWidget);
      await tester.tap(find.text('Tekrar dene'));
      await pumpUi(tester);
      await waitFor(tester, find.text('Arama tamamlanamadı'));
      expect(tester.takeException(), isNull);
      await finishM6App(tester, h);
    },
  );

  testWidgets(
    'S13 canlı sonuçlar: panel açıkken metin değişince liste kendiliğinden güncellenir',
    (WidgetTester tester) async {
      final M6Harness h = createM6Harness();
      final DocumentRepository docs = DocumentRepository(h.db, clock: h.clock);
      final PageRepository pages = PageRepository(h.db, clock: h.clock);
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Canlı Arama'),
      );
      final PageRow page = (await pages.getPages(doc.id)).single;
      final PageObjectRow text = await addTextBox(
        h,
        page.id,
        'ilk hedef',
        y: 80,
      );

      await pumpM6App(tester, h);
      await openDoc(tester, doc.id);
      await tester.tap(find.byKey(const ValueKey<String>('editor-search-button')));
      await waitFor(tester, find.byKey(const ValueKey<String>('search-panel')));
      await enterSearch(tester, 'hedef');
      await tester.pump(const Duration(milliseconds: 220));
      final Finder result = find.byKey(
        ValueKey<String>('search-result-${page.id}-typed'),
      );
      await waitFor(tester, result, reason: 'ilk sonuç gelmedi');

      final ObjectRepository objects = ObjectRepository(h.db, clock: h.clock);
      await objects.setText(text.id, 'artık farklı konu');
      await waitFor(
        tester,
        find.text('"hedef" için sonuç yok'),
        reason: 'metin değişince sonuç kendiliğinden kaybolmadı',
      );
      expect(result, findsNothing);

      await objects.setText(text.id, 'yeni hedef notu');
      await waitFor(
        tester,
        result,
        reason: 'metin yeniden yazılınca sonuç kendiliğinden gelmedi',
      );
      expect(find.text('1 sonuç'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await finishM6App(tester, h);
    },
  );
}
