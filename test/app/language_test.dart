import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/features/templates/template_options.dart';
import 'package:x_notebook/core/ui_text.dart';
import 'package:x_notebook/core/time/turkish_date_format.dart';

import '../support/app_pump.dart';
import '../support/test_database.dart';

void main() {
  test('English first launch keeps the template language separate', () async {
    final db = AppDatabase(
      AppDatabase.memoryExecutor(),
      schemaSql: loadSchemaSql(),
      initialLocale: 'en',
    );
    addTearDown(db.close);
    final settings = await SettingsRepository(db).get();
    expect(settings.locale, 'en');
    expect(settings.defaultLanguage, 'tr');
  });

  testWidgets('Create a notebook in English without translating its title', (
    tester,
  ) async {
    final db = AppDatabase(
      AppDatabase.memoryExecutor(),
      schemaSql: loadSchemaSql(),
      initialLocale: 'en',
    );
    await pumpLibraryApp(tester, db);
    await tester.tap(find.text('New'));
    await pumpUi(tester);
    await tester.tap(find.text('Notebook'));
    await pumpUi(tester, frames: 24);
    expect(find.text('New notebook'), findsOneWidget);
    expect(find.text('Graph paper'), findsWidgets);
    final field = find.descendant(
      of: find.byKey(const ValueKey('notebook-title-field')),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'Belgeler');
    await pumpUi(tester);
    await tester.tap(find.text('Create'));
    await pumpUi(tester, frames: 36);
    expect(find.byKey(const ValueKey('ink-canvas')), findsOneWidget);
    expect((await db.select(db.documents).get()).single.title, 'Belgeler');
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });

  testWidgets('Switch languages, restart and restore Turkish', (tester) async {
    final db = createMemoryDatabase();
    final repo = SettingsRepository(db);
    await tester.runAsync(
      () => repo.update(const AppSettingsPatch(displayName: 'Kitaplık')),
    );
    await pumpLibraryApp(tester, db);
    Future<void> choose(String tooltip, String label, String option) async {
      await tester.tap(find.byTooltip(tooltip));
      await pumpUi(tester, frames: 20);
      await tester.ensureVisible(find.text(label));
      await pumpUi(tester);
      await tester.tap(find.text(label));
      await pumpUi(tester, frames: 20);
      await tester.tap(find.widgetWithText(ListTile, option));
      await pumpUi(tester, frames: 35);
    }

    await choose('Ayarları aç', 'Uygulama dili', 'English');
    expect(find.text('Documents'), findsWidgets);
    expect(find.byTooltip('Open settings'), findsOneWidget);
    expect(templateDisplayName('Kareli kağıt'), 'Graph paper');
    expect(formatTurkishTimestamp(testNowMs), 'Dec 23, 2026 / 10:41 PM');
    expect((await tester.runAsync(repo.get))!.locale, 'en');
    await tester.pumpWidget(const SizedBox());
    await pumpUi(tester);
    isEnglish = false;
    await pumpLibraryApp(tester, db);
    expect(find.byTooltip('Open settings'), findsOneWidget);
    expect((await tester.runAsync(repo.get))!.displayName, 'Kitaplık');
    await choose('Open settings', 'App language', 'Türkçe');
    expect(find.byTooltip('Ayarları aç'), findsOneWidget);
    expect((await tester.runAsync(repo.get))!.locale, 'tr');
    await disposeLibraryApp(tester, db);
  });
}
