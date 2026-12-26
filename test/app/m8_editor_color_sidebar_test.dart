import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/widgets/app_popover_arrow.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';
import 'package:x_notebook/features/editor/page_sidebar.dart';

import '../support/app_pump.dart';
import '../support/editor_motion_helpers.dart';

void main() {
  setUpAll(configureMotionTestDatabase);

  for (final size in [const Size(1440, 900), const Size(900, 1440)]) {
    testWidgets('A4 ve alt kenar $size', (tester) async {
      final db = newTestDatabase();
      final page = await seedTwoPageNotebook(db, 'A4');
      final doc = (await db.select(db.documents).get()).single;
      await pumpLibraryApp(tester, db, size: size);
      await openEditorFromCard(tester, doc.id);
      final paper = find.byKey(ValueKey('page-canvas-${page.id}'));
      for (var j = 0; j < 4; j++) {
        await tester.tap(find.byTooltip('Uzaklaştır'));
        await tester.pumpAndSettle();
        if (j == 1 || j == 3) {
          expect(
            paper.hitTestable(at: const Alignment(0, 0.98)),
            findsOneWidget,
          );
        }
      }
      await tester.tap(find.byTooltip('Sayfaya sığdır'));
      await tester.pumpAndSettle();
      final rect = tester.getRect(paper);
      expect(rect.width / rect.height, closeTo(210 / 297, 0.003));
      expect(rect.bottom, lessThan(size.height));
      expect(paper.hitTestable(at: const Alignment(0, 0.98)), findsOneWidget);
      final pen = await tester.startGesture(
        rect.bottomCenter - const Offset(40, 12),
        kind: PointerDeviceKind.stylus,
      );
      await pen.moveBy(const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await pen.moveBy(const Offset(40, 0));
      await pen.up();
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).isNotEmpty,
        reason: 'Alt kenara çizilen çizgi kaydedilmedi',
      );
      final ink = (await db.select(db.pageObjects).get()).single;
      expect(ink.pageId, page.id);
      expect(ink.y, greaterThan(page.height * 0.9));
      await tester.tap(find.byTooltip('Zoomu sıfırla'));
      await tester.pumpAndSettle();
      expect(find.text('%100'), findsOneWidget);
      await disposeLibraryApp(tester, db);
    });
  }

  testWidgets(
    'S11 renk seçici: 2 satır hazır renk + gökkuşağı düğmesi; aynı kart içinde '
    '220ms yatay kayma ile HSV/#HEX, geri ve onay',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Renk Seçici');
      final DocumentRow doc = (await db.select(db.documents).get()).single;
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, doc.id);
      final EditorController controller = controllerFor(tester, page.id);

      await tester.tap(find.byKey(const ValueKey<String>('rail-custom-color')));
      await tester.pump();
      final ScaleTransition popoverScale = tester.widget<ScaleTransition>(
        find.byKey(const ValueKey<String>('popover-scale')),
      );
      expect(popoverScale.alignment, Alignment.centerRight);
      expect(popoverScale.scale.value, lessThan(1.0));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('custom-color-dialog')),
        findsOneWidget,
      );
      final AppPopoverArrow arrow = tester.widget<AppPopoverArrow>(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is AppPopoverArrow &&
              widget.direction == AppPopoverArrowDirection.right,
        ),
      );
      expect(arrow.direction, AppPopoverArrowDirection.right);

      // 1. görünüm: iki satır × 8 hazır renk + sağ altta gökkuşağı düğmesi.
      for (int i = 0; i < 16; i++) {
        expect(
          find.byKey(ValueKey<String>('custom-color-preset-$i')),
          findsOneWidget,
        );
      }
      final double row1Top = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('custom-color-preset-0')),
          )
          .dy;
      for (int i = 1; i < 8; i++) {
        expect(
          tester
              .getTopLeft(
                find.byKey(ValueKey<String>('custom-color-preset-$i')),
              )
              .dy,
          closeTo(row1Top, 0.5),
        );
      }
      final double row2Top = tester
          .getTopLeft(
            find.byKey(const ValueKey<String>('custom-color-preset-8')),
          )
          .dy;
      expect(row2Top, greaterThan(row1Top));
      for (int i = 9; i < 16; i++) {
        expect(
          tester
              .getTopLeft(
                find.byKey(ValueKey<String>('custom-color-preset-$i')),
              )
              .dy,
          closeTo(row2Top, 0.5),
        );
      }
      final Rect rainbowRect = tester.getRect(
        find.byKey(const ValueKey<String>('color-picker-custom-button')),
      );
      final Rect applyRect = tester.getRect(
        find.byKey(const ValueKey<String>('custom-color-apply')),
      );
      final Rect dialogRect = tester.getRect(
        find.byKey(const ValueKey<String>('custom-color-dialog')),
      );
      expect(rainbowRect.right, greaterThan(applyRect.right));
      expect(rainbowRect.bottom, greaterThan(row2Top));
      expect(dialogRect.right - rainbowRect.right, lessThan(16));

      final String initialHex = tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('color-picker-selected-hex')),
          )
          .data!;

      // Gökkuşağı düğmesi popover'ı kapatmaz; kart yatay kayarak 2. sayfaya geçer.
      await tester.tap(
        find.byKey(const ValueKey<String>('color-picker-custom-button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(
        find.byKey(const ValueKey<String>('custom-color-dialog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('popover-scale')),
        findsOneWidget,
      );
      final PageController pager = tester
          .widget<PageView>(
            find.byKey(const ValueKey<String>('color-picker-pages')),
          )
          .controller!;
      expect(pager.page, greaterThan(0.0));
      expect(pager.page, lessThan(1.0));
      await tester.pumpAndSettle();
      expect(pager.page, closeTo(1.0, 0.001));

      expect(
        find.byKey(const ValueKey<String>('color-hsv-area')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('color-hue-slider')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('color-picker-hex')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('color-picker-back')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('color-picker-confirm')),
        findsOneWidget,
      );
      String hex = tester
          .widget<Text>(find.byKey(const ValueKey<String>('color-picker-hex')))
          .data!;
      expect(hex, matches(RegExp(r'^#[0-9A-F]{6}$')));
      expect(hex, initialHex);

      // HSV alanı ve ton kaydırıcısı rengi değiştirir.
      final Rect areaRect = tester.getRect(
        find.byKey(const ValueKey<String>('color-hsv-area')),
      );
      await tester.tapAt(
        Offset(
          areaRect.left + areaRect.width * 0.7,
          areaRect.top + areaRect.height * 0.25,
        ),
      );
      await tester.pump();
      final Rect hueRect = tester.getRect(
        find.byKey(const ValueKey<String>('color-hue-slider')),
      );
      await tester.tapAt(
        Offset(hueRect.left + hueRect.width * 0.15, hueRect.center.dy),
      );
      await tester.pumpAndSettle();
      hex = tester
          .widget<Text>(find.byKey(const ValueKey<String>('color-picker-hex')))
          .data!;
      expect(hex, isNot(initialHex));
      expect(
        find.byKey(const ValueKey<String>('custom-color-dialog')),
        findsOneWidget,
      );

      // Geri: ters yönde kayarak 1. sayfaya döner; seçili renk korunur.
      await tester.tap(find.byKey(const ValueKey<String>('color-picker-back')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(
        find.byKey(const ValueKey<String>('custom-color-dialog')),
        findsOneWidget,
      );
      expect(pager.page, greaterThan(0.0));
      expect(pager.page, lessThan(1.0));
      await tester.pumpAndSettle();
      expect(pager.page, closeTo(0.0, 0.001));
      expect(
        find.byKey(const ValueKey<String>('custom-color-preset-0')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('color-picker-selected-hex')),
            )
            .data,
        hex,
      );

      // Yeniden 2. sayfaya geç, rengi değiştir ve onayla.
      await tester.tap(
        find.byKey(const ValueKey<String>('color-picker-custom-button')),
      );
      await tester.pumpAndSettle();
      await tester.tapAt(
        Offset(
          areaRect.left + areaRect.width * 0.35,
          areaRect.top + areaRect.height * 0.4,
        ),
      );
      await tester.pump();
      await tester.tapAt(
        Offset(hueRect.left + hueRect.width * 0.62, hueRect.center.dy),
      );
      await tester.pumpAndSettle();
      final String confirmedHex = tester
          .widget<Text>(find.byKey(const ValueKey<String>('color-picker-hex')))
          .data!;
      expect(confirmedHex, isNot(initialHex));

      await tester.tap(
        find.byKey(const ValueKey<String>('color-picker-confirm')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        find.byKey(const ValueKey<String>('custom-color-dialog')),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('custom-color-dialog')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey<String>('popover-scale')), findsNothing);
      expect(
        controller.state.penColor,
        0xFF000000 | int.parse(confirmedHex.substring(1), radix: 16),
      );
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'S12 sayfa gezgini: geniş ekranda 240ms ile soldan açılıp tuvali, geri al '
    'hapını ve 1 / 2 göstergesini iter; dar ekranda overlay kalır',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      await seedTwoPageNotebook(db, 'Gezgin İtme');
      final DocumentRow doc = (await db.select(db.documents).get()).single;
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, doc.id);

      final Finder indicator = find.byKey(
        const ValueKey<String>('page-indicator'),
      );
      final Finder undo = find.byTooltip('Geri al');
      final Finder panel = find.byKey(
        const ValueKey<String>('sidebar-push-panel'),
      );
      final Finder firstCanvas = find
          .byKey(const ValueKey<String>('ink-canvas'))
          .first;
      final double initialIndicatorX = tester.getTopLeft(indicator).dx;
      final double initialUndoX = tester.getTopLeft(undo).dx;
      final double initialCanvasX = tester.getTopLeft(firstCanvas).dx;
      expect(tester.getSize(panel).width, 0);
      expect(find.byType(PageSidebar), findsNothing);

      await tester.tap(find.byTooltip('Sayfa panelini aç'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final double midOpenWidth = tester.getSize(panel).width;
      expect(midOpenWidth, greaterThan(0));
      expect(tester.getTopLeft(indicator).dx, greaterThan(initialIndicatorX));
      await tester.pumpAndSettle();

      final double finalWidth = tester.getSize(panel).width;
      expect(midOpenWidth, lessThan(finalWidth));
      expect(finalWidth, greaterThan(220));
      expect(find.byType(PageSidebar), findsOneWidget);
      final Rect panelRect = tester.getRect(panel);
      final Rect indicatorRect = tester.getRect(indicator);
      final Rect undoRect = tester.getRect(undo);
      expect(panelRect.right, lessThanOrEqualTo(indicatorRect.left));
      expect(panelRect.right, lessThanOrEqualTo(undoRect.left));
      expect(
        tester.getTopLeft(indicator).dx,
        closeTo(initialIndicatorX + finalWidth, 1.0),
      );
      expect(
        tester.getTopLeft(undo).dx,
        closeTo(initialUndoX + finalWidth, 1.0),
      );
      expect(
        tester.getTopLeft(firstCanvas).dx,
        greaterThan(initialCanvasX + finalWidth / 2 - 1),
      );

      // Kapanırken yumuşakça geri döner ve içerik animasyon bitince kaldırılır.
      await tester.tap(find.byTooltip('Sayfa panelini kapat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final double midCloseWidth = tester.getSize(panel).width;
      expect(midCloseWidth, greaterThan(0));
      expect(midCloseWidth, lessThan(finalWidth));
      expect(find.byType(PageSidebar), findsOneWidget);
      expect(tester.getTopLeft(indicator).dx, greaterThan(initialIndicatorX));
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).width, 0);
      expect(find.byType(PageSidebar), findsNothing);
      expect(tester.getTopLeft(indicator).dx, closeTo(initialIndicatorX, 1.0));
      expect(tester.getTopLeft(undo).dx, closeTo(initialUndoX, 1.0));
      expect(tester.getTopLeft(firstCanvas).dx, closeTo(initialCanvasX, 1.0));
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets('S12 dar ekran: sayfa gezgini overlay davranışını korur', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    await seedTwoPageNotebook(db, 'Dar Gezgin');
    final DocumentRow doc = (await db.select(db.documents).get()).single;
    await pumpLibraryApp(tester, db, size: const Size(390, 844));
    await openEditorFromCard(tester, doc.id);

    final Finder a4 = find.byKey(
      const ValueKey<String>('a4-actual-size-button'),
    );
    final Finder zoom = find.byKey(const ValueKey<String>('zoom-controls'));
    expect(tester.getRect(a4).overlaps(tester.getRect(zoom)), isFalse);
    await tester.tap(find.byTooltip('Yakınlaştır'));
    await tester.pumpAndSettle();
    expect(find.text('%125'), findsOneWidget);
    await tester.tap(find.byTooltip('Zoomu sıfırla'));
    await tester.pumpAndSettle();
    expect(find.text('%100'), findsOneWidget);
    final Finder indicator = find.byKey(
      const ValueKey<String>('page-indicator'),
    );
    final double initialIndicatorX = tester.getTopLeft(indicator).dx;

    await tester.tap(find.byTooltip('Sayfa panelini aç'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(PageSidebar), findsOneWidget);
    expect(tester.getTopLeft(indicator).dx, closeTo(initialIndicatorX, 0.5));
    await tester.pumpAndSettle();
    expect(find.byType(PageSidebar), findsOneWidget);
    expect(tester.getTopLeft(indicator).dx, closeTo(initialIndicatorX, 0.5));

    await tester.tap(find.byTooltip('Sayfa panelini kapat'));
    await tester.pumpAndSettle();
    expect(find.byType(PageSidebar), findsNothing);
    expect(tester.getTopLeft(indicator).dx, closeTo(initialIndicatorX, 0.5));
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });
}
