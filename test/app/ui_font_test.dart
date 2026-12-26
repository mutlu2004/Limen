import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/ui_font.dart';

import '../support/app_pump.dart';

void main() {
  test('Yazı tipi yeniden açılışta korunur', () async {
    final dir = await Directory.systemTemp.createTemp('kiyi-font-');
    addTearDown(() => dir.delete(recursive: true));
    final fonts = await UiFonts.open(dir);
    await fonts.select(UiFont.kiyi);
    final reopened = await UiFonts.open(dir);
    expect(reopened.state, UiFont.kiyi);
    await reopened.select(UiFont.inter);
    expect((await UiFonts.open(dir)).state, UiFont.inter);
  });

  testWidgets('Ayarlar yazı tipini anında değiştirir', (tester) async {
    final db = newTestDatabase();
    await pumpLibraryApp(tester, db);
    await tester.tap(find.byTooltip('Ayarları aç'));
    await pumpUi(tester, frames: 14);
    for (final font in [UiFont.kiyi, UiFont.inter]) {
      await tester.tap(find.text('Yazı tipi'));
      await pumpUi(tester, frames: 14);
      await tester.tap(find.widgetWithText(ListTile, font.label));
      await pumpUi(tester, frames: 20);
      final text = tester.widget<RichText>(
        find
            .descendant(
              of: find.text('Yazı tipi'),
              matching: find.byType(RichText),
            )
            .first,
      );
      expect(text.text.style?.fontFamily, font.family);
    }
    await disposeLibraryApp(tester, db);
  });
}
