import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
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

import '../support/pdf_fakes.dart';
import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late DocumentRepository docs;
  late PageRepository pages;
  late ObjectRepository objects;
  late SearchRepository search;
  late int fakeNow;

  int tick() {
    fakeNow += 10;
    return fakeNow;
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 60));

  setUp(() {
    fakeNow = DateTime.utc(2026, 12, 24, 12).millisecondsSinceEpoch;
    db = createMemoryDatabase();
    docs = DocumentRepository(db, clock: tick);
    pages = PageRepository(db, clock: tick);
    objects = ObjectRepository(db, clock: tick);
    search = SearchRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<DocumentRow> newDoc(String title) =>
      docs.createNotebook(CreateNotebookInput(title: title));

  Future<PageObjectRow> addText(
    String pageId,
    String text, {
    double y = 80,
    String? asKind,
  }) {
    return objects.addObject(
      pageId: pageId,
      kind: asKind ?? 'text',
      bounds: Rect.fromLTWH(40, y, 300, 56),
      props: asKind == 'sticky'
          ? StickyNoteContent(text: text).toProps()
          : TextBoxContent(text: text).toProps(),
    );
  }

  Future<void> insertSearchRow({
    required String pageId,
    required String documentId,
    required String source,
    required String content,
  }) {
    return db.customStatement(
      'INSERT INTO page_search (page_id, document_id, source, content) '
      'VALUES (?, ?, ?, ?)',
      <Object?>[pageId, documentId, source, content],
    );
  }

  group('SearchRepository (#32) — belge içi FTS5 arama', () {
    test('yazılan metin + yapışkan not aranır; snippet eşleşmeyi vurgular', () async {
      final DocumentRow doc = await newDoc('Arama Defteri');
      final PageRow page1 = (await pages.getPages(doc.id)).single;
      final PageRow page2 = await pages.insertPage(doc.id, anchor: PageAnchor.append);

      await addText(page1.id, 'Bütçe planı ve hedefler', y: 80);
      await addText(page1.id, 'Alışveriş planı', y: 200, asKind: 'sticky');
      await addText(page2.id, 'Işık ölçümü raporu', y: 80);

      final List<SearchHit> planHits = await search.searchInDocument(doc.id, 'plan');
      expect(planHits.map((SearchHit h) => h.pagePosition), <int>[0]);
      final SearchHit hit = planHits.single;
      expect(hit.pageNumber, 1);
      expect(hit.source, 'typed');
      expect(hit.sourceLabel, 'Yazılan metin');
      expect(hit.pageId, page1.id);

      // Snippet, eşleşen sözcüğü ayrı bir vurgulu parça olarak döndürür.
      final List<SearchTextPart> matched = hit.parts
          .where((SearchTextPart p) => p.matched)
          .toList();
      expect(matched, isNotEmpty);
      expect(
        matched.any((SearchTextPart p) => p.text.toLowerCase().contains('plan')),
        isTrue,
      );
      expect(hit.snippetText.toLowerCase(), contains('plan'));

      // Türkçe büyük harf ve i/ı / diyakritik varyantları eşleşir.
      expect(
        (await search.searchInDocument(doc.id, 'ISIK')).map((SearchHit h) => h.pageNumber),
        <int>[2],
      );
      expect(
        (await search.searchInDocument(doc.id, 'isik')).map((SearchHit h) => h.pageNumber),
        <int>[2],
      );
      expect(
        (await search.searchInDocument(doc.id, 'BÜTÇE')).map((SearchHit h) => h.pageNumber),
        <int>[1],
      );
      expect(
        (await search.searchInDocument(doc.id, 'alisveris')).map((SearchHit h) => h.pageNumber),
        <int>[1],
      );
    });

    test('aynı terim birden çok sayfada sayfa sırasıyla döner; önek çalışır', () async {
      final DocumentRow doc = await newDoc('Sıralı Arama');
      final PageRow page1 = (await pages.getPages(doc.id)).single;
      final PageRow page2 = await pages.insertPage(doc.id, anchor: PageAnchor.append);
      final PageRow page3 = await pages.insertPage(doc.id, anchor: PageAnchor.append);

      await addText(page3.id, 'Planlama notları');
      await addText(page1.id, 'Plan taslağı');
      await addText(page2.id, 'Plandan sapma yok');

      final List<SearchHit> hits = await search.searchInDocument(doc.id, 'plan');
      expect(hits.map((SearchHit h) => h.pageNumber), <int>[1, 2, 3]);
      expect(hits.map((SearchHit h) => h.pageId), <String>[page1.id, page2.id, page3.id]);
      // "plan" öneki "planlama", "taslağı", "plandan" sözcüklerini yakalar.
      final List<SearchHit> exact = await search.searchInDocument(doc.id, 'planlama');
      expect(exact.map((SearchHit h) => h.pageNumber), <int>[3]);
    });

    test('FTS5 operatörleri/noktalama güvenli; yalnız noktalama sonuçsuz', () async {
      final DocumentRow doc = await newDoc('Güvenli Sorgu');
      final PageRow page = (await pages.getPages(doc.id)).single;
      await addText(page.id, 'Çözüm raporu: kalp ve damar');

      expect((await search.searchInDocument(doc.id, 'ÇÖZÜM')).length, 1);
      expect((await search.searchInDocument(doc.id, 'cozum')).length, 1);
      expect((await search.searchInDocument(doc.id, '"kalp"')).length, 1);
      expect((await search.searchInDocument(doc.id, 'kalp -damar')).length, 1);
      expect(await search.searchInDocument(doc.id, 'kalp OR (a*) NEAR'), isEmpty);
      expect(await search.searchInDocument(doc.id, '   '), isEmpty);
      expect(await search.searchInDocument(doc.id, '?!*()'), isEmpty);
      expect(await search.searchInDocument(doc.id, 'kalp AND yok'), isEmpty);
    });

    test('kaynak filtresi (typed/pdf/ocr) ve belge izolasyonu', () async {
      final DocumentRow docA = await newDoc('Belge A');
      final DocumentRow docB = await newDoc('Belge B');
      final PageRow pageA = (await pages.getPages(docA.id)).single;
      final PageRow pageB = (await pages.getPages(docB.id)).single;

      await addText(pageA.id, 'ortak kelime yazılı');
      await addText(pageB.id, 'ortak kelime başka belge');
      await insertSearchRow(
        pageId: pageA.id,
        documentId: docA.id,
        source: 'pdf',
        content: 'ortak pdf metni',
      );
      await insertSearchRow(
        pageId: pageA.id,
        documentId: docA.id,
        source: 'ocr',
        content: 'ortak el yazısı',
      );

      final List<SearchHit> all = await search.searchInDocument(docA.id, 'ortak');
      expect(all.map((SearchHit h) => h.source), <String>['typed', 'pdf', 'ocr']);
      expect(all.map((SearchHit h) => h.sourceLabel), <String>[
        'Yazılan metin',
        'PDF metni',
        'El yazısı',
      ]);
      expect(all.every((SearchHit h) => h.pageId == pageA.id), isTrue);

      final List<SearchHit> typed = await search.searchInDocument(
        docA.id,
        'ortak',
        filter: SearchSourceFilter.typed,
      );
      expect(typed.map((SearchHit h) => h.source), <String>['typed']);
      final List<SearchHit> pdf = await search.searchInDocument(
        docA.id,
        'ortak',
        filter: SearchSourceFilter.pdf,
      );
      expect(pdf.map((SearchHit h) => h.source), <String>['pdf']);
      expect(pdf.single.sourceLabel, 'PDF metni');
      final List<SearchHit> ocr = await search.searchInDocument(
        docA.id,
        'ortak',
        filter: SearchSourceFilter.ocr,
      );
      expect(ocr.map((SearchHit h) => h.source), <String>['ocr']);
      expect(ocr.single.sourceLabel, 'El yazısı');

      // Filtre etiketleri ve kaynak eşlemeleri.
      expect(SearchSourceFilter.all.label, 'Tüm Sonuçlar');
      expect(SearchSourceFilter.all.source, isNull);
      expect(SearchSourceFilter.typed.source, 'typed');
      expect(SearchSourceFilter.pdf.source, 'pdf');
      expect(SearchSourceFilter.ocr.source, 'ocr');
      expect(SearchSourceFilterX.fromSource('pdf'), SearchSourceFilter.pdf);
      expect(SearchSourceFilterX.fromSource('ocr'), SearchSourceFilter.ocr);

      // Başka belgenin sonucu sızmaz.
      final List<SearchHit> hitsB = await search.searchInDocument(docB.id, 'ortak');
      expect(hitsB.map((SearchHit h) => h.pageId), <String>[pageB.id]);

      // Filtreye uyan kaynak yoksa boş.
      final DocumentRow docC = await newDoc('Belge C');
      expect(
        await search.searchInDocument(
          docC.id,
          'ortak',
          filter: SearchSourceFilter.pdf,
        ),
        isEmpty,
      );
    });

    test('PDF içe aktarımında metin aranır; PDF sayfasına eklenen metin de bulunur', () async {
      final FakePdfEngine engine = FakePdfEngine(
        inspection: PdfInspection(
          pages: <PdfPageSpec>[
            fakePage(index: 0, text: 'Yıllık bütçe raporu'),
            fakePage(index: 1, width: 841.89, height: 595.28, text: 'Uygulama planı ikinci sayfa'),
          ],
        ),
      );
      final ImportService pdfImports = ImportService(
        db,
        engine: engine,
        media: MediaRepository(db, clock: tick),
        clock: tick,
      );
      final DocumentRow pdfDoc = await pdfImports.importPdf(
        bytes: kFakePdfBytes,
        fileName: 'Ders.pdf',
        title: 'Ders PDF',
      );
      final List<PageRow> pdfPages = await pages.getPages(pdfDoc.id);
      expect(pdfPages.length, 2);

      final List<SearchHit> hits = await search.searchInDocument(pdfDoc.id, 'plan');
      expect(hits.length, 1);
      expect(hits.single.pageNumber, 2);
      expect(hits.single.pageId, pdfPages[1].id);
      expect(hits.single.source, 'pdf');
      expect(hits.single.sourceLabel, 'PDF metni');
      expect(hits.single.snippetText.toLowerCase(), contains('plan'));

      // PDF sayfasına sonradan eklenen yazılı metin aynı belgede bulunur.
      await addText(pdfPages[0].id, 'Plan notu');
      final List<SearchHit> both = await search.searchInDocument(pdfDoc.id, 'plan');
      expect(both.map((SearchHit h) => h.source), <String>['typed', 'pdf']);
      expect(both.map((SearchHit h) => h.pageNumber), <int>[1, 2]);

      final List<SearchHit> pdfOnly = await search.searchInDocument(
        pdfDoc.id,
        'plan',
        filter: SearchSourceFilter.pdf,
      );
      expect(pdfOnly.single.pageNumber, 2);
      final List<SearchHit> typedOnly = await search.searchInDocument(
        pdfDoc.id,
        'plan',
        filter: SearchSourceFilter.typed,
      );
      expect(typedOnly.single.pageNumber, 1);
    });

    test('canlı akış: metin yazılınca/değiştirilince sonuçlar güncellenir', () async {
      final DocumentRow doc = await newDoc('Canlı Arama');
      final PageRow page = (await pages.getPages(doc.id)).single;
      final List<List<SearchHit>> emissions = <List<SearchHit>>[];
      final StreamSubscription<List<SearchHit>> sub = search
          .watchSearchInDocument(doc.id, 'hedef')
          .listen(emissions.add);
      addTearDown(sub.cancel);

      await settle();
      expect(emissions, isNotEmpty);
      expect(emissions.last, isEmpty);

      final PageObjectRow text = await addText(page.id, 'İlk hedef');
      await settle();
      expect(emissions.last.map((SearchHit h) => h.pageId), <String>[page.id]);

      final PageObjectRow updated = await objects.setText(text.id, 'Artık konu farklı');
      expect(updated.kind, 'text');
      await settle();
      expect(emissions.last, isEmpty);

      final PageObjectRow sticky = await addText(
        page.id,
        'Sonraki hedef notu',
        y: 200,
        asKind: 'sticky',
      );
      await settle();
      expect(emissions.last.map((SearchHit h) => h.pageId), <String>[page.id]);

      await objects.setText(sticky.id, '');
      await settle();
      expect(emissions.last, isEmpty);
    });

    test('sayfa çoğaltma arama satırlarını kopyalar; sayfa silme temizler', () async {
      final DocumentRow doc = await newDoc('Kopya Arama');
      final PageRow page = (await pages.getPages(doc.id)).single;
      await addText(page.id, 'Kopyalanacak plan metni');

      final PageRow copy = await pages.duplicatePage(page.id);
      final List<SearchHit> afterCopy = await search.searchInDocument(doc.id, 'plan');
      expect(afterCopy.map((SearchHit h) => h.pageId), <String>[page.id, copy.id]);
      expect(afterCopy.map((SearchHit h) => h.pageNumber), <int>[1, 2]);

      await pages.deletePage(page.id);
      final List<SearchHit> afterDelete = await search.searchInDocument(doc.id, 'plan');
      expect(afterDelete.map((SearchHit h) => h.pageId), <String>[copy.id]);
      expect(afterDelete.single.pageNumber, 1);

      await pages.clearPage(copy.id);
      expect(await search.searchInDocument(doc.id, 'plan'), isEmpty);
    });

    test('indeks durumu: yalnız mürekkep içeren bekleyen sayfalar OCR kuyruğunda sayılır', () async {
      final DocumentRow doc = await newDoc('İndeks Durumu');
      final PageRow page = (await pages.getPages(doc.id)).single;
      await addText(page.id, 'Yazılı metin var ama mürekkep yok');
      expect((await search.getIndexStatus(doc.id)).pendingOcrPages, 0);

      await objects.addStroke(
        page.id,
        Float32List.fromList(<double>[80, 120, 1, 0, 160, 150, 1, 16, 240, 130, 1, 32]),
        const StrokeStyle(color: 0xFF1B1B1B, width: 4),
      );
      SearchIndexStatus status = await search.getIndexStatus(doc.id);
      expect(status.pendingOcrPages, 1);
      expect(status.hasPendingOcr, isTrue);

      // OCR satırı eklenip sayfa 'done' olunca durum güncellenir.
      await insertSearchRow(
        pageId: page.id,
        documentId: doc.id,
        source: 'ocr',
        content: 'el yazısı metni',
      );
      await (db.update(db.pages)..where((Pages p) => p.id.equals(page.id)))
          .write(const PagesCompanion(ocrState: Value<String>('done')));
      status = await search.getIndexStatus(doc.id);
      expect(status.pendingOcrPages, 0);
      expect(status.hasPendingOcr, isFalse);
      expect(status.indexedTypedPages, 1);
      expect(status.indexedOcrPages, 1);
      expect(status.indexedPdfPages, 0);

      // PDF sayfaları 'skipped' başlar; PDF içeriği aranabilir ama OCR beklemez.
      final FakePdfEngine engine = FakePdfEngine(
        inspection: PdfInspection(
          pages: <PdfPageSpec>[fakePage(index: 0, text: 'taranmış sayfa metni')],
        ),
      );
      final DocumentRow pdfDoc = await ImportService(
        db,
        engine: engine,
        media: MediaRepository(db, clock: tick),
        clock: tick,
      ).importPdf(bytes: kFakePdfBytes, fileName: 'taranmis.pdf');
      final SearchIndexStatus pdfStatus = await search.getIndexStatus(pdfDoc.id);
      expect(pdfStatus.hasPendingOcr, isFalse);
      expect(pdfStatus.indexedPdfPages, 1);
    });

    test('boş belge ve bilinmeyen belge güvenle boş döner', () async {
      expect(await search.searchInDocument('yok', 'plan'), isEmpty);
      expect((await search.getIndexStatus('yok')).hasPendingOcr, isFalse);
    });
  });
}
