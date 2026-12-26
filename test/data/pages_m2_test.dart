import 'dart:typed_data';

import 'package:drift/drift.dart' show QueryRow, Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/folder_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/outline_repository.dart';
import 'package:x_notebook/data/repositories/page_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/data/repositories/tab_repository.dart';

import '../support/test_database.dart';

Float32List _ink(double x1, double y1, double x2, double y2) {
  return Float32List.fromList(<double>[x1, y1, 0.5, 0, x2, y2, 0.5, 16]);
}

void main() {
  late AppDatabase db;
  late int now;
  int tick() => now += 1000;

  late DocumentRepository docs;
  late PageRepository pages;
  late ObjectRepository objects;
  late OutlineRepository outlines;
  late SettingsRepository settings;
  late TabRepository tabs;
  late FolderRepository folders;

  setUp(() {
    now = DateTime.utc(2026, 12, 24, 10).millisecondsSinceEpoch;
    db = createMemoryDatabase();
    docs = DocumentRepository(db, clock: tick);
    pages = PageRepository(db, clock: tick);
    objects = ObjectRepository(db, clock: tick);
    outlines = OutlineRepository(db, clock: tick);
    settings = SettingsRepository(db, clock: tick);
    tabs = TabRepository(db, clock: tick);
    folders = FolderRepository(db, clock: tick);
  });

  tearDown(() async {
    await db.close();
  });

  Future<PageObjectRow> addStrokeTo(String pageId, {double x = 10}) async {
    return objects.addStroke(
      pageId,
      _ink(x, 10, x + 40, 60),
      const StrokeStyle(tool: 'pen', color: 0xFF1B1B1B, width: 4),
    );
  }

  group('PageRepository #24 ekleme ve #23 izleme', () {
    test('önce/sonra/son sayfa ekler, sırayı yoğun numaralar', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Sayfalar'),
      );
      final PageRow first = (await pages.getPages(doc.id)).single;

      final PageRow second = await pages.insertPage(
        doc.id,
        anchor: PageAnchor.append,
        templateId: 'bos',
      );
      expect(second.position, 1);
      expect(second.templateId, 'bos');
      expect(second.backgroundKind, 'template');
      expect(second.width, closeTo(first.width, 0.001));
      expect(second.height, closeTo(first.height, 0.001));

      final PageRow beforeFirst = await pages.insertPage(
        doc.id,
        anchor: PageAnchor.before,
        anchorPageId: first.id,
      );
      expect(beforeFirst.position, 0);
      // Çapa sayfanın şablonunu devralır.
      expect(beforeFirst.templateId, 'kareli');

      final PageRow between = await pages.insertPage(
        doc.id,
        anchor: PageAnchor.after,
        anchorPageId: first.id,
        templateId: 'cornell',
      );
      expect(between.position, 2);

      final List<PageRow> ordered = await pages.getPages(doc.id);
      expect(ordered.map((PageRow p) => p.id), <String>[
        beforeFirst.id,
        first.id,
        between.id,
        second.id,
      ]);
      expect(ordered.map((PageRow p) => p.position), <int>[0, 1, 2, 3]);
      expect(ordered.map((PageRow p) => p.templateId), <String?>[
        'kareli',
        'kareli',
        'cornell',
        'bos',
      ]);

      final List<PageRow> streamed = await pages.watchPages(doc.id).first;
      expect(
        streamed.map((PageRow p) => p.id),
        ordered.map((PageRow p) => p.id),
      );
    });

    test(
      'belge varsayılanı, yatay boyut, whiteboard ve boş/PDF kuralları',
      () async {
        await settings.updateDefaults(
          const AppSettingsPatch(defaultTemplateId: 'noktali'),
        );
        final DocumentRow landscape = await docs.createNotebook(
          const CreateNotebookInput(title: 'Yatay', orientation: 'landscape'),
        );
        final PageRow appended = await pages.insertPage(
          landscape.id,
          templateId: null,
        );
        expect(appended.templateId, 'noktali');
        expect(appended.width, greaterThan(appended.height));

        final DocumentRow board = await docs.createNotebook(
          const CreateNotebookInput(title: 'Tahta', type: 'whiteboard'),
        );
        final PageRow blank = await pages.insertPage(
          board.id,
          backgroundKind: 'blank',
        );
        expect(blank.templateId, isNull);
        expect(blank.backgroundKind, 'blank');
        expect(blank.isInfinite, 1);

        final DocumentRow normal = await docs.createNotebook(
          const CreateNotebookInput(title: 'Normal'),
        );
        final PageRow normalBlank = await pages.insertPage(
          normal.id,
          backgroundKind: 'blank',
        );
        expect(normalBlank.isInfinite, 0);

        await expectLater(
          pages.insertPage(normal.id, backgroundKind: 'pdf'),
          throwsArgumentError,
        );
        await expectLater(
          pages.insertPage(normal.id, templateId: 'olmayan'),
          throwsArgumentError,
        );
        await expectLater(
          pages.insertPage(
            normal.id,
            anchor: PageAnchor.before,
            anchorPageId: 'yok',
          ),
          throwsStateError,
        );
        await expectLater(pages.insertPage('olmayan-belge'), throwsStateError);
      },
    );

    test(
      'şablon silinemezken sayfalar ve nesneler belgeyle cascade silinir',
      () async {
        final DocumentRow doc = await docs.createNotebook(
          const CreateNotebookInput(title: 'Cascade'),
        );
        final PageRow page = (await pages.getPages(doc.id)).single;
        await addStrokeTo(page.id);
        await docs.purge(<String>[doc.id]);
        expect(await db.select(db.pages).get(), isEmpty);
        expect(await db.select(db.pageObjects).get(), isEmpty);
        expect(await db.select(db.templates).get(), hasLength(18));
      },
    );
  });

  group('PageRepository #25-#30 işlemleri', () {
    test('çoğalt ve kopyala nesneleri, aramayı ve konumları taşır', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Kaynak'),
      );
      final DocumentRow target = await docs.createNotebook(
        const CreateNotebookInput(title: 'Hedef'),
      );
      final PageRow page = (await pages.getPages(doc.id)).single;
      final PageObjectRow stroke = await addStrokeTo(page.id);
      await db.customStatement(
        'INSERT INTO page_search (page_id, document_id, source, content) VALUES (?, ?, ?, ?)',
        <Object?>[page.id, doc.id, 'typed', 'aranan metin'],
      );
      await pages.setBookmark(page.id, true);
      final int docUpdatedBefore = (await docs.getDocument(doc.id))!.updatedAt;
      await pages.insertPage(doc.id, templateId: 'legal');

      final PageRow copy = await pages.duplicatePage(page.id);
      expect(copy.id, isNot(page.id));
      expect(copy.position, 1);
      expect(copy.isBookmarked, 0);
      expect(copy.templateId, page.templateId);
      final List<PageObjectRow> copiedObjects = await objects
          .watchPageObjects(copy.id)
          .first;
      expect(copiedObjects, hasLength(1));
      expect(copiedObjects.single.id, isNot(stroke.id));
      expect(copiedObjects.single.ink, stroke.ink);
      expect(copiedObjects.single.pageId, copy.id);
      final List<QueryRow> copiedSearch = await db
          .customSelect(
            'SELECT content FROM page_search WHERE page_id = ?',
            variables: <Variable<Object>>[Variable<String>(copy.id)],
          )
          .get();
      expect(copiedSearch.single.read<String>('content'), 'aranan metin');

      final List<PageRow> afterDuplicate = await pages.getPages(doc.id);
      expect(afterDuplicate.map((PageRow p) => p.position), <int>[0, 1, 2]);

      final PageRow targetExisting = (await pages.getPages(target.id)).single;
      final PageRow copiedToTarget = await pages.copyPage(page.id, target.id);
      expect(copiedToTarget.documentId, target.id);
      expect(copiedToTarget.position, 1);
      final List<PageRow> targetPages = await pages.getPages(target.id);
      expect(targetPages.map((PageRow p) => p.id), <String>[
        targetExisting.id,
        copiedToTarget.id,
      ]);
      expect(
        await objects.watchPageObjects(copiedToTarget.id).first,
        hasLength(1),
      );
      expect(
        (await docs.getDocument(target.id))!.updatedAt,
        greaterThan((await docs.getDocument(target.id))!.createdAt),
      );
      expect(
        (await docs.getDocument(doc.id))!.updatedAt,
        greaterThan(docUpdatedBefore),
      );
      await expectLater(pages.copyPage(page.id, 'yok'), throwsStateError);

      // Hedefin başına kopyalama indeks verilerek de yapılabilir.
      final PageRow prepended = await pages.copyPage(
        page.id,
        target.id,
        atIndex: 0,
      );
      expect(prepended.position, 0);
      expect(
        (await pages.getPages(target.id)).map((PageRow p) => p.position),
        <int>[0, 1, 2],
      );
    });

    test('sayfayı taşı, döndür, şablon değiştir, yer imi ekle', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'İşlemler'),
      );
      final PageRow first = (await pages.getPages(doc.id)).single;
      final PageRow second = await pages.insertPage(
        doc.id,
        templateId: 'cornell',
      );
      final PageRow third = await pages.insertPage(
        doc.id,
        templateId: 'yapilacaklar-listesi',
      );

      await pages.movePage(doc.id, third.id, 0);
      final List<PageRow> moved = await pages.getPages(doc.id);
      expect(moved.map((PageRow p) => p.id), <String>[
        third.id,
        first.id,
        second.id,
      ]);
      expect(moved.map((PageRow p) => p.position), <int>[0, 1, 2]);
      await expectLater(pages.movePage(doc.id, 'yok', 0), throwsStateError);

      final PageRow rotated = await pages.rotatePage(second.id, 90);
      expect(rotated.rotation, 90);
      final PageRow rotatedTwice = await pages.rotatePage(second.id, 270);
      expect(rotatedTwice.rotation, 0);
      final PageRow rotatedBack = await pages.rotatePage(second.id, -90);
      expect(rotatedBack.rotation, 270);
      await expectLater(pages.rotatePage(second.id, 45), throwsArgumentError);
      await expectLater(pages.rotatePage('yok', 90), throwsStateError);

      final PageObjectRow stroke = await addStrokeTo(second.id);
      final PageRow retemplated = await pages.setPageTemplate(
        second.id,
        'kareli',
      );
      expect(retemplated.templateId, 'kareli');
      expect(retemplated.backgroundKind, 'template');
      // Nesneler şablon değişiminde korunur.
      expect(await objects.watchPageObjects(second.id).first, hasLength(1));
      expect(
        (await objects.watchPageObjects(second.id).first).single.id,
        stroke.id,
      );
      await expectLater(
        pages.setPageTemplate(second.id, 'yok'),
        throwsArgumentError,
      );

      final PageRow bookmarked = await pages.setBookmark(second.id, true);
      expect(bookmarked.isBookmarked, 1);
      final PageRow unbookmarked = await pages.setBookmark(second.id, false);
      expect(unbookmarked.isBookmarked, 0);
      await expectLater(pages.setBookmark('yok', true), throwsStateError);
    });

    test('seçili nesneleri sil, sayfayı temizle, z yoğunlaştır', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Temizlik'),
      );
      final PageRow page = (await pages.getPages(doc.id)).single;
      final PageObjectRow a = await addStrokeTo(page.id, x: 10);
      final PageObjectRow b = await addStrokeTo(page.id, x: 20);
      final PageObjectRow c = await addStrokeTo(page.id, x: 30);
      await db.customStatement(
        'INSERT INTO page_search (page_id, document_id, source, content) VALUES (?, ?, ?, ?)',
        <Object?>[page.id, doc.id, 'typed', 'silinecek'],
      );

      expect(
        await pages.deleteObjectsOnPage(page.id, ids: const <String>[]),
        0,
      );
      expect(await pages.deleteObjectsOnPage(page.id, ids: <String>[b.id]), 1);
      final List<PageObjectRow> remaining = await objects
          .watchPageObjects(page.id)
          .first;
      expect(remaining.map((PageObjectRow o) => o.id), <String>[a.id, c.id]);
      expect(remaining.map((PageObjectRow o) => o.zIndex), <int>[0, 1]);

      // Ebeveyn silinince alt nesne cascade ile gider.
      final String parentId = 'sticky-parent';
      await db
          .into(db.pageObjects)
          .insert(
            PageObjectsCompanion.insert(
              id: parentId,
              pageId: page.id,
              kind: 'sticky',
              zIndex: 2,
              props: const Value<String>('{"text":"not","color":"yellow"}'),
              createdAt: Value<int>(tick()),
              updatedAt: Value<int>(tick()),
            ),
          );
      final String childId = 'sticky-child';
      await db
          .into(db.pageObjects)
          .insert(
            PageObjectsCompanion.insert(
              id: childId,
              pageId: page.id,
              parentId: const Value<String?>('sticky-parent'),
              kind: 'stroke',
              zIndex: 3,
              ink: Value<Uint8List?>(
                Uint8List.fromList(<int>[
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                  0,
                ]),
              ),
              props: const Value<String>(
                '{"tool":"pen","color":4280558630,"width":4,"opacity":1,"pattern":"solid"}',
              ),
              createdAt: Value<int>(tick()),
              updatedAt: Value<int>(tick()),
            ),
          );
      // Sadece ebeveyni silmek çocuğu da siler; z yeniden yoğunlaşır.
      final int removed = await pages.deleteObjectsOnPage(
        page.id,
        ids: <String>[parentId],
      );
      expect(removed, 2);
      final List<PageObjectRow> afterParent = await objects
          .watchPageObjects(page.id)
          .first;
      expect(afterParent.map((PageObjectRow o) => o.id), <String>[a.id, c.id]);
      expect(afterParent.map((PageObjectRow o) => o.zIndex), <int>[0, 1]);

      await pages.clearPage(page.id);
      expect(await objects.watchPageObjects(page.id).first, isEmpty);
      final List<QueryRow> searchRows = await db
          .customSelect(
            'SELECT * FROM page_search WHERE page_id = ?',
            variables: <Variable<Object>>[Variable<String>(page.id)],
          )
          .get();
      expect(searchRows, isEmpty);
      expect(await pages.getPage(page.id), isNotNull);
    });

    test(
      'silme sekme/son sayfayı komşuya taşır, anlık görüntü geri yükler',
      () async {
        final DocumentRow doc = await docs.createNotebook(
          const CreateNotebookInput(title: 'Geri Al'),
        );
        final PageRow first = (await pages.getPages(doc.id)).single;
        final PageRow second = await pages.insertPage(
          doc.id,
          templateId: 'bos',
        );
        final PageRow third = await pages.insertPage(
          doc.id,
          templateId: 'yapilacaklar-listesi',
        );
        await addStrokeTo(second.id);
        await db.customStatement(
          'INSERT INTO page_search (page_id, document_id, source, content) VALUES (?, ?, ?, ?)',
          <Object?>[second.id, doc.id, 'typed', 'ikinci sayfa'],
        );
        await pages.setBookmark(second.id, true);
        await docs.touchOpened(doc.id, pageId: second.id);

        final PageSnapshot? snapshot = await pages.deletePageWithSnapshot(
          second.id,
        );
        expect(snapshot, isNotNull);
        expect(snapshot!.objects, hasLength(1));
        expect(snapshot.searchEntries.single.content, 'ikinci sayfa');
        expect(await pages.getPage(second.id), isNull);
        expect(
          (await pages.getPages(doc.id)).map((PageRow p) => p.id),
          <String>[first.id, third.id],
        );
        expect((await tabs.getTab(doc.id))!.pageId, third.id);
        expect((await settings.get()).lastOpenedPageId, third.id);

        final PageRow restored = await pages.restorePageSnapshot(snapshot);
        expect(restored.id, second.id);
        expect(restored.isBookmarked, 1);
        final List<PageRow> afterRestore = await pages.getPages(doc.id);
        expect(afterRestore.map((PageRow p) => p.id), <String>[
          first.id,
          second.id,
          third.id,
        ]);
        expect(afterRestore.map((PageRow p) => p.position), <int>[0, 1, 2]);
        expect(await objects.watchPageObjects(second.id).first, hasLength(1));
        final List<QueryRow> restoredSearch = await db
            .customSelect(
              'SELECT content FROM page_search WHERE page_id = ?',
              variables: <Variable<Object>>[Variable<String>(second.id)],
            )
            .get();
        expect(restoredSearch.single.read<String>('content'), 'ikinci sayfa');

        // Son sayfayı da silmek serbesttir; sekme sayfası boşalır.
        await pages.deletePage(first.id);
        await pages.deletePage(second.id);
        await pages.deletePage(third.id);
        expect(await pages.getPages(doc.id), isEmpty);
        expect((await tabs.getTab(doc.id))!.pageId, isNull);
        await pages.deletePage('olmayan');
      },
    );
  });

  group('OutlineRepository #31', () {
    test('ekle, tekrar eklemede güncelle, sırala ve kaldır', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Anahat'),
      );
      final List<PageRow> list = <PageRow>[
        (await pages.getPages(doc.id)).single,
        await pages.insertPage(doc.id),
        await pages.insertPage(doc.id),
      ];

      final OutlineEntryRow a = await outlines.add(list[0].id);
      expect(a.headingText, '');
      expect(a.position, 0);
      final OutlineEntryRow again = await outlines.add(
        list[0].id,
        headingText: 'Giriş',
      );
      expect(again.id, a.id);
      expect(again.headingText, 'Giriş');

      final OutlineEntryRow b = await outlines.add(
        list[1].id,
        headingText: 'Gelişme',
      );
      final OutlineEntryRow c = await outlines.add(list[2].id);
      expect(await outlines.list(doc.id), hasLength(3));
      expect(
        (await outlines.list(doc.id)).map((OutlineEntryRow e) => e.position),
        <int>[0, 1, 2],
      );

      await outlines.reorder(<String>[c.id, a.id, b.id]);
      final List<OutlineEntryRow> reordered = await outlines.list(doc.id);
      expect(reordered.map((OutlineEntryRow e) => e.id), <String>[
        c.id,
        a.id,
        b.id,
      ]);
      expect(reordered.map((OutlineEntryRow e) => e.position), <int>[0, 1, 2]);

      final OutlineEntryRow? renamed = await outlines.setHeading(
        b.id,
        '  Sonuç ',
      );
      expect(renamed!.headingText, 'Sonuç');
      expect(await outlines.getByPage(list[1].id), isNotNull);

      await outlines.remove(a.id);
      expect(
        (await outlines.list(doc.id)).map((OutlineEntryRow e) => e.id),
        <String>[c.id, b.id],
      );
      await outlines.removeByPage(list[2].id);
      expect(
        (await outlines.list(doc.id)).map((OutlineEntryRow e) => e.id),
        <String>[b.id],
      );

      // Sayfa silinince anahat girişi cascade ile gider.
      await pages.deletePage(list[1].id);
      expect(await outlines.list(doc.id), isEmpty);
      await expectLater(outlines.add('olmayan'), throwsStateError);
    });
  });

  group('belge ve ayar işlemleri (#4, #44, #45, #42)', () {
    test('kaydırma yönü güncellenir, içerik updated_at değişmez', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Yön'),
      );
      final PageRow page = (await pages.getPages(doc.id)).single;
      await pages.setBookmark(page.id, true);
      final int before = (await docs.getDocument(doc.id))!.updatedAt;
      final DocumentRow horizontal = await docs.setScrollDirection(
        doc.id,
        'horizontal',
      );
      expect(horizontal.scrollDirection, 'horizontal');
      expect(horizontal.updatedAt, before);
      await expectLater(
        docs.setScrollDirection(doc.id, 'diagonal'),
        throwsArgumentError,
      );
      await expectLater(
        docs.setScrollDirection('yok', 'vertical'),
        throwsStateError,
      );
      await docs.setScrollDirection(doc.id, 'vertical');
      expect((await docs.getDocument(doc.id))!.scrollDirection, 'vertical');
    });

    test('aktif belge listesi ve aktiflik klasör çöpünü dışlar', () async {
      final FolderRow folder = await folders.create(name: 'Klasör');
      final DocumentRow atRoot = await docs.createNotebook(
        const CreateNotebookInput(title: 'Kök'),
      );
      final DocumentRow nested = await docs.createNotebook(
        CreateNotebookInput(title: 'İçeride', folderId: folder.id),
      );
      final DocumentRow trashed = await docs.createNotebook(
        const CreateNotebookInput(title: 'Çöp'),
      );
      await docs.trash(<String>[trashed.id]);

      expect(
        (await docs.listActiveDocuments()).map((DocumentRow d) => d.id).toSet(),
        <String>{atRoot.id, nested.id},
      );
      expect(await docs.isActive(atRoot.id), isTrue);
      expect(await docs.isActive(trashed.id), isFalse);

      await folders.trash(folder.id);
      expect(await docs.isActive(nested.id), isFalse);
      expect(
        (await docs.listActiveDocuments()).map((DocumentRow d) => d.id),
        <String>[atRoot.id],
      );

      await folders.restore(folder.id);
      expect(await docs.isActive(nested.id), isTrue);
    });

    test('varsayılan şablon, kapak ve dil doğrulanır', () async {
      await expectLater(
        settings.updateDefaults(
          const AppSettingsPatch(defaultTemplateId: 'olmayan'),
        ),
        throwsArgumentError,
      );
      await expectLater(
        settings.updateDefaults(
          const AppSettingsPatch(defaultCoverKey: 'neon'),
        ),
        throwsArgumentError,
      );
      await expectLater(
        settings.updateDefaults(const AppSettingsPatch(defaultLanguage: 'de')),
        throwsArgumentError,
      );
      final AppSettingsRow saved = await settings.updateDefaults(
        const AppSettingsPatch(
          defaultTemplateId: 'haftalik-planlayici-a',
          defaultCoverKey: 'plum',
          defaultPaperColor: 'dark',
          defaultLanguage: 'en',
          defaultOrientation: 'landscape',
        ),
      );
      expect(saved.defaultTemplateId, 'haftalik-planlayici-a');
      expect(saved.defaultCoverKey, 'plum');
      expect(saved.defaultPaperColor, 'dark');
      expect(saved.defaultLanguage, 'en');
      expect(saved.defaultOrientation, 'landscape');

      // Yeni defter bu varsayılanları kullanır; mevcut belge etkilenmez.
      final DocumentRow existing = await docs.createNotebook(
        const CreateNotebookInput(title: 'Eski', templateId: 'bos'),
      );
      final DocumentRow created = await docs.createNotebook(
        const CreateNotebookInput(title: 'Yeni'),
      );
      expect(created.templateId, 'haftalik-planlayici-a');
      expect(created.coverKey, 'plum');
      expect(created.paperColor, 'dark');
      expect(created.language, 'en');
      expect(created.orientation, 'landscape');
      expect((await docs.getDocument(existing.id))!.templateId, 'bos');
    });

    test('aç_as_sekmeler kapalıyken openExclusive tek sekme bırakır', () async {
      final DocumentRow a = await docs.createNotebook(
        const CreateNotebookInput(title: 'A'),
      );
      final DocumentRow b = await docs.createNotebook(
        const CreateNotebookInput(title: 'B'),
      );
      final DocumentRow c = await docs.createNotebook(
        const CreateNotebookInput(title: 'C'),
      );
      final PageRow cPage = (await pages.getPages(c.id)).single;
      await tabs.openExclusive(c.id, pageId: cPage.id);
      final List<OpenTabView> list = await tabs.watchTabs().first;
      expect(list, hasLength(1));
      expect(list.single.documentId, c.id);
      expect(list.single.pageId, cPage.id);
      expect(list.single.isActive, isTrue);
      expect(list.single.position, 0);

      await tabs.open(a.id);
      expect((await tabs.watchTabs().first).length, 2);
      await tabs.openExclusive(b.id);
      expect(
        (await tabs.watchTabs().first).map((OpenTabView t) => t.documentId),
        <String>[b.id],
      );
      expect(await tabs.getTab(a.id), isNull);
    });
  });
}
