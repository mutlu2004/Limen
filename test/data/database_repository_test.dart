import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/data/repositories/tab_repository.dart';
import 'package:x_notebook/data/repositories/template_repository.dart';

import '../support/test_database.dart';

void main() {
  setUpAll(() {
    // Kalıcılık testi aynı dosyayı önce kapatıp yeniden açar; eşzamanlı bağlantı yok.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late DocumentRepository docs;
  late ObjectRepository objects;
  late TabRepository tabs;
  late SettingsRepository settings;
  late TemplateRepository templates;
  late int fakeNow;

  int tick() {
    fakeNow += 10;
    return fakeNow;
  }

  setUp(() {
    fakeNow = DateTime.utc(2026, 12, 23, 10).millisecondsSinceEpoch;
    db = createMemoryDatabase();
    docs = DocumentRepository(db, clock: tick);
    objects = ObjectRepository(db, clock: tick);
    tabs = TabRepository(db, clock: tick);
    settings = SettingsRepository(db);
    templates = TemplateRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Float32List lineInk(double x1, double y1, double x2, double y2) {
    return encodeInkPoints(<InkPoint>[
      InkPoint(x: x1, y: y1, pressure: 1, tMs: 0),
      InkPoint(x: x2, y: y2, pressure: 1, tMs: 16),
    ]);
  }

  PageObjectRow copyObject(
    PageObjectRow source, {
    String? id,
    int? zIndex,
    Float32List? ink,
    int? createdAt,
  }) {
    return PageObjectRow(
      id: id ?? source.id,
      pageId: source.pageId,
      parentId: source.parentId,
      kind: source.kind,
      zIndex: zIndex ?? source.zIndex,
      x: source.x,
      y: source.y,
      width: source.width,
      height: source.height,
      rotation: source.rotation,
      mediaId: source.mediaId,
      ink: ink == null ? source.ink : inkToBytes(ink),
      props: source.props,
      createdAt: createdAt ?? source.createdAt,
      updatedAt: source.updatedAt,
    );
  }

  group('şema ve tohumlar', () {
    test('18 şablon, tek ayar satırı ve varsayılanlar yüklenir', () async {
      final List<TemplateRow> catalog = await templates.watchCatalog().first;
      expect(catalog.length, 18);
      expect(catalog.first.id, 'bos');
      expect(catalog.last.id, 'nota-kagidi');
      expect(catalog.where((TemplateRow t) => t.category == 'temel').length, 5);
      expect(catalog.where((TemplateRow t) => t.category == 'yazim').length, 5);
      expect(
        catalog.where((TemplateRow t) => t.category == 'planlayici').length,
        5,
      );
      expect(catalog.where((TemplateRow t) => t.category == 'muzik').length, 3);

      final AppSettingsRow row = await settings.get();
      expect(row.id, 1);
      expect(row.defaultTemplateId, 'kareli');
      expect(row.defaultCoverKey, 'plain_brown');
      expect(row.defaultPaperColor, 'yellow');
      expect(row.defaultLanguage, 'tr');
      expect(row.defaultOrientation, 'portrait');
      expect(row.quickResume, 1);
      expect(row.openAsTabs, 0);
    });
  });

  group('DocumentRepository', () {
    test(
      '#1 createNotebook defter + sayfa + açık sekmeyi tek işlemde oluşturur',
      () async {
        final DocumentRow doc = await docs.createNotebook(
          const CreateNotebookInput(title: 'Matematik Notları'),
        );
        expect(doc.type, 'notebook');
        expect(doc.title, 'Matematik Notları');
        expect(doc.titleFolded, 'matematik notları');
        expect(doc.templateId, 'kareli');
        expect(doc.coverKey, 'plain_brown');
        expect(doc.paperColor, 'yellow');
        expect(doc.orientation, 'portrait');
        expect(doc.language, 'tr');
        expect(doc.isFavorite, 0);
        expect(doc.lastOpenedAt, isNotNull);

        final List<PageRow> pages = await db.select(db.pages).get();
        expect(pages.length, 1);
        final PageRow page = pages.single;
        expect(page.documentId, doc.id);
        expect(page.position, 0);
        expect(page.backgroundKind, 'template');
        expect(page.templateId, 'kareli');
        expect(page.width, closeTo(595.28, 0.01));
        expect(page.height, closeTo(841.89, 0.01));
        expect(page.rotation, 0);

        final List<OpenTabRow> tabRows = await db.select(db.openTabs).get();
        expect(tabRows.length, 1);
        expect(tabRows.single.documentId, doc.id);
        expect(tabRows.single.pageId, page.id);
        expect(tabRows.single.isActive, 1);
        expect(tabRows.single.position, 0);

        final AppSettingsRow row = await settings.get();
        expect(row.lastOpenedDocumentId, doc.id);
        expect(row.lastOpenedPageId, page.id);

        final List<LibraryItem> library = await docs.watchLibrary().first;
        expect(library.length, 1);
        final LibraryDocument item = library.single as LibraryDocument;
        expect(item.id, doc.id);
        expect(item.title, 'Matematik Notları');
        expect(item.updatedAt, doc.updatedAt);
      },
    );

    test('boş başlık İsimsiz Defter olur, aynı ad numaralanır', () async {
      final DocumentRow a = await docs.createNotebook(
        const CreateNotebookInput(),
      );
      final DocumentRow b = await docs.createNotebook(
        const CreateNotebookInput(title: '  İsimsiz Defter  '),
      );
      expect(a.title, 'İsimsiz Defter');
      expect(b.title, 'İsimsiz Defter 2');
    });

    test('yatay yön sayfa boyutlarını değiştirir', () async {
      await docs.createNotebook(
        const CreateNotebookInput(title: 'Yatay', orientation: 'landscape'),
      );
      final PageRow page = (await db.select(db.pages).get()).single;
      expect(page.width, closeTo(841.89, 0.01));
      expect(page.height, closeTo(595.28, 0.01));
    });

    test('#2 watchLibrary güncellemeleri yayınlar', () async {
      final List<List<LibraryItem>> events = <List<LibraryItem>>[];
      final sub = docs.watchLibrary().listen(events.add);
      await docs.createNotebook(const CreateNotebookInput(title: 'İlk'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await docs.createNotebook(const CreateNotebookInput(title: 'İkinci'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      await sub.cancel();
      expect(events, isNotEmpty);
      final List<LibraryItem> latest = events.last;
      expect(latest.map((LibraryItem e) => e.title), <String>['İkinci', 'İlk']);
    });

    test(
      '#43 touchOpened son belge/sayfa alanlarını ve sekmeyi günceller',
      () async {
        final DocumentRow doc = await docs.createNotebook(
          const CreateNotebookInput(title: 'Açılan'),
        );
        final PageRow page = (await db.select(db.pages).get()).single;
        final int before = doc.lastOpenedAt!;
        await docs.touchOpened(doc.id, pageId: page.id);
        final DocumentRow after = (await docs.getDocument(doc.id))!;
        expect(after.lastOpenedAt, greaterThan(before));
        final AppSettingsRow row = await settings.get();
        expect(row.lastOpenedDocumentId, doc.id);
        expect(row.lastOpenedPageId, page.id);
        final List<OpenTabRow> tabRows = await db.select(db.openTabs).get();
        expect(tabRows.where((OpenTabRow t) => t.isActive == 1).length, 1);
        expect(tabRows.single.pageId, page.id);
      },
    );
  });

  group('kalıcılık (kapat → yeniden aç)', () {
    test('defter, sayfa ve çizgiler dosya veritabanından geri gelir', () async {
      final Directory dir = await Directory.systemTemp.createTemp(
        'x_notebook_persist_',
      );
      final File file = File(
        '${dir.path}${Platform.pathSeparator}notebook.sqlite',
      );
      final String schema = loadSchemaSql();
      try {
        AppDatabase fileDb = AppDatabase(
          AppDatabase.fileExecutor(file),
          schemaSql: schema,
        );
        final DocumentRow created = await DocumentRepository(fileDb)
            .createNotebook(const CreateNotebookInput(title: 'Kalıcı Defter'));
        final PageRow page = (await fileDb.select(fileDb.pages).get()).single;
        final Float32List ink = lineInk(10, 20, 60, 70);
        await ObjectRepository(fileDb).addStroke(
          page.id,
          ink,
          const StrokeStyle(tool: 'pen', color: 0xFF1F3A68, width: 4),
        );
        await fileDb.close();

        fileDb = AppDatabase(AppDatabase.fileExecutor(file), schemaSql: schema);
        final List<LibraryItem> library = await DocumentRepository(fileDb)
            .watchLibrary()
            .first;
        expect(library.length, 1);
        expect(library.single.id, created.id);
        expect(library.single.title, 'Kalıcı Defter');
        final List<PageRow> pages = await fileDb.select(fileDb.pages).get();
        expect(pages.length, 1);
        final List<PageObjectRow> saved = await ObjectRepository(fileDb)
            .watchPageObjects(pages.single.id)
            .first;
        expect(saved.length, 1);
        final Float32List decoded = inkFromBytes(saved.single.ink!);
        expect(decoded.length, ink.length);
        for (int i = 0; i < ink.length; i++) {
          expect(decoded[i], closeTo(ink[i], 1e-5));
        }
        final Map<String, dynamic> props =
            jsonDecode(saved.single.props) as Map<String, dynamic>;
        expect(props['color'], 0xFF1F3A68);
        await fileDb.close();
      } finally {
        if (await dir.exists()) await dir.delete(recursive: true);
      }
    });

    test(
      'belge fiziksel silinince sayfa ve nesneler cascade ile silinir',
      () async {
        final DocumentRow doc = await docs.createNotebook(
          const CreateNotebookInput(title: 'Silinecek'),
        );
        final PageRow page = (await db.select(db.pages).get()).single;
        await objects.addStroke(
          page.id,
          lineInk(1, 2, 3, 4),
          const StrokeStyle(color: 0xFF1B1B1B, width: 4),
        );
        await (db.delete(
          db.documents,
        )..where((Documents d) => d.id.equals(doc.id))).go();
        expect(await db.select(db.pages).get(), isEmpty);
        expect(await db.select(db.pageObjects).get(), isEmpty);
        expect(await db.select(db.openTabs).get(), isEmpty);
      },
    );
  });

  group('ObjectRepository', () {
    test('#14 addStroke bbox, stil, z ve zaman damgalarını yazar', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Çizim'),
      );
      final PageRow page = (await db.select(db.pages).get()).single;
      final Float32List ink = lineInk(10, 20, 30, 40);
      final PageObjectRow created = await objects.addStroke(
        page.id,
        ink,
        const StrokeStyle(color: 0xFF1F3A68, width: 7),
      );
      expect(created.kind, 'stroke');
      expect(created.zIndex, 0);
      expect(created.x, 10);
      expect(created.y, 20);
      expect(created.width, 20);
      expect(created.height, 20);
      final Map<String, dynamic> props =
          jsonDecode(created.props) as Map<String, dynamic>;
      expect(props['tool'], 'pen');
      expect(props['color'], 0xFF1F3A68);
      expect(props['width'], 7);

      final List<PageObjectRow> list = await objects
          .watchPageObjects(page.id)
          .first;
      expect(list.single.id, created.id);
      final PageRow pageAfter = (await db.select(db.pages).get()).single;
      expect(pageAfter.updatedAt, greaterThan(page.updatedAt));
      expect(pageAfter.ocrState, 'pending');
      final DocumentRow docAfter = (await docs.getDocument(doc.id))!;
      expect(docAfter.updatedAt, greaterThan(doc.updatedAt));
    });

    test('#15 deleteObjects ve applyObjectChange z sırasını korur', () async {
      await docs.createNotebook(const CreateNotebookInput(title: 'Sıra'));
      final PageRow page = (await db.select(db.pages).get()).single;
      const StrokeStyle style = StrokeStyle(color: 0xFF1B1B1B, width: 4);
      final PageObjectRow a = await objects.addStroke(
        page.id,
        lineInk(0, 0, 10, 0),
        style,
      );
      final PageObjectRow b = await objects.addStroke(
        page.id,
        lineInk(0, 10, 10, 10),
        style,
      );
      final PageObjectRow c = await objects.addStroke(
        page.id,
        lineInk(0, 20, 10, 20),
        style,
      );
      expect(<int>[a.zIndex, b.zIndex, c.zIndex], <int>[0, 1, 2]);

      await objects.deleteObjects(<String>[b.id]);
      List<PageObjectRow> list = await objects.watchPageObjects(page.id).first;
      expect(list.map((PageObjectRow o) => o.id), <String>[a.id, c.id]);
      expect(list.map((PageObjectRow o) => o.zIndex), <int>[0, 1]);

      // Silmeyi geri al: b eski z'sine döner.
      await objects.applyObjectChange(
        before: const <PageObjectRow>[],
        after: <PageObjectRow>[
          PageObjectRow(
            id: b.id,
            pageId: page.id,
            parentId: null,
            kind: 'stroke',
            zIndex: 1,
            x: b.x,
            y: b.y,
            width: b.width,
            height: b.height,
            rotation: 0,
            mediaId: null,
            ink: b.ink,
            props: b.props,
            createdAt: b.createdAt,
            updatedAt: b.updatedAt,
          ),
        ],
      );
      list = await objects.watchPageObjects(page.id).first;
      expect(list.map((PageObjectRow o) => o.id), <String>[a.id, b.id, c.id]);
      expect(list.map((PageObjectRow o) => o.zIndex), <int>[0, 1, 2]);
    });

    test(
      '#15 replaceStroke yerinde günceller, bölme ve geri alma sırayı korur',
      () async {
        await docs.createNotebook(const CreateNotebookInput(title: 'Bölme'));
        final PageRow page = (await db.select(db.pages).get()).single;
        const StrokeStyle style = StrokeStyle(color: 0xFF1B1B1B, width: 4);
        final PageObjectRow a = await objects.addStroke(
          page.id,
          lineInk(0, 0, 20, 0),
          style,
        );
        final PageObjectRow b = await objects.addStroke(
          page.id,
          lineInk(0, 10, 20, 10),
          style,
        );
        final PageObjectRow c = await objects.addStroke(
          page.id,
          lineInk(0, 20, 20, 20),
          style,
        );

        final PageObjectRow replaced = await objects.replaceStroke(
          c.id,
          lineInk(40, 50, 70, 90),
          const StrokeStyle(color: 0xFFB3261E, width: 2),
        );
        expect(replaced.id, c.id);
        expect(replaced.x, 40);
        expect(replaced.width, 30);
        expect(replaced.height, 40);
        expect(jsonDecode(replaced.props)['color'], 0xFFB3261E);
        List<PageObjectRow> list = await objects
            .watchPageObjects(page.id)
            .first;
        expect(list.map((PageObjectRow o) => o.id), <String>[a.id, b.id, c.id]);

        final PageObjectRow left = copyObject(
          b,
          id: 'left-piece',
          ink: lineInk(0, 10, 8, 10),
          createdAt: 1,
        );
        final PageObjectRow right = copyObject(
          b,
          id: 'right-piece',
          ink: lineInk(12, 10, 20, 10),
          createdAt: 2,
        );
        await objects.applyObjectChange(
          before: <PageObjectRow>[b],
          after: <PageObjectRow>[right, left],
        );
        list = await objects.watchPageObjects(page.id).first;
        expect(list.map((PageObjectRow o) => o.id), <String>[
          a.id,
          'left-piece',
          'right-piece',
          c.id,
        ]);
        expect(list.map((PageObjectRow o) => o.zIndex), <int>[0, 1, 2, 3]);

        // Geri al: iki parça kaldırılır, b yerine döner.
        await objects.applyObjectChange(
          before: <PageObjectRow>[left, right],
          after: <PageObjectRow>[b],
        );
        list = await objects.watchPageObjects(page.id).first;
        expect(list.map((PageObjectRow o) => o.id), <String>[a.id, b.id, c.id]);
        expect(list.map((PageObjectRow o) => o.zIndex), <int>[0, 1, 2]);
      },
    );
  });

  group('TabRepository (#42)', () {
    test('open/activate/close tek aktif sekme kuralını korur', () async {
      final DocumentRow doc1 = await docs.createNotebook(
        const CreateNotebookInput(title: 'Bir'),
      );
      final DocumentRow doc2 = await docs.createNotebook(
        const CreateNotebookInput(title: 'İki'),
      );
      List<OpenTabView> list = await tabs.watchTabs().first;
      expect(list.map((OpenTabView t) => t.documentId), <String>[
        doc1.id,
        doc2.id,
      ]);
      expect(
        list.where((OpenTabView t) => t.isActive).single.documentId,
        doc2.id,
      );

      await tabs.activate(doc1.id);
      list = await tabs.watchTabs().first;
      expect(
        list.where((OpenTabView t) => t.isActive).single.documentId,
        doc1.id,
      );

      await tabs.open(doc1.id);
      list = await tabs.watchTabs().first;
      expect(list.length, 2);

      await tabs.close(doc1.id);
      list = await tabs.watchTabs().first;
      expect(list.single.documentId, doc2.id);
      expect(list.single.isActive, isTrue);

      await tabs.close(doc2.id);
      expect(await tabs.watchTabs().first, isEmpty);
    });

    test('open aynı belgeyi ikinci kez eklemez', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Tek'),
      );
      await tabs.open(doc.id);
      final List<OpenTabView> list = await tabs.watchTabs().first;
      expect(list.length, 1);
    });
  });
}
