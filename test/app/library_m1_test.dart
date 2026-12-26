import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/routes.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/folder_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/data/repositories/trash_repository.dart';
import 'package:x_notebook/design_system/primitives.dart';
import 'package:x_notebook/features/library/library_widgets.dart';

import '../support/app_pump.dart';

Finder cardByKey(String prefix, String id) =>
    find.byKey(ValueKey<String>('$prefix-$id'));

Finder menuButtonIn(String cardKey, String tooltip) => find.descendant(
  of: find.byKey(ValueKey<String>(cardKey)),
  matching: find.byTooltip(tooltip),
);

bool isBefore(WidgetTester tester, Finder a, Finder b) {
  final Offset pa = tester.getTopLeft(a);
  final Offset pb = tester.getTopLeft(b);
  return pa.dy < pb.dy || (pa.dy == pb.dy && pa.dx < pb.dx);
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'S02: sıralama, iç içe klasör oluşturma, yıldız ve S03 favoriler',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      int t = testNowMs - 100000;
      final DocumentRepository docs = DocumentRepository(
        db,
        clock: () {
          t += 1000;
          return t;
        },
      );
      final DocumentRow alfa = await docs.createNotebook(
        const CreateNotebookInput(title: 'Alfa'),
      );
      final DocumentRow zeta = await docs.createNotebook(
        const CreateNotebookInput(title: 'Zeta'),
      );

      await pumpLibraryApp(tester, db);
      expect(find.text('Belgeler'), findsWidgets);

      // Tarih sıralaması: yeni güncellenen Zeta önce.
      expect(
        isBefore(
          tester,
          cardByKey('doc-card', zeta.id),
          cardByKey('doc-card', alfa.id),
        ),
        isTrue,
      );

      // Tarih → Ad sıralaması.
      await tester.tap(find.text('Tarih'));
      await pumpUi(tester);
      expect(find.text('Ad'), findsOneWidget);
      expect(find.text('Tür'), findsOneWidget);
      await tester.tap(find.text('Ad'));
      await pumpUi(tester);
      expect(
        isBefore(
          tester,
          cardByKey('doc-card', alfa.id),
          cardByKey('doc-card', zeta.id),
        ),
        isTrue,
      );

      await tester.tap(find.byTooltip('Seç'));
      await pumpUi(tester);
      for (final doc in [alfa, zeta]) {
        await tester.tap(cardByKey('doc-card', doc.id));
        await pumpUi(tester);
      }
      expect(find.text('2 seçildi'), findsOneWidget);
      await tester.tap(find.text('Vazgeç'));
      await pumpUi(tester);

      // S07 tüm yerel satırlar açık.
      await tester.tap(find.text('Yeni'));
      await pumpUi(tester);
      for (final String label in <String>[
        'Not Defteri',
        'Metin belgesi',
        'Beyaz tahta',
        'Hızlı not',
        'Resim',
        'Fotoğraf çek',
        'Klasör',
        'İçe aktar',
      ]) {
        expect(find.text(label), findsOneWidget, reason: '$label satırı yok');
      }
      await tester.tap(find.text('Klasör'));
      await pumpUi(tester, frames: 12);
      expect(find.text('Yeni klasör'), findsOneWidget);

      final Finder folderField = find.descendant(
        of: find.byKey(const ValueKey<String>('folder-name-input')),
        matching: find.byType(TextField),
      );
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = FakeViewPadding(
        bottom: tester.view.physicalSize.height - 390,
      );
      await tester.pumpAndSettle();
      await tester.enterText(folderField, 'Ders Notları');
      await pumpUi(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('folder-color-green')),
      );
      await pumpUi(tester);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oluştur'));
      await pumpUntil(
        tester,
        () async =>
            t > 0 &&
            (await db.select(db.folders).get()).any(
              (FolderRow f) => f.name == 'Ders Notları',
            ),
        reason: 'klasör oluşmadı',
      );
      await pumpUi(tester, frames: 40);
      final FolderRow parent = (await db.select(db.folders).get()).single;
      expect(parent.colorKey, 'green');
      expect(parent.parentId, isNull);
      expect(find.text('Ders Notları'), findsWidgets);

      // S15 içinde alt klasör.
      await tester.tap(find.text('Yeni').last);
      await pumpUi(tester);
      await tester.tap(find.text('Klasör'));
      await pumpUi(tester, frames: 12);
      final Finder childField = find.descendant(
        of: find.byKey(const ValueKey<String>('folder-name-input')),
        matching: find.byType(TextField),
      );
      await tester.enterText(childField, 'Fizik');
      await pumpUi(tester);
      await tester.tap(find.text('Oluştur'));
      await pumpUntil(
        tester,
        () async => (await db.select(db.folders).get()).any(
          (FolderRow f) => f.name == 'Fizik' && f.parentId == parent.id,
        ),
        reason: 'alt klasör oluşmadı',
      );
      await pumpUi(tester, frames: 40);
      final FolderRow child = (await db.select(db.folders).get()).firstWhere(
        (FolderRow f) => f.name == 'Fizik',
      );
      expect(find.text('Fizik'), findsWidgets);

      // Geri: Fizik → Ders Notları → kitaplık kökü.
      await tester.tap(find.byKey(ValueKey<String>('folder-back-${child.id}')));
      await pumpUi(tester, frames: 40);
      expect(
        find.byKey(ValueKey<String>('folder-back-${parent.id}')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(ValueKey<String>('folder-back-${parent.id}')),
      );
      await pumpUi(tester, frames: 40);
      expect(cardByKey('folder-card', parent.id), findsOneWidget);

      // Yıldızla: belge Sık kullanılanlar'a düşer.
      final Finder star = find.descendant(
        of: cardByKey('doc-card', zeta.id),
        matching: find.byTooltip('Favorilere ekle'),
      );
      expect(star, findsOneWidget);
      expect(tester.getSize(star), const Size.square(44));
      await tester.tap(star);
      await pumpUntil(
        tester,
        () async => (await docs.getDocument(zeta.id))!.isFavorite == 1,
        reason: 'favori yazılmadı',
      );

      await tester.tap(find.text('Sık kullanılanlar'));
      await pumpUi(tester, frames: 40);
      expect(find.text('Sık kullanılanlar'), findsWidgets);
      expect(cardByKey('doc-card', zeta.id), findsOneWidget);
      expect(cardByKey('doc-card', alfa.id), findsNothing);

      // Yıldızı kaldır → favoriler boşalır.
      final Finder filledStar = find.descendant(
        of: cardByKey('doc-card', zeta.id),
        matching: find.byTooltip('Favorilerden çıkar'),
      );
      await tester.tap(filledStar);
      await pumpUntil(
        tester,
        () async => find.text('Henüz favorin yok').evaluate().isNotEmpty,
        reason: 'favoriler boşalmadı',
      );
      expect(find.text('Henüz favorin yok'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets('S02 kart menüsü: yeniden adlandır, çoğalt, taşı', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final DocumentRepository docs = DocumentRepository(
      db,
      clock: () => testNowMs,
    );
    final FolderRepository folders = FolderRepository(
      db,
      clock: () => testNowMs,
    );
    final DocumentRow doc = await docs.createNotebook(
      const CreateNotebookInput(title: 'Fizik'),
    );
    final FolderRow folder = await folders.create(name: 'Dersler');
    await pumpLibraryApp(tester, db);

    final String cardKey = 'doc-card-${doc.id}';
    await tester.tap(menuButtonIn(cardKey, 'Belge seçenekleri'));
    await pumpUi(tester);
    expect(find.text('Yeniden Adlandır'), findsOneWidget);
    expect(find.text('Çoğalt'), findsOneWidget);
    expect(find.text('Taşı'), findsOneWidget);
    expect(find.text('Çöpe taşı'), findsOneWidget);

    await tester.tap(find.text('Yeniden Adlandır'));
    await pumpUi(tester, frames: 12);
    final Finder renameField = find.descendant(
      of: find.byKey(const ValueKey<String>('library-text-input')),
      matching: find.byType(TextField),
    );
    await tester.enterText(renameField, 'Fizik II');
    await pumpUi(tester);
    await tester.tap(find.text('Kaydet'));
    await pumpUntil(
      tester,
      () async => (await docs.getDocument(doc.id))!.title == 'Fizik II',
      reason: 'ad değişmedi',
    );
    await pumpUi(tester);

    await tester.tap(menuButtonIn(cardKey, 'Belge seçenekleri'));
    await pumpUi(tester);
    await tester.tap(find.text('Çoğalt'));
    await pumpUntil(
      tester,
      () async => (await db.select(db.documents).get()).length == 2,
      reason: 'kopya oluşmadı',
    );
    await pumpUi(tester);
    final List<DocumentRow> all = await db.select(db.documents).get();
    final DocumentRow copy = all.firstWhere((DocumentRow d) => d.id != doc.id);
    expect(copy.title, 'Fizik II (1)');
    expect(cardByKey('doc-card', copy.id), findsOneWidget);

    await tester.tap(menuButtonIn(cardKey, 'Belge seçenekleri'));
    await pumpUi(tester);
    await tester.tap(find.text('Taşı'));
    await pumpUi(tester, frames: 12);
    expect(find.text('Belgeyi taşı'), findsOneWidget);
    final Finder target = find.byKey(
      ValueKey<String>('move-target-${folder.id}'),
    );
    expect(target, findsOneWidget);
    await tester.tap(target);
    await pumpUntil(
      tester,
      () async => (await docs.getDocument(doc.id))!.folderId == folder.id,
      reason: 'belge taşınmadı',
    );
    await pumpUi(tester);
    expect(cardByKey('doc-card', doc.id), findsNothing);
    expect(cardByKey('doc-card', copy.id), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });

  testWidgets('S06 Çöp: filtre, geri al, kalıcı sil ve boşalt', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    int t = testNowMs;
    final DocumentRepository docs = DocumentRepository(
      db,
      clock: () {
        t += 1000;
        return t;
      },
    );
    final FolderRepository folders = FolderRepository(
      db,
      clock: () {
        t += 1000;
        return t;
      },
    );
    final DocumentRow keepDoc = await docs.createNotebook(
      const CreateNotebookInput(title: 'Kalan Defter'),
    );
    final DocumentRow trashDoc = await docs.createNotebook(
      const CreateNotebookInput(title: 'Çöpe Giden'),
    );
    final FolderRow trashFolder = await folders.create(name: 'Eski Klasör');
    await docs.trash(<String>[trashDoc.id]);
    await folders.trash(trashFolder.id);

    final TrashRepository trashRepo = TrashRepository(db);
    expect(await trashRepo.watch().first, hasLength(2));

    await pumpLibraryApp(tester, db);
    await tester.tap(find.text('Çöp'));
    await pumpUi(tester, frames: 40);
    expect(find.text('Boşalt'), findsOneWidget);
    expect(find.text('Herhangi Biri'), findsOneWidget);
    expect(cardByKey('trash-card', trashDoc.id), findsOneWidget);
    expect(cardByKey('trash-card', trashFolder.id), findsOneWidget);

    // Filtre: Not defteri → yalnız belge.
    await tester.tap(find.text('Herhangi Biri'));
    await pumpUi(tester);
    await tester.tap(find.text('Not defteri').last);
    await pumpUi(tester);
    expect(cardByKey('trash-card', trashDoc.id), findsOneWidget);
    expect(cardByKey('trash-card', trashFolder.id), findsNothing);

    // Filtreyi sıfırla, belgeyi geri al.
    await tester.tap(find.text('Not defteri').last);
    await pumpUi(tester);
    await tester.tap(find.text('Herhangi Biri').last);
    await pumpUi(tester);
    expect(cardByKey('trash-card', trashFolder.id), findsOneWidget);

    await tester.tap(cardByKey('trash-card', trashDoc.id));
    await pumpUi(tester);
    expect(find.text('Geri al'), findsOneWidget);
    expect(find.text('Kalıcı olarak sil'), findsOneWidget);
    await tester.tap(find.text('Geri al'));
    await pumpUntil(
      tester,
      () async =>
          (await docs.getDocument(trashDoc.id))!.deletedAt == null &&
          cardByKey('trash-card', trashDoc.id).evaluate().isEmpty,
      reason: 'belge geri alınmadı',
    );
    await pumpUi(tester);

    // Klasörü kalıcı sil (onay).
    await tester.tap(
      menuButtonIn('trash-card-${trashFolder.id}', 'Çöp seçenekleri'),
    );
    await pumpUi(tester);
    await tester.tap(find.text('Kalıcı olarak sil'));
    await pumpUi(tester, frames: 12);
    expect(find.text('Kalıcı olarak silinsin mi?'), findsOneWidget);
    await tester.tap(find.text('Kalıcı sil'));
    await pumpUntil(
      tester,
      () async => (await folders.getById(trashFolder.id)) == null,
      reason: 'klasör kalıcı silinmedi',
    );
    await pumpUi(tester);

    // Kalan belgeyi çöpe atıp çöpü boşalt.
    await docs.trash(<String>[keepDoc.id]);
    await pumpUntil(
      tester,
      () async => cardByKey('trash-card', keepDoc.id).evaluate().isNotEmpty,
      reason: 'ikinci çöp kartı gelmedi',
    );
    await tester.tap(find.text('Boşalt'));
    await pumpUi(tester, frames: 12);
    expect(find.text('Çöpü boşalt'), findsOneWidget);
    final Finder confirm = find.descendant(
      of: find.byType(AppModalSurface),
      matching: find.text('Boşalt'),
    );
    await tester.tap(confirm);
    await pumpUntil(
      tester,
      () async => find.text('Çöp boş').evaluate().isNotEmpty,
      reason: 'çöp boşalmadı',
    );
    expect(await db.select(db.documents).get(), hasLength(1));
    expect((await db.select(db.documents).get()).single.id, trashDoc.id);
    expect(find.text('Çöp boş'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });

  testWidgets('S24 arama: Türkçe katlama, sonuç, boş ve sonuç yok durumu', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final DocumentRepository docs = DocumentRepository(
      db,
      clock: () => testNowMs,
    );
    final FolderRepository folders = FolderRepository(
      db,
      clock: () => testNowMs,
    );
    final DocumentRow fizik = await docs.createNotebook(
      const CreateNotebookInput(title: 'Fizik Notları'),
    );
    await docs.createNotebook(const CreateNotebookInput(title: 'Matematik'));
    final FolderRow folder = await folders.create(name: 'Fizik Arşivi');

    await pumpLibraryApp(tester, db);
    await tester.tap(find.byTooltip('Kitaplıkta ara'));
    await pumpUi(tester, frames: 40);
    expect(find.text('Aramaya hazır'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'fizik');
    await tester.pump(const Duration(milliseconds: 200));
    await pumpUntil(
      tester,
      () async => find.text('Başlıklar').evaluate().isNotEmpty,
      reason: 'arama sonucu gelmedi',
    );
    expect(cardByKey('doc-card', fizik.id), findsOneWidget);
    expect(cardByKey('folder-card', folder.id), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(LibraryItemGrid),
        matching: find.text('Matematik'),
      ),
      findsNothing,
    );

    await tester.tap(find.byTooltip('Aramayı temizle'));
    await pumpUi(tester);
    expect(find.text('Aramaya hazır'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'FİZİK');
    await tester.pump(const Duration(milliseconds: 200));
    await pumpUntil(
      tester,
      () async => find.text('Başlıklar').evaluate().isNotEmpty,
      reason: 'büyük harf araması sonuç vermedi',
    );
    expect(cardByKey('doc-card', fizik.id), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump(const Duration(milliseconds: 200));
    await pumpUntil(
      tester,
      () async => find.text('Sonuç bulunamadı').evaluate().isNotEmpty,
      reason: 'boş sonuç durumu gelmedi',
    );
    expect(find.text('Sonuç bulunamadı'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });

  testWidgets('S19 ayarlar iskeleti: profil, tema açık/koyu/sistem', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    await pumpLibraryApp(tester, db);

    await tester.tap(find.byTooltip('Ayarları aç'));
    await pumpUi(tester, frames: 14);
    expect(find.text('Hesap ve ayarlar'), findsOneWidget);
    expect(find.text('Yerel Kullanıcı'), findsOneWidget);
    expect(find.text('Çevrimdışı'), findsOneWidget);
    expect(find.text('Koyu'), findsOneWidget);
    expect(find.text('Sistem'), findsOneWidget);

    await tester.tap(find.text('Koyu'));
    await pumpUntil(
      tester,
      () async => (await SettingsRepository(db).get()).theme == 'dark',
      reason: 'koyu tema yazılmadı',
    );
    await pumpUi(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('Açık'));
    await pumpUntil(
      tester,
      () async => (await SettingsRepository(db).get()).theme == 'light',
      reason: 'açık tema yazılmadı',
    );
    await pumpUi(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await tester.tap(find.text('Sistem'));
    await pumpUntil(
      tester,
      () async => (await SettingsRepository(db).get()).theme == 'system',
      reason: 'sistem teması yazılmadı',
    );
    await pumpUi(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    expect(find.text('Yardım'), findsOneWidget);
    expect(find.text('Hakkında'), findsOneWidget);
    expect(find.text('Çıkış Yap'), findsNothing);
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });

  testWidgets('390 px dar düzen: S02, S03, S06, S15, S24 ve S19 taşmaz', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final DocumentRepository docs = DocumentRepository(
      db,
      clock: () => testNowMs,
    );
    final FolderRepository folders = FolderRepository(
      db,
      clock: () => testNowMs,
    );
    final DocumentRow rootDoc = await docs.createNotebook(
      const CreateNotebookInput(
        title: 'Çok Uzun Bir Not Defteri Başlığı Deneme Amaçlı Yazıldı 12345',
      ),
    );
    final FolderRow parent = await folders.create(
      name: 'Uzun Bir Klasör Adı Deneme Amaçlı Yazıldı 12345',
      colorKey: 'navy',
    );
    await folders.create(parentId: parent.id, name: 'Alt Klasör');
    await docs.createNotebook(
      CreateNotebookInput(title: 'Klasör İçindeki Defter', folderId: parent.id),
    );
    final DocumentRow trashed = await docs.createNotebook(
      const CreateNotebookInput(title: 'Çöpteki Uzun Başlıklı Defter 12345'),
    );
    await docs.trash(<String>[trashed.id]);

    await pumpLibraryApp(tester, db, size: const Size(390, 844));
    expect(find.text('Belgeler'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Yeni menüsü dar ekranda açılır.
    await tester.tap(find.text('Yeni'));
    await pumpUi(tester);
    expect(find.text('Yeni ne oluşturulsun?'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await pumpUi(tester);
    expect(tester.takeException(), isNull);

    final NavigatorState nav = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );

    // S03 dar çekmece üzerinden.
    await tester.tap(find.byTooltip('Gezinme menüsünü aç'));
    await pumpUi(tester, frames: 14);
    expect(find.text('Tüm veriler bu cihazda kalır.'), findsOneWidget);
    await tester.tap(find.text('Sık kullanılanlar').last);
    await pumpUi(tester, frames: 30);
    expect(find.text('Henüz favorin yok'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // S06
    nav.pushNamed(AppRoutes.trash);
    await pumpUi(tester, frames: 30);
    expect(cardByKey('trash-card', trashed.id), findsOneWidget);
    expect(tester.takeException(), isNull);

    // S15 klasör görünümü
    nav.pushNamed(AppRoutes.folder(parent.id));
    await pumpUi(tester, frames: 30);
    expect(find.textContaining('Uzun Bir Klasör'), findsWidgets);
    expect(tester.takeException(), isNull);

    // S24 arama
    nav.pushNamed(AppRoutes.search);
    await pumpUi(tester, frames: 30);
    await tester.enterText(find.byType(TextField), 'klasör');
    await tester.pump(const Duration(milliseconds: 200));
    await pumpUntil(
      tester,
      () async => find.text('Başlıklar').evaluate().isNotEmpty,
      reason: 'dar arama sonucu gelmedi',
    );
    expect(tester.takeException(), isNull);

    // S19 tam sayfa sarmalayıcı
    nav.pushNamed(AppRoutes.settings);
    await pumpUi(tester, frames: 30);
    expect(find.text('Hesap ve ayarlar'), findsOneWidget);
    expect(find.text('Koyu'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(cardByKey('doc-card', rootDoc.id), findsNothing);
    await disposeLibraryApp(tester, db);
  });
}
