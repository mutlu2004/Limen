import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/outline_repository.dart';
import 'package:x_notebook/data/repositories/page_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/data/repositories/tab_repository.dart';
import 'package:x_notebook/design_system/app_icons.dart';
import 'package:x_notebook/features/editor/editor_toolbar_items.dart';
import 'package:x_notebook/design_system/primitives.dart';

import '../support/app_pump.dart';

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
  // Sayfa geçişleri ve modal animasyonlarının oturmasını bekle.
  await tester.pump(const Duration(milliseconds: 400));
  await pumpUi(tester, frames: 4);
}

Future<void> openEditorFromLibrary(WidgetTester tester, String docId) async {
  final Finder card = find.byKey(ValueKey<String>('doc-card-$docId'));
  await tester.tap(card);
  await waitFor(
    tester,
    find.byKey(const ValueKey<String>('ink-canvas')),
    reason: 'editör açılmadı',
  );
}

Future<void> openPageMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Sayfa seçenekleri'));
  await pumpUi(tester);
  await waitFor(tester, find.byKey(const ValueKey<String>('page-menu-goto')));
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'S08: 18 şablon galerisi, akordeon, seçimler ve defter oluşturma',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      await pumpLibraryApp(tester, db);
      await tester.tap(find.text('Yeni'));
      await pumpUi(tester);
      await tester.tap(find.text('Not Defteri'));
      await waitFor(tester, find.text('Yeni not defteri'));

      // 18 tohum şablonun tamamı galeride.
      expect(
        find.byWidgetPredicate(
          (Widget w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('template-tile-'),
        ),
        findsNWidgets(18),
      );
      for (final String name in <String>[
        'Temel',
        'Yazım kâğıtları',
        'Planlayıcı',
        'Müzik',
      ]) {
        expect(find.text(name), findsWidgets, reason: '$name bölümü yok');
      }

      // Akordeon bölümü kapanıp açılır.
      await tapVisible(tester, find.text('Müzik'));
      expect(
        find.byKey(const ValueKey<String>('template-tile-gitar-notasi')),
        findsNothing,
      );
      await tapVisible(tester, find.text('Müzik'));
      expect(
        find.byKey(const ValueKey<String>('template-tile-gitar-notasi')),
        findsOneWidget,
      );

      // Kapak / kâğıt / dil / yön kontrolleri.
      await tapVisible(
        tester,
        find.byKey(const ValueKey<String>('template-cover-choice')),
      );
      expect(find.text('Lacivert'), findsOneWidget);
      await tester.tap(find.text('Lacivert'));
      await pumpUi(tester);
      await tapVisible(
        tester,
        find.byKey(const ValueKey<String>('template-paper-choice')),
      );
      await tester.tap(find.text('Beyaz kâğıt'));
      await pumpUi(tester);
      await tapVisible(
        tester,
        find.byKey(const ValueKey<String>('template-language-choice')),
      );
      await tester.tap(find.text('İngilizce'));
      await pumpUi(tester);
      await tapVisible(tester, find.text('Yatay'));

      await tapVisible(
        tester,
        find.byKey(const ValueKey<String>('template-tile-cornell')),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('template-tile-cornell')),
          matching: find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.check,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.text('Cornell düzeni'),
        findsNothing,
      ); // yalnız erişilebilirlik metni

      final Finder titleField = find.descendant(
        of: find.byKey(const ValueKey<String>('notebook-title-field')),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(titleField);
      await tester.enterText(titleField, 'Biyoloji');
      await pumpUi(tester);
      await tapVisible(tester, find.text('Oluştur'));
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('ink-canvas')),
        reason: 'yeni defter açılmadı',
      );

      final DocumentRow doc = (await db.select(db.documents).get()).single;
      expect(doc.title, 'Biyoloji');
      expect(doc.templateId, 'cornell');
      expect(doc.coverKey, 'navy');
      expect(doc.paperColor, 'white');
      expect(doc.language, 'en');
      expect(doc.orientation, 'landscape');
      final PageRow page = (await db.select(db.pages).get()).single;
      expect(page.templateId, 'cornell');
      expect(page.width, greaterThan(page.height));
      // Oluşturma varsayılanları değiştirmez.
      final AppSettingsRow settings = await SettingsRepository(db).get();
      expect(settings.defaultTemplateId, 'kareli');
      expect(settings.defaultCoverKey, 'plain_brown');
      expect(find.text('Biyoloji'), findsWidgets);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets('S19 → S08 varsayılan şablon yönetimi ve profil düzenleme', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    await pumpLibraryApp(tester, db);
    await tester.tap(find.byTooltip('Ayarları aç'));
    await pumpUi(tester, frames: 14);

    // Profil düzenleme.
    await tester.tap(find.byTooltip('Profili düzenle'));
    await waitFor(tester, find.text('Profili düzenle'));
    final Finder nameField = find.descendant(
      of: find.byKey(const ValueKey<String>('profile-name-field')),
      matching: find.byType(TextField),
    );
    final Finder initialField = find.descendant(
      of: find.byKey(const ValueKey<String>('profile-initial-field')),
      matching: find.byType(TextField),
    );
    await tester.enterText(nameField, 'Deniz');
    await tester.enterText(initialField, 'd');
    await pumpUi(tester);
    await tester.tap(find.text('Kaydet'));
    await pumpUntil(
      tester,
      () async => (await SettingsRepository(db).get()).displayName == 'Deniz',
      reason: 'profil kaydedilmedi',
    );
    await pumpUi(tester, frames: 6);
    final AppSettingsRow profile = await SettingsRepository(db).get();
    expect(profile.avatarInitial, 'D');
    expect(find.text('Deniz'), findsOneWidget);

    // Varsayılan şablon modalı.
    final Finder defaultRow = find.text('Varsayılan defter şablonu');
    await tester.ensureVisible(defaultRow);
    await tester.tap(defaultRow);
    await waitFor(tester, find.text('Varsayılan defter şablonu'));
    expect(
      find.text('Yeni not defterleri bu kapak, kâğıt ve düzenle başlar.'),
      findsOneWidget,
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey<String>('template-tile-bos')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey<String>('template-cover-choice')),
    );
    await tester.tap(find.text('Kiremit'));
    await pumpUi(tester);
    await tapVisible(tester, find.text('Yatay'));
    await tapVisible(tester, find.text('Kaydet'));
    await pumpUi(tester, frames: 6);

    final AppSettingsRow defaults = await SettingsRepository(db).get();
    expect(defaults.defaultTemplateId, 'bos');
    expect(defaults.defaultCoverKey, 'brick');
    expect(defaults.defaultOrientation, 'landscape');
    expect(defaults.displayName, 'Deniz');

    // Çekmeceyi kapat, yeni defter varsayılanlarla oluşur.
    await tester.tap(find.byTooltip('Kapat').last);
    await pumpUi(tester, frames: 10);
    // Kaydetme bildirimi kaybolsun (modal düğmelerinin üstünü kapatmasın).
    await tester.pump(const Duration(seconds: 5));
    await pumpUi(tester, frames: 4);
    await tester.tap(find.text('Yeni'));
    await pumpUi(tester);
    await tester.tap(find.text('Not Defteri'));
    await waitFor(tester, find.text('Yeni not defteri'));
    await tapVisible(tester, find.text('Oluştur'));
    await waitFor(tester, find.byKey(const ValueKey<String>('ink-canvas')));
    final DocumentRow created = (await db.select(db.documents).get()).single;
    expect(created.templateId, 'bos');
    expect(created.coverKey, 'brick');
    expect(created.orientation, 'landscape');
    expect(created.language, 'tr');
    expect(created.paperColor, 'yellow');
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });

  testWidgets(
    'S25 sayfa menüsü: yer imi, anahat, çoğalt, taşı, döndür, şablon, git, sil, temizle, geri al',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final int fixed = testNowMs;
      final DocumentRepository docs = DocumentRepository(
        db,
        clock: () => fixed,
      );
      final PageRepository pagesRepo = PageRepository(db, clock: () => fixed);
      final ObjectRepository objectsRepo = ObjectRepository(
        db,
        clock: () => fixed,
      );
      final OutlineRepository outlinesRepo = OutlineRepository(
        db,
        clock: () => fixed,
      );
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Sayfa İşleri'),
      );
      final DocumentRow target = await docs.createNotebook(
        const CreateNotebookInput(title: 'Hedef Defter'),
      );
      final PageRow first = (await pagesRepo.getPages(doc.id)).single;
      await objectsRepo.addStroke(
        first.id,
        Float32List.fromList(<double>[10, 10, 0.5, 0, 80, 60, 0.5, 20]),
        const StrokeStyle(tool: 'pen', color: 0xFF1B1B1B, width: 4),
      );

      await pumpLibraryApp(tester, db);
      await openEditorFromLibrary(tester, doc.id);

      // Yer imi ekle (menü açık kalır, etiket değişir).
      await openPageMenu(tester);
      expect(find.text('Sayfa 1'), findsOneWidget);
      for (final String label in <String>[
        'Sayfaya yer imi koy',
        'Sayfayı kopyala',
        'Sayfayı çoğalt',
        'Sayfayı döndür',
        'Sayfayı anahata ekle',
        'Şablonu değiştir',
        'Sayfaya git',
        'Belirli Öğeleri Sil',
        'Sayfayı temizle',
        'Çöpe taşı',
        'Nesneleri Hizala',
        'Kaydırma yönü',
        'Araç çubuğunu özelleştirme',
      ]) {
        expect(find.text(label), findsOneWidget, reason: '$label satırı yok');
      }
      expect(find.text('Çözülmüş yorumları göster'), findsNothing);
      await tester.tap(find.text('Sayfaya yer imi koy'));
      await pumpUntil(
        tester,
        () async => (await pagesRepo.getPage(first.id))!.isBookmarked == 1,
        reason: 'yer imi yazılmadı',
      );
      await pumpUi(tester);
      expect(find.text('Yer imini kaldır'), findsOneWidget);

      // Anahata ekle.
      await tester.tap(find.text('Sayfayı anahata ekle'));
      await pumpUntil(
        tester,
        () async => (await outlinesRepo.list(doc.id)).length == 1,
        reason: 'anahat eklenmedi',
      );
      await pumpUi(tester);
      expect(find.text('Anahattan çıkar'), findsOneWidget);
      expect(find.text('1 / 1'), findsOneWidget);

      // Menüyü Escape ile kapat; S12 panelini aç, sekmeleri doğrula.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);
      await tester.tap(find.byTooltip('Sayfa panelini aç'));
      await pumpUi(tester, frames: 10);
      expect(
        find.byKey(ValueKey<String>('page-thumb-${first.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('add-page-tile')),
        findsOneWidget,
      );
      expect(find.text('Sayfa ekle'), findsOneWidget);

      await tester.tap(find.byTooltip('Yer imleri'));
      await pumpUi(tester);
      expect(find.text('Yer imli sayfa'), findsOneWidget);
      expect(find.text('Sayfa 1'), findsOneWidget);

      await tester.tap(find.byTooltip('Anahatlar'));
      await pumpUi(tester);
      expect(find.text('Sayfa 1'), findsWidgets);

      await tester.tap(find.byTooltip('Kayıtlar'));
      await pumpUi(tester);
      expect(find.text('Kayıtlar'), findsOneWidget);
      expect(find.textContaining('ses kaydı yok'), findsOneWidget);

      // Panel seçenekleri → yerel yardım.
      await tester.tap(find.byTooltip('Sayfa paneli seçenekleri'));
      await pumpUi(tester);
      expect(find.text('Yardım ve geri bildirim'), findsOneWidget);
      await tester.tap(find.text('Yardım ve geri bildirim'));
      await waitFor(tester, find.text('Tamam'));
      expect(
        find.textContaining('Sayfa paneli küçük resimlerle'),
        findsOneWidget,
      );
      await tester.tap(find.text('Tamam'));
      await pumpUi(tester);

      await tester.tap(find.byTooltip('Küçük resimler'));
      await pumpUi(tester);
      await tester.tap(find.byTooltip('Sayfa panelini kapat'));
      await pumpUi(tester, frames: 8);

      // S23: Önce + mevcut şablon → yeni sayfa başa eklenir.
      await tester.tap(find.byTooltip('Sayfa ekle'));
      await pumpUi(tester);
      for (final String label in <String>[
        'Önce',
        'Sonra',
        'Son sayfa',
        'Son kullanılan şablonlar',
        'Mevcut şablon',
        'Daha Fazla Şablon...',
        'Resim',
        'Fotoğraf çek',
        'İçe aktar',
      ]) {
        expect(find.text(label), findsOneWidget, reason: 'S23 $label yok');
      }
      await tester.tap(find.text('Önce'));
      await pumpUi(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('add-page-current-template')),
      );
      await pumpUntil(
        tester,
        () async => (await pagesRepo.getPages(doc.id)).length == 2,
        reason: 'sayfa eklenmedi',
      );
      await pumpUi(tester, frames: 8);
      List<PageRow> pages = await pagesRepo.getPages(doc.id);
      expect(pages.map((PageRow p) => p.position), <int>[0, 1]);
      expect(pages[0].id, isNot(first.id));
      expect(pages[0].templateId, 'kareli');
      expect(pages[1].id, first.id);

      // S23: Daha Fazla Şablon → seçici modal → sona ekle.
      await tester.tap(find.byTooltip('Sayfa ekle'));
      await pumpUi(tester);
      await tester.tap(find.text('Son sayfa'));
      await pumpUi(tester);
      await tester.tap(find.text('Daha Fazla Şablon...'));
      await waitFor(tester, find.text('Sayfa şablonu seç'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey<String>('template-tile-legal')),
      );
      await tester.tap(find.text('Seç'));
      await pumpUntil(
        tester,
        () async => (await pagesRepo.getPages(doc.id)).length == 3,
        reason: 'şablonlu sayfa eklenmedi',
      );
      await pumpUi(tester, frames: 8);
      pages = await pagesRepo.getPages(doc.id);
      expect(pages[2].templateId, 'legal');

      // Etkin sayfa 3: S25 çoğalt.
      await openPageMenu(tester);
      expect(find.text('Sayfa 3'), findsOneWidget);
      await tester.tap(find.text('Sayfayı çoğalt'));
      await pumpUntil(
        tester,
        () async => (await pagesRepo.getPages(doc.id)).length == 4,
        reason: 'sayfa çoğaltılmadı',
      );
      await pumpUi(tester, frames: 10);
      pages = await pagesRepo.getPages(doc.id);
      expect(pages.map((PageRow p) => p.position), <int>[0, 1, 2, 3]);
      expect(find.text('Sayfa çoğaltıldı.'), findsOneWidget);

      // Döndür: etkin sayfa 4, 90°.
      final String activeId = pages[3].id;
      await openPageMenu(tester);
      await tester.tap(find.text('Sayfayı döndür'));
      await pumpUi(tester);
      expect(find.text('Saat yönünde 90°'), findsOneWidget);
      expect(find.text('Saat yönünün tersine 90°'), findsOneWidget);
      expect(find.text('180° döndür'), findsOneWidget);
      await tester.tap(find.text('Saat yönünde 90°'));
      await pumpUntil(
        tester,
        () async => (await pagesRepo.getPage(activeId))!.rotation == 90,
        reason: 'sayfa döndürülmedi',
      );
      await pumpUi(tester, frames: 6);

      // Şablon değiştir.
      await openPageMenu(tester);
      await tester.tap(find.text('Şablonu değiştir'));
      await waitFor(tester, find.text('Şablonu değiştir'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey<String>('template-tile-bos')),
      );
      await tester.tap(find.text('Seç'));
      await pumpUntil(
        tester,
        () async => (await pagesRepo.getPage(activeId))!.templateId == 'bos',
        reason: 'şablon değişmedi',
      );
      await pumpUi(tester, frames: 6);

      // Sayfaya git → 2. sayfa.
      await openPageMenu(tester);
      expect(find.text('4 / 4'), findsOneWidget);
      await tester.tap(find.text('Sayfaya git'));
      await waitFor(tester, find.text('Sayfaya git'));
      await tester.tap(find.byKey(const ValueKey<String>('goto-page-2')));
      await pumpUntil(
        tester,
        () async =>
            (await SettingsRepository(db).get()).lastOpenedPageId ==
            pages[1].id,
        reason: 'sayfaya gidilmedi',
      );
      await pumpUi(tester, frames: 8);

      // Sayfa 2'de nesne var: Belirli Öğeleri Sil.
      await openPageMenu(tester);
      expect(find.text('Sayfa 2'), findsOneWidget);
      await tester.tap(find.text('Belirli Öğeleri Sil'));
      await pumpUi(tester, frames: 20);
      await waitFor(tester, find.text('Belirli öğeleri sil'));
      expect(find.textContaining('Çizgi 1'), findsWidgets);
      await tester.tap(find.textContaining('Çizgi 1').first);
      await pumpUi(tester);
      await tester.tap(find.text('Seçilenleri sil'));
      await pumpUntil(
        tester,
        () async => (await objectsRepo.getPageObjects(first.id)).isEmpty,
        reason: 'nesne silinmedi',
      );
      await pumpUi(tester, frames: 6);

      // Sayfayı temizle onayı (boş sayfada da çalışır).
      await openPageMenu(tester);
      await tester.tap(find.text('Sayfayı temizle'));
      await waitFor(tester, find.text('Sayfayı temizle'));
      await tester.tap(find.text('Temizle'));
      await waitFor(tester, find.text('Sayfa temizlendi.'));

      // Kaydırma yönü → Yatay.
      await openPageMenu(tester);
      await tester.ensureVisible(find.text('Kaydırma yönü'));
      await pumpUi(tester);
      await tester.tap(find.text('Kaydırma yönü'));
      await pumpUi(tester);
      await tester.tap(find.text('Yatay'));
      await pumpUntil(
        tester,
        () async =>
            (await docs.getDocument(doc.id))!.scrollDirection == 'horizontal',
        reason: 'kaydırma yönü değişmedi',
      );
      await pumpUi(tester, frames: 8);
      expect(
        find.byKey(const ValueKey<String>('canvas-scroll-horizontal')),
        findsOneWidget,
      );

      // Nesneleri hizala toggle.
      await openPageMenu(tester);
      final Finder alignToggle = find.byKey(
        const ValueKey<String>('page-menu-align'),
      );
      await tester.ensureVisible(alignToggle);
      await pumpUi(tester);
      await tester.tap(alignToggle);
      await pumpUntil(
        tester,
        () async => (await SettingsRepository(db).get()).alignObjects == 0,
        reason: 'hizalama anahtarı değişmedi',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);

      // Sayfayı aşağı taşı (sayfa 2 → 3).
      await openPageMenu(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('page-menu-move-down')),
      );
      await pumpUi(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('page-menu-move-down')),
      );
      await pumpUntil(tester, () async {
        final List<PageRow> live = await pagesRepo.getPages(doc.id);
        return live.indexWhere((PageRow p) => p.id == pages[1].id) == 2;
      }, reason: 'sayfa taşınmadı');
      await pumpUi(tester, frames: 8);

      // Çöpe taşı → geri al.
      await openPageMenu(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('page-menu-trash')),
      );
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('page-menu-trash')));
      await waitFor(tester, find.text('Sayfayı çöpe taşı'));
      await tester.tap(find.text('Çöpe taşı'));
      await pumpUntil(
        tester,
        () async => (await pagesRepo.getPages(doc.id)).length == 3,
        reason: 'sayfa çöpe taşınmadı',
      );
      await pumpUi(tester, frames: 8);
      expect(find.text('Sayfa çöpe taşındı.'), findsOneWidget);
      await tester.tap(find.text('Geri al'));
      await pumpUntil(
        tester,
        () async => (await pagesRepo.getPages(doc.id)).length == 4,
        reason: 'sayfa geri alınmadı',
      );
      await pumpUi(tester, frames: 8);

      // Sayfayı kopyala → hedef belge.
      await openPageMenu(tester);
      await tester.ensureVisible(find.text('Sayfayı kopyala'));
      await pumpUi(tester);
      await tester.tap(find.text('Sayfayı kopyala'));
      await waitFor(tester, find.text('Sayfayı kopyala'));
      await tester.tap(
        find.byKey(ValueKey<String>('copy-target-${target.id}')),
      );
      await pumpUntil(
        tester,
        () async => (await pagesRepo.getPages(target.id)).length == 2,
        reason: 'hedef belgeye kopyalanmadı',
      );
      await pumpUi(tester, frames: 8);
      expect(find.textContaining('Hedef Defter'), findsWidgets);

      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'S26 belge ayarları çekmecesi, araç çubuğu özelleştirme ve open_as_tabs',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final DocumentRepository docs = DocumentRepository(
        db,
        clock: () => testNowMs,
      );
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Ayarlar Defteri'),
      );
      final DocumentRow other = await docs.createNotebook(
        const CreateNotebookInput(title: 'Diğer Defter'),
      );
      await pumpLibraryApp(tester, db);
      await openEditorFromLibrary(tester, doc.id);

      // Sekme çubuğu belge menüsü → Belge ayarları.
      await tester.tap(find.byTooltip('Belge menüsü'));
      await pumpUi(tester);
      expect(find.text('Belge ayarları'), findsOneWidget);
      await tester.tap(find.text('Belge ayarları'));
      await waitFor(tester, find.text('Belge ayarları'));
      // Çekmece başlığı + menü satırı aynı metni taşıyabilir.
      expect(find.text('Bıraktığın yerden devam et'), findsOneWidget);
      expect(find.text('Araç çubuğunu özelleştirme'), findsOneWidget);
      expect(find.text('Belgeleri sekme olarak aç'), findsOneWidget);

      // Hızlı sürdür kapat.
      await tester.tap(
        find.byKey(const ValueKey<String>('quick-resume-toggle')),
      );
      await pumpUntil(
        tester,
        () async => (await SettingsRepository(db).get()).quickResume == 0,
        reason: 'hızlı sürdür kapanmadı',
      );
      // Sekmeler açık.
      await tester.tap(
        find.byKey(const ValueKey<String>('open-as-tabs-toggle')),
      );
      await pumpUntil(
        tester,
        () async => (await SettingsRepository(db).get()).openAsTabs == 1,
        reason: 'sekme ayarı açılmadı',
      );
      await pumpUi(tester);

      // Araç çubuğunu özelleştir: 'Bant' aracını gizle, kalemi koru.
      await tester.tap(
        find.byKey(const ValueKey<String>('document-toolbar-customize-row')),
      );
      await waitFor(tester, find.text('Araç çubuğunu özelleştir'));
      final Finder tapeRow = find.byKey(
        const ValueKey<String>('toolbar-customize-row-tape'),
      );
      await tester.ensureVisible(tapeRow);
      await tester.tap(
        find.descendant(of: tapeRow, matching: find.byType(AppToggleRow)),
      );
      await pumpUi(tester);
      await tester.tap(find.text('Kaydet'));
      await pumpUntil(tester, () async {
        final AppSettingsRow s = await SettingsRepository(db).get();
        return !parseToolbarItems(s.toolbarItems).contains('tape');
      }, reason: 'araç çubuğu kaydedilmedi');
      await pumpUi(tester, frames: 8);
      // Çekmeceyi kapat.
      await tester.tap(find.byTooltip('Kapat').last);
      await pumpUi(tester, frames: 10);
      expect(find.byTooltip('Bant'), findsNothing);
      expect(find.byTooltip('Kalem'), findsOneWidget);
      expect(find.byTooltip('Silgi'), findsOneWidget);

      // Aynı belgeyi tekrar kapatıp kitaplığa dön; open_as_tabs=1 ile iki sekme.
      await tester.tap(find.byTooltip('Kitaplığa dön'));
      await pumpUi(tester, frames: 12);
      await tester.tap(find.byKey(ValueKey<String>('doc-card-${other.id}')));
      await waitFor(tester, find.byKey(const ValueKey<String>('ink-canvas')));
      await pumpUi(tester, frames: 8);
      expect(
        (await TabRepository(
          db,
        ).watchTabs().first).map((OpenTabView t) => t.documentId).toSet(),
        <String>{doc.id, other.id},
      );

      // open_as_tabs kapat → sonraki açılış diğer sekmeleri kapatır.
      await SettingsRepository(db)
          .update(const AppSettingsPatch(openAsTabs: false));
      await pumpUi(tester, frames: 8);
      await tester.tap(find.byTooltip('Kitaplığa dön'));
      await pumpUi(tester, frames: 12);
      await tester.tap(find.byKey(ValueKey<String>('doc-card-${doc.id}')));
      await waitFor(tester, find.byKey(const ValueKey<String>('ink-canvas')));
      await pumpUi(tester, frames: 8);
      final List<OpenTabView> tabs = await TabRepository(db).watchTabs().first;
      expect(tabs.map((OpenTabView t) => t.documentId), <String>[doc.id]);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'hızlı sürdür açılışta son belgeyi ve sayfayı açar; kapalıyken kitaplık açılır',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final DocumentRepository docs = DocumentRepository(
        db,
        clock: () => testNowMs,
      );
      final PageRepository pagesRepo = PageRepository(
        db,
        clock: () => testNowMs,
      );
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Sürdür Defteri'),
      );
      final PageRow second = await pagesRepo.insertPage(
        doc.id,
        templateId: 'bos',
      );
      await docs.touchOpened(doc.id, pageId: second.id);

      await pumpLibraryApp(tester, db, resumeOnLaunch: true);
      await waitFor(
        tester,
        find.byKey(const ValueKey<String>('ink-canvas')),
        reason: 'hızlı sürdür editörü açmadı',
      );
      await pumpUntil(
        tester,
        () async =>
            (await SettingsRepository(db).get()).lastOpenedPageId == second.id,
        reason: 'son sayfa korunmadı',
      );
      expect(find.text('Sürdür Defteri'), findsWidgets);
      expect(
        find.byKey(ValueKey<String>('page-canvas-${second.id}')),
        findsOneWidget,
      );
      await disposeLibraryApp(tester, db);

      // quick_resume kapalıyken kitaplık açık kalır.
      final AppDatabase db2 = newTestDatabase();
      final DocumentRepository docs2 = DocumentRepository(
        db2,
        clock: () => testNowMs,
      );
      await SettingsRepository(
        db2,
        clock: () => testNowMs,
      ).update(const AppSettingsPatch(quickResume: false));
      await docs2.createNotebook(
        const CreateNotebookInput(title: 'Kitaplıkta Kal'),
      );
      await pumpLibraryApp(tester, db2, resumeOnLaunch: true);
      await pumpUi(tester, frames: 20);
      expect(find.text('Belgeler'), findsWidgets);
      expect(find.byKey(const ValueKey<String>('ink-canvas')), findsNothing);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db2);
    },
  );

  testWidgets('390 px: S08, S19 modalı, editör paneli, S23, S25, S26 taşmaz', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final DocumentRepository docs = DocumentRepository(
      db,
      clock: () => testNowMs,
    );
    final DocumentRow doc = await docs.createNotebook(
      const CreateNotebookInput(title: 'Dar Düzen Defteri Uzun Başlık 12345'),
    );
    await pumpLibraryApp(tester, db, size: const Size(390, 844));

    // S08 yeni defter dar düzende.
    await tester.tap(find.text('Yeni'));
    await pumpUi(tester);
    await tester.tap(find.text('Not Defteri'));
    await waitFor(tester, find.text('Yeni not defteri'));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text('İptal'));
    await pumpUi(tester, frames: 10);

    // S19 + varsayılan modal dar düzende.
    await tester.tap(find.byTooltip('Ayarları aç'));
    await pumpUi(tester, frames: 14);
    final Finder defaultRow = find.text('Varsayılan defter şablonu');
    await tester.ensureVisible(defaultRow);
    await tester.tap(defaultRow);
    await waitFor(tester, find.text('Varsayılan defter şablonu'));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text('İptal'));
    await pumpUi(tester, frames: 8);
    await tester.tap(find.byTooltip('Kapat').last);
    await pumpUi(tester, frames: 10);

    // Editör dar düzen + sayfa paneli overlay + S23 + S25 + S26.
    await openEditorFromLibrary(tester, doc.id);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Sayfa panelini aç'));
    await pumpUi(tester, frames: 8);
    expect(find.byKey(const ValueKey<String>('add-page-tile')), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Dar düzende bir sayfaya dokununca panel kapanır.
    await tester.tap(find.byTooltip('Sayfa panelini kapat'));
    await pumpUi(tester, frames: 8);

    await tester.tap(find.byTooltip('Sayfa ekle'));
    await pumpUi(tester);
    expect(find.text('Son kullanılan şablonlar'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await pumpUi(tester);

    await tester.tap(find.byTooltip('Sayfa seçenekleri'));
    await pumpUi(tester);
    await waitFor(tester, find.byKey(const ValueKey<String>('page-menu-goto')));
    expect(tester.takeException(), isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await pumpUi(tester);

    await tester.tap(find.byTooltip('Belge menüsü'));
    await pumpUi(tester);
    await tester.tap(find.text('Belge ayarları'));
    await waitFor(tester, find.text('Bıraktığın yerden devam et'));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Kapat').last);
    await pumpUi(tester, frames: 8);
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });
}
