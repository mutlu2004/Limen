import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/jobs/cleanup_worker.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/folder_repository.dart';
import 'package:x_notebook/data/repositories/library_search_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/data/repositories/trash_repository.dart';

import '../support/test_database.dart';

void main() {
  late AppDatabase db;
  late DocumentRepository docs;
  late FolderRepository folders;
  late TrashRepository trash;
  late LibrarySearchRepository search;
  late SettingsRepository settings;
  late ObjectRepository objects;
  late int now;

  int tick() {
    now += 1000;
    return now;
  }

  setUp(() {
    now = DateTime.utc(2026, 12, 20, 10).millisecondsSinceEpoch;
    db = createMemoryDatabase();
    docs = DocumentRepository(db, clock: tick);
    folders = FolderRepository(db, clock: tick);
    trash = TrashRepository(db);
    search = LibrarySearchRepository(db);
    settings = SettingsRepository(db, clock: tick);
    objects = ObjectRepository(db, clock: tick);
  });

  tearDown(() async {
    await db.close();
  });

  group('FolderRepository (#9–#12)', () {
    test('oluşturur, iç içe açar, adı katlar, yinelenen adı numaralar', () async {
      final FolderRow parent = await folders.create(
        name: '  Dersler  ',
        colorKey: 'blue',
      );
      expect(parent.name, 'Dersler');
      expect(parent.nameFolded, 'dersler');
      expect(parent.colorKey, 'blue');
      expect(parent.isFavorite, 0);
      expect(parent.deletedAt, isNull);

      final FolderRow child = await folders.create(
        parentId: parent.id,
        name: 'Fizik',
      );
      expect(child.parentId, parent.id);

      final FolderRow duplicate = await folders.create(
        parentId: parent.id,
        name: 'Fizik',
      );
      expect(duplicate.name, 'Fizik 2');

      final FolderRow renamed = await folders.rename(child.id, '  İleri Fizik ');
      expect(renamed.name, 'İleri Fizik');
      expect(renamed.nameFolded, 'ileri fizik');

      await folders.setFavorite(parent.id, true);
      expect((await folders.getById(parent.id))!.isFavorite, 1);

      await expectLater(
        folders.create(parentId: 'yok', name: 'Yetim'),
        throwsStateError,
      );
      await expectLater(folders.create(name: '   '), throwsArgumentError);
    });

    test('taşıma döngüsünü reddeder, köke taşıyabilir', () async {
      final FolderRow a = await folders.create(name: 'A');
      final FolderRow b = await folders.create(parentId: a.id, name: 'B');
      final FolderRow c = await folders.create(parentId: b.id, name: 'C');

      await expectLater(folders.move(a.id, a.id), throwsStateError);
      await expectLater(folders.move(a.id, c.id), throwsStateError);

      final FolderRow moved = await folders.move(c.id, null);
      expect(moved.parentId, isNull);

      final List<FolderRow> active = await folders.listActive();
      final List<String> names = active.map((FolderRow f) => f.name).toList();
      expect(names, containsAll(<String>['A', 'B', 'C']));

      final List<FolderRow> chain = await folders.breadcrumb(b.id);
      expect(chain.map((FolderRow f) => f.id), <String>[a.id, b.id]);
    });

    test('çöp klasör alt ağacını görünümden düşürür, geri alınca döner', () async {
      final FolderRow parent = await folders.create(name: 'Arşiv');
      final DocumentRow inParent = await docs.createNotebook(
        const CreateNotebookInput(title: 'Kök Not', folderId: null),
      );
      final FolderRow child = await folders.create(
        parentId: parent.id,
        name: 'Alt',
      );
      final DocumentRow nested = await docs.createNotebook(
        CreateNotebookInput(title: 'İçerideki', folderId: parent.id),
      );
      final DocumentRow deep = await docs.createNotebook(
        CreateNotebookInput(title: 'Derindeki', folderId: child.id),
      );

      await folders.trash(parent.id);

      List<LibraryItem> rootItems = await docs.watchLibrary().first;
      expect(rootItems.map((LibraryItem i) => i.id), <String>[inParent.id]);
      expect(await docs.watchLibrary(folderId: parent.id).first, isEmpty);
      expect(await docs.watchLibrary(folderId: child.id).first, isEmpty);

      List<LibraryHit> hits = await search.search('içerideki');
      expect(hits, isEmpty);
      hits = await search.search('derindeki');
      expect(hits, isEmpty);

      final List<TrashItem> trashed = await trash.watch().first;
      expect(trashed.map((TrashItem t) => t.id), <String>[parent.id]);
      expect(trashed.single.kind, 'folder');

      // Alt ağaçtaki açık sekmeler kapatılır.
      final List<OpenTabRow> tabs = await db.select(db.openTabs).get();
      expect(tabs.map((OpenTabRow t) => t.documentId), <String>[inParent.id]);
      expect(tabs.single.isActive, 1);

      await folders.restore(parent.id);
      rootItems = await docs.watchLibrary().first;
      expect(rootItems.length, 2);
      expect(await docs.watchLibrary(folderId: parent.id).first, hasLength(2));
      expect(await docs.watchLibrary(folderId: child.id).first, hasLength(1));
      expect((await docs.getDocument(nested.id))!.deletedAt, isNull);
      expect((await docs.getDocument(deep.id))!.deletedAt, isNull);
    });

    test('kalıcı silme alt ağacı, sayfaları, nesneleri ve sekmeleri temizler', () async {
      final FolderRow parent = await folders.create(name: 'Silinecek');
      await folders.create(parentId: parent.id, name: 'Alt');
      final DocumentRow doc = await docs.createNotebook(
        CreateNotebookInput(title: 'Derin Defter', folderId: parent.id),
      );
      final PageRow page = (await db.select(db.pages).get()).single;
      await objects.addStroke(
        page.id,
        encodeInkForTest(),
        const StrokeStyle(color: 0xFF1B1B1B, width: 4),
      );
      await db.customStatement(
        'INSERT INTO page_search (page_id, document_id, source, content) VALUES (?, ?, ?, ?)',
        <Object?>[page.id, doc.id, 'typed', 'silinecek'],
      );

      await folders.trash(parent.id);
      await folders.purge(parent.id);

      expect(await db.select(db.folders).get(), isEmpty);
      expect(await db.select(db.documents).get(), isEmpty);
      expect(await db.select(db.pages).get(), isEmpty);
      expect(await db.select(db.pageObjects).get(), isEmpty);
      expect(await db.select(db.openTabs).get(), isEmpty);
      final List<QueryRow> searchRows = await db
          .customSelect('SELECT * FROM page_search')
          .get();
      expect(searchRows, isEmpty);
    });
  });

  group('DocumentRepository kitaplık işlemleri (#2, #38, #41)', () {
    test('klasör kapsamı, sıralama ve favoriler', () async {
      final DocumentRow zeta = await docs.createNotebook(
        const CreateNotebookInput(title: 'Zeta'),
      );
      final FolderRow folder = await folders.create(name: 'Beta Klasör');
      final DocumentRow alpha = await docs.createNotebook(
        CreateNotebookInput(title: 'Alpha', folderId: folder.id),
      );
      final DocumentRow middle = await docs.createNotebook(
        const CreateNotebookInput(title: 'Çağrı'),
      );

      final List<LibraryItem> rootByName = await docs
          .watchLibrary(sort: LibrarySort.name)
          .first;
      expect(rootByName.map((LibraryItem i) => i.title), <String>[
        'Beta Klasör',
        'Çağrı',
        'Zeta',
      ]);

      final List<LibraryItem> rootByDate = await docs
          .watchLibrary(sort: LibrarySort.date)
          .first;
      expect(rootByDate.map((LibraryItem i) => i.id), contains(zeta.id));
      expect(rootByDate.map((LibraryItem i) => i.id), contains(middle.id));
      expect(rootByDate.map((LibraryItem i) => i.id), isNot(contains(alpha.id)));

      final List<LibraryItem> folderItems = await docs
          .watchLibrary(folderId: folder.id)
          .first;
      expect(folderItems.map((LibraryItem i) => i.title), <String>['Alpha']);

      await docs.setFavorite(zeta.id, true);
      await folders.setFavorite(folder.id, true);
      await docs.setFavorite(alpha.id, true);
      final List<LibraryItem> favorites = await docs.watchFavorites().first;
      expect(favorites.map((LibraryItem i) => i.id), containsAll(<String>[
        zeta.id,
        folder.id,
        alpha.id,
      ]));
      expect(favorites.length, 3);

      await docs.setFavorite(zeta.id, false);
      final List<LibraryItem> afterUnstar = await docs.watchFavorites().first;
      expect(afterUnstar.map((LibraryItem i) => i.id), isNot(contains(zeta.id)));
    });

    test('yeniden adlandırma, taşıma ve çoğaltma', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Fizik'),
      );
      final FolderRow folder = await folders.create(name: 'Dönem 1');
      final DocumentRow renamed = await docs.rename(doc.id, '  Fizik Notları ');
      expect(renamed.title, 'Fizik Notları');
      expect(renamed.titleFolded, 'fizik notları');
      await expectLater(docs.rename(doc.id, '  '), throwsArgumentError);

      await docs.move(doc.id, folder.id);
      expect(await docs.watchLibrary().first, hasLength(1));
      expect(await docs.watchLibrary(folderId: folder.id).first, hasLength(1));
      final DocumentRow rootAgain = await docs.move(doc.id, null);
      expect(rootAgain.folderId, isNull);

      // İkinci sayfa + nesne + arama satırı ekle.
      final List<PageRow> pages =
          await (db.select(db.pages)..orderBy(<OrderingTerm Function(Pages)>[
                (Pages p) => OrderingTerm.asc(p.position),
              ])).get();
      final PageRow firstPage = pages.single;
      const String secondPageId = 'second-page-fixed';
      await db.into(db.pages).insert(
        PagesCompanion.insert(
          id: secondPageId,
          documentId: doc.id,
          position: 1,
          templateId: const Value<String?>('kareli'),
          width: 595.28,
          height: 841.89,
        ),
      );
      await objects.addStroke(
        firstPage.id,
        encodeInkForTest(),
        const StrokeStyle(color: 0xFF1B1B1B, width: 4),
      );
      await objects.addStroke(
        secondPageId,
        encodeInkForTest(),
        const StrokeStyle(color: 0xFF2563A6, width: 2),
      );
      await db.customStatement(
        'INSERT INTO page_search (page_id, document_id, source, content) VALUES (?, ?, ?, ?)',
        <Object?>[firstPage.id, doc.id, 'typed', 'fizik notu'],
      );

      final Set<String> sourceObjectIds = (await db.select(db.pageObjects).get())
          .map((PageObjectRow o) => o.id)
          .toSet();
      final DocumentRow copy = await docs.duplicate(doc.id);
      expect(copy.id, isNot(doc.id));
      expect(copy.title, 'Fizik Notları (1)');
      expect(copy.folderId, isNull);
      expect(copy.isFavorite, 0);
      expect(copy.lastOpenedAt, isNull);

      final List<PageRow> copyPages = await (db.select(db.pages)
            ..where((Pages p) => p.documentId.equals(copy.id))
            ..orderBy(<OrderingTerm Function(Pages)>[(Pages p) => OrderingTerm.asc(p.position)]))
          .get();
      expect(copyPages.length, 2);
      expect(copyPages.map((PageRow p) => p.position), <int>[0, 1]);
      final List<PageObjectRow> copyObjects = await (db.select(db.pageObjects)
            ..where((PageObjects o) => o.pageId.isIn(copyPages.map((PageRow p) => p.id))))
          .get();
      expect(copyObjects.length, 2);
      for (final PageObjectRow object in copyObjects) {
        expect(sourceObjectIds, isNot(contains(object.id)));
        expect(object.pageId, isIn(copyPages.map((PageRow p) => p.id)));
      }
      final List<QueryRow> copySearch = await db
          .customSelect(
            'SELECT * FROM page_search WHERE document_id = ?',
            variables: <Variable<Object>>[Variable<String>(copy.id)],
          )
          .get();
      expect(copySearch.length, 1);
      expect(copySearch.single.read<String>('page_id'), copyPages.first.id);

      final DocumentRow copy2 = await docs.duplicate(doc.id);
      expect(copy2.title, 'Fizik Notları (2)');
    });

    test('çöpe taşıma sekme kapatır, geri alır, kalıcı siler', () async {
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Çöplük'),
      );
      final PageRow page = (await db.select(db.pages).get()).single;
      await objects.addStroke(
        page.id,
        encodeInkForTest(),
        const StrokeStyle(color: 0xFF1B1B1B, width: 4),
      );

      await docs.trash(<String>[doc.id]);
      expect(await docs.watchLibrary().first, isEmpty);
      expect((await docs.getDocument(doc.id))!.deletedAt, isNotNull);
      expect(await db.select(db.openTabs).get(), isEmpty);
      expect((await settings.get()).lastOpenedDocumentId, isNull);

      final List<TrashItem> trashItems = await trash.watch().first;
      expect(trashItems.single.id, doc.id);
      expect(trashItems.single.kind, 'document');
      expect(trashItems.single.type, 'notebook');

      await docs.restore(<String>[doc.id]);
      expect(await docs.watchLibrary().first, hasLength(1));
      expect(await db.select(db.openTabs).get(), isEmpty);
      expect(await db.select(db.pageObjects).get(), hasLength(1));

      await docs.trash(<String>[doc.id]);
      await docs.purge(<String>[doc.id]);
      expect(await db.select(db.documents).get(), isEmpty);
      expect(await db.select(db.pages).get(), isEmpty);
      expect(await db.select(db.pageObjects).get(), isEmpty);
      expect(await trash.watch().first, isEmpty);
    });
  });

  group('TrashRepository (#39)', () {
    test('filtre, sıralama ve boşaltma', () async {
      final DocumentRow oldDoc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Alfa Defter'),
      );
      final DocumentRow zDoc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Zeta Defter'),
      );
      final FolderRow folder = await folders.create(name: 'Klasör Bir');

      await docs.trash(<String>[oldDoc.id]);
      await docs.trash(<String>[zDoc.id]);
      await folders.trash(folder.id);

      final List<TrashItem> byDate = await trash.watch().first;
      expect(byDate.map((TrashItem t) => t.id), <String>[
        folder.id,
        zDoc.id,
        oldDoc.id,
      ]);

      final List<TrashItem> byName = await trash
          .watch(sort: LibrarySort.name)
          .first;
      expect(byName.map((TrashItem t) => t.title), <String>[
        'Alfa Defter',
        'Klasör Bir',
        'Zeta Defter',
      ]);

      final List<TrashItem> onlyFolders = await trash
          .watch(filter: TrashFilter.folder)
          .first;
      expect(onlyFolders.map((TrashItem t) => t.kind), <String>['folder']);

      final List<TrashItem> onlyNotebooks = await trash
          .watch(filter: TrashFilter.notebook)
          .first;
      expect(onlyNotebooks.length, 2);
      expect(onlyNotebooks.every((TrashItem t) => t.kind == 'document'), isTrue);

      expect(await trash.watch(filter: TrashFilter.pdf).first, isEmpty);
      expect(await trash.watch(filter: TrashFilter.whiteboard).first, isEmpty);

      // Tek öğeyi kalıcı silme.
      await trash.purgeItem(onlyFolders.single);
      expect(await db.select(db.folders).get(), isEmpty);

      await trash.emptyTrash();
      expect(await db.select(db.documents).get(), isEmpty);
      expect(await trash.watch().first, isEmpty);
      // Boşaltma idempotent.
      await trash.emptyTrash();
    });
  });

  group('LibrarySearchRepository (#40)', () {
    test('Türkçe katlama, klasör ve çöp dışlama, joker kaçışı', () async {
      final DocumentRow fizik = await docs.createNotebook(
        const CreateNotebookInput(title: 'Fizik Notları'),
      );
      await docs.createNotebook(const CreateNotebookInput(title: 'Matematik'));
      final FolderRow folder = await folders.create(name: 'FİZİK Arşivi');
      final DocumentRow nested = await docs.createNotebook(
        CreateNotebookInput(title: 'İç İçe Fizik', folderId: folder.id),
      );
      await docs.createNotebook(const CreateNotebookInput(title: 'Yüzde %100'));
      await docs.createNotebook(const CreateNotebookInput(title: 'Alt_Çizgi'));

      final List<LibraryHit> lower = await search.search('fizik');
      expect(lower.length, 3);
      expect(lower.map((LibraryHit h) => h.id), containsAll(<String>[
        fizik.id,
        folder.id,
        nested.id,
      ]));

      final List<LibraryHit> dottedUpper = await search.search('FİZİK');
      expect(dottedUpper.length, 3);

      final List<LibraryHit> ic = await search.search('iç');
      expect(ic.map((LibraryHit h) => h.id), <String>[nested.id]);

      final List<LibraryHit> percent = await search.search('%');
      expect(percent.length, 1);
      expect(percent.single.title, 'Yüzde %100');

      final List<LibraryHit> underscore = await search.search('_');
      expect(underscore.length, 1);
      expect(underscore.single.title, 'Alt_Çizgi');

      expect(await search.search('   '), isEmpty);

      // Klasör çöpü alt belgeyi de aramadan düşürür.
      await folders.trash(folder.id);
      final List<LibraryHit> afterTrash = await search.search('fizik');
      expect(afterTrash.map((LibraryHit h) => h.id), <String>[fizik.id]);
    });
  });

  group('SettingsRepository (#3, #4, #44)', () {
    test('tema/profil güncellemesi, varsayılanlar ve doğrulama', () async {
      final List<AppSettingsRow> emitted = <AppSettingsRow>[];
      final sub = settings.watch().listen(emitted.add);
      await pumpEventQueue();

      final AppSettingsRow updated = await settings.update(
        const AppSettingsPatch(
          displayName: '  Deniz  ',
          avatarInitial: 'D',
          theme: 'dark',
          locale: 'tr',
          quickResume: false,
          openAsTabs: true,
          alignObjects: false,
          toolbarItems: <String>['pen', 'eraser'],
          lassoFilter: <String, bool>{'handwriting': true, 'images': false},
          defaultPaperColor: 'white',
        ),
      );
      await pumpEventQueue();
      expect(updated.displayName, 'Deniz');
      expect(updated.avatarInitial, 'D');
      expect(updated.theme, 'dark');
      expect(updated.quickResume, 0);
      expect(updated.openAsTabs, 1);
      expect(updated.alignObjects, 0);
      expect(updated.toolbarItems, '["pen","eraser"]');
      expect(updated.lassoFilter, '{"handwriting":true,"images":false}');
      // #44 varsayılanlara dokunmaz.
      expect(updated.defaultPaperColor, 'yellow');
      expect(emitted.length, greaterThanOrEqualTo(2));

      final AppSettingsRow defaults = await settings.updateDefaults(
        const AppSettingsPatch(
          defaultTemplateId: 'bos',
          defaultCoverKey: 'navy',
          defaultPaperColor: 'cream',
          defaultLanguage: 'en',
          defaultOrientation: 'landscape',
          theme: 'light',
        ),
      );
      expect(defaults.defaultTemplateId, 'bos');
      expect(defaults.defaultCoverKey, 'navy');
      expect(defaults.defaultPaperColor, 'cream');
      expect(defaults.defaultLanguage, 'en');
      expect(defaults.defaultOrientation, 'landscape');
      expect(defaults.theme, 'dark');

      final AppSettingsRow themed = await settings.setTheme('light');
      expect(themed.theme, 'light');

      await expectLater(
        settings.update(const AppSettingsPatch(theme: 'neon')),
        throwsArgumentError,
      );
      await expectLater(
        settings.update(const AppSettingsPatch(locale: 'de')),
        throwsArgumentError,
      );
      await expectLater(
        settings.updateDefaults(const AppSettingsPatch(defaultOrientation: 'x')),
        throwsArgumentError,
      );
      await expectLater(
        settings.update(const AppSettingsPatch(displayName: ' ')),
        throwsArgumentError,
      );
      await sub.cancel();
    });
  });

  group('CleanupWorker (#47)', () {
    test('30 günü geçen çöpü, yetim medyayı ve arama satırını temizler',
        () async {
      final Directory temp = await Directory.systemTemp.createTemp(
        'x_notebook_cleanup_',
      );
      final Directory mediaDir = Directory(p.join(temp.path, 'media'));
      await mediaDir.create(recursive: true);
      try {
        final int base = now;
        final int day = const Duration(days: 1).inMilliseconds;

        // Eski kopya: 31 gün önce çöpe atılmış belge.
        now = base;
        final DocumentRow oldDoc = await docs.createNotebook(
          const CreateNotebookInput(title: 'Eski Çöp'),
        );
        await docs.trash(<String>[oldDoc.id]);

        // Eski klasör + içindeki belge.
        final FolderRow oldFolder = await folders.create(name: 'Eski Klasör');
        final DocumentRow inOldFolder = await docs.createNotebook(
          CreateNotebookInput(title: 'Eski İçerik', folderId: oldFolder.id),
        );
        await folders.trash(oldFolder.id);

        // Yeni çöp: temizlenmemeli.
        now = base + 31 * day;
        final DocumentRow recentDoc = await docs.createNotebook(
          const CreateNotebookInput(title: 'Yeni Çöp'),
        );
        await docs.trash(<String>[recentDoc.id]);

        // Yetim medya satırı + dosyası.
        final File orphanFile = File(p.join(mediaDir.path, 'orphan.pdf'));
        await orphanFile.writeAsString('orphan');
        await db.into(db.mediaFiles).insert(
          MediaFilesCompanion.insert(
            id: 'media-orphan',
            kind: 'pdf',
            storagePath: 'orphan.pdf',
            mimeType: 'application/pdf',
            byteSize: 6,
          ),
        );

        // Referanslı medya: korunmalı.
        final File keptFile = File(p.join(mediaDir.path, 'kept.pdf'));
        await keptFile.writeAsString('kept');
        await db.into(db.mediaFiles).insert(
          MediaFilesCompanion.insert(
            id: 'media-kept',
            kind: 'pdf',
            storagePath: 'kept.pdf',
            mimeType: 'application/pdf',
            byteSize: 4,
          ),
        );
        final DocumentRow keepDoc = await docs.createNotebook(
          const CreateNotebookInput(title: 'PDF Tutucu'),
        );
        await (db.update(db.documents)
              ..where((Documents d) => d.id.equals(keepDoc.id)))
            .write(
              const DocumentsCompanion(sourceMediaId: Value<String?>('media-kept')),
            );

        // Yetim arama satırı.
        await db.customStatement(
          'INSERT INTO page_search (page_id, document_id, source, content) VALUES (?, ?, ?, ?)',
          <Object?>['orphan-page', 'orphan-doc', 'typed', 'yetim metin'],
        );

        final CleanupWorker worker = CleanupWorker(
          db,
          mediaRoot: mediaDir,
          clock: () => base + 31 * day,
        );
        final CleanupReport report = await worker.run();

        expect(report.expiredDocuments, greaterThanOrEqualTo(1));
        expect(report.expiredFolders, 1);
        expect(report.removedMediaRows, 1);
        expect(report.removedMediaFiles, 1);
        expect(report.removedSearchRows, greaterThanOrEqualTo(1));
        expect(report.expiredTrash, greaterThanOrEqualTo(2));

        expect(await docs.getDocument(oldDoc.id), isNull);
        expect(await docs.getDocument(inOldFolder.id), isNull);
        expect((await docs.getDocument(keepDoc.id)), isNotNull);
        final DocumentRow recent = (await docs.getDocument(recentDoc.id))!;
        expect(recent.deletedAt, isNotNull);

        expect(await orphanFile.exists(), isFalse);
        expect(await keptFile.exists(), isTrue);
        final List<MediaFileRow> media = await db.select(db.mediaFiles).get();
        expect(media.map((MediaFileRow m) => m.id), <String>['media-kept']);

        final List<QueryRow> orphanSearchCount = await db
            .customSelect(
              "SELECT COUNT(*) AS c FROM page_search WHERE page_id = 'orphan-page'",
            )
            .get();
        expect(orphanSearchCount.single.read<int>('c'), 0);

        // Yeni çöp 30 günü dolunca temizlenir.
        final CleanupReport later = await CleanupWorker(
          db,
          mediaRoot: mediaDir,
          clock: () => base + 70 * day,
        ).run();
        expect(later.expiredDocuments, 1);
        expect(await docs.getDocument(recentDoc.id), isNull);
      } finally {
        if (await temp.exists()) await temp.delete(recursive: true);
      }
    });
  });
}

Float32List encodeInkForTest() {
  return encodeInkPoints(<InkPoint>[
    InkPoint(x: 1, y: 2, pressure: 1, tMs: 0),
    InkPoint(x: 3, y: 4, pressure: 1, tMs: 16),
  ]);
}
