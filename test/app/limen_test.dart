import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/limen_theme.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/design_system/app_tokens.dart';
import 'package:x_notebook/features/editor/editor_toolbar_items.dart';

import '../support/app_pump.dart';

void main() {
  test(
    'Palette selection survives restart without changing the classic mode',
    () async {
      final tmp = await Directory.systemTemp.createTemp('limen_test_');
      addTearDown(() => tmp.delete(recursive: true));
      final theme = await LimenThemes.open(tmp);
      expect(theme.state, LimenTheme.classic);
      for (final style in [...LimenTheme.values.skip(1), LimenTheme.classic]) {
        await theme.select(style);
        final restored = await LimenThemes.open(tmp);
        expect(restored.state, style);
        restored.dispose();
      }
      theme.dispose();
    },
  );
  test('Old default toolbar receives pencil and custom order survives', () {
    expect(parseToolbarItems('["pen","laser"]'), ['pen', 'laser']);
    expect(
      parseToolbarItems(
        jsonEncode(defaultToolbarItemKeys.where((k) => k != 'pencil').toList()),
      ),
      defaultToolbarItemKeys,
    );
  });
  testWidgets('Renkler ayarlar panelinden değişir ve klasik tema geri gelir', (
    tester,
  ) async {
    final db = newTestDatabase();
    await pumpLibraryApp(tester, db);
    await tester.tap(find.byTooltip('Ayarları aç'));
    await pumpUi(tester, frames: 24);
    for (final style in [...LimenTheme.values.skip(1), LimenTheme.classic]) {
      final label = find.text(style.label);
      await tester.ensureVisible(label);
      await tester.tap(label);
      await pumpUi(tester, frames: 22);
      expect(
        tester.element(label).palette.bg,
        (style.palette ?? AppPalette.light).bg,
      );
    }
    expect(find.text('Sistem'), findsOneWidget);
    await disposeLibraryApp(tester, db);
  });
  testWidgets('Bahar toolbar selects on tap and opens settings only on hold', (
    tester,
  ) async {
    final db = newTestDatabase();
    final doc = await DocumentRepository(
      db,
      clock: () => testNowMs,
    ).createNotebook(CreateNotebookInput(title: 'Limen'));
    await pumpLibraryApp(tester, db);
    Finder key(String name) => find.byKey(ValueKey<String>(name));
    await pumpUntil(
      tester,
      () async => key('doc-card-${doc.id}').evaluate().isNotEmpty,
      reason: 'document',
    );
    await tester.tap(key('doc-card-${doc.id}'));
    await pumpUntil(
      tester,
      () async => key('toolbar-item-pen').evaluate().isNotEmpty,
      reason: 'toolbar',
    );
    await pumpUi(tester);
    expect(key('editor-rail'), findsNothing);
    for (final name in [
      'pen',
      'pencil',
      'highlighter',
      'tape',
      'eraser',
      'shapes',
    ]) {
      final tool = key('toolbar-item-$name');
      await tester.tap(tool);
      await pumpUi(tester);
      expect(key('toolbar-options-panel'), findsNothing);
      await tester.longPress(tool);
      await pumpUi(tester);
      expect(key('toolbar-options-panel'), findsOneWidget, reason: name);
      expect(
        key(name == 'eraser' ? 'rail-eraser-size-1' : 'rail-quick-color-1'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Ayarları kapat'));
      await pumpUi(tester);
      expect(key('toolbar-options-panel'), findsNothing);
    }
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });
  testWidgets('Limen palettes apply to MaterialApp', (tester) async {
    for (final style in LimenTheme.values) {
      final theme = buildAppTheme(
        style.mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
        colors: style.palette,
      );
      expect(
        theme.scaffoldBackgroundColor,
        (style.palette ?? AppPalette.light).bg,
      );
    }
  });
}
