import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/widgets/app_popover_arrow.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';
import 'package:x_notebook/features/editor/editor_state.dart';
import 'package:x_notebook/features/editor/ink_palette.dart';
import 'package:x_notebook/features/editor/rail_card_transition.dart';
import 'package:x_notebook/features/editor/sidebar_push_panel.dart';

import '../support/app_pump.dart';
import '../support/editor_motion_helpers.dart';

void main() {
  setUpAll(configureMotionTestDatabase);

  testWidgets(
    'Hareket azaltıldığında kart ve panel beklemeden açılıp kapanır',
    (tester) async {
      Future<void> show(bool open, {bool reduced = true}) => tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Row(
              children: [
                SidebarPushPanel(
                  open: open,
                  width: 200,
                  dividerColor: Colors.black,
                  builder: (_) => const Text('Panel'),
                ),
                RailCardTransition(
                  cardId: open ? 'pen' : null,
                  width: 220,
                  height: 260,
                  anchorOffset: 0,
                  child: open ? const Text('Kart') : null,
                ),
              ],
            ),
          ),
        ),
      );
      await show(false);
      await show(true);
      final panel = find.byType(SidebarPushPanel);
      expect(tester.getSize(panel).width, 201);
      final fade = find.byKey(const ValueKey<String>('rail-card-fade'));
      expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
      await show(false);
      expect(tester.getSize(panel).width, 0);
      expect(find.text('Kart'), findsNothing);
      await show(true, reduced: false);
      await tester.pumpAndSettle();
      await show(false, reduced: false);
      await tester.pump(const Duration(milliseconds: 60));
      await show(true, reduced: false);
      await tester.pumpAndSettle();
      expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    },
  );

  testWidgets(
    'S10/S11 sağ çubuk: AnimatedSize 200ms, hafif FadeTransition, kayan vurgu '
    've 150ms AnimatedSwitcher yuvaları her aracın değerini korur',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Hareket Çubuğu');
      final DocumentRow doc = (await db.select(db.documents).get()).single;
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, doc.id);

      final AnimatedSize sizeBox = tester.widget<AnimatedSize>(
        find.byKey(const ValueKey<String>('rail-capsule-animated-size')),
      );
      expect(sizeBox.duration, const Duration(milliseconds: 200));
      expect(sizeBox.curve, Curves.easeOutCubic);
      expect(
        find.byKey(const ValueKey<String>('rail-mode-fade')),
        findsOneWidget,
      );

      for (int i = 0; i < 3; i++) {
        final AnimatedSwitcher widthSwitch = tester.widget<AnimatedSwitcher>(
          find.byKey(ValueKey<String>('rail-width-switcher-$i')),
        );
        final AnimatedSwitcher colorSwitch = tester.widget<AnimatedSwitcher>(
          find.byKey(ValueKey<String>('rail-quick-color-switcher-$i')),
        );
        expect(widthSwitch.duration, const Duration(milliseconds: 150));
        expect(colorSwitch.duration, const Duration(milliseconds: 150));
      }

      // Vurgu kutusu Kalem -> Vurgulayıcı arasında kayar.
      final double startTop = tester
          .getTopLeft(find.byKey(const ValueKey<String>('rail-tool-highlight')))
          .dy;
      await tester.tap(
        find.byKey(const ValueKey<String>('rail-pen-tool-highlighter')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final double midTop = tester
          .getTopLeft(find.byKey(const ValueKey<String>('rail-tool-highlight')))
          .dy;
      expect(midTop, greaterThan(startTop));
      expect(midTop, lessThan(startTop + 80));
      await tester.pumpAndSettle();
      final double endTop = tester
          .getTopLeft(find.byKey(const ValueKey<String>('rail-tool-highlight')))
          .dy;
      expect(endTop, closeTo(startTop + 80, 0.5));

      final EditorController controller = controllerFor(tester, page.id);
      expect(controller.state.tool, EditorTool.highlighter);
      expect(find.byTooltip('Fosforlu rengi: Sarı'), findsOneWidget);
      expect(find.byTooltip('Fosforlu rengi: Yeşil'), findsOneWidget);
      expect(find.byTooltip('Fosforlu rengi: Turkuaz'), findsOneWidget);
      expect(find.byTooltip('Renk: Siyah'), findsNothing);

      // Kalemde kalın/kırmızı seç, vurgulayıcıda ince/yeşil seç, geri dön.
      await tester.tap(find.byKey(const ValueKey<String>('rail-pen-tool-pen')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kalınlık: Kalın'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Renk: Kırmızı'));
      await tester.pumpAndSettle();
      expect(controller.state.penWidth, 7.0);
      expect(controller.state.penColor, 0xFFB3261E);

      await tester.tap(
        find.byKey(const ValueKey<String>('rail-pen-tool-highlighter')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kalınlık: İnce'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Fosforlu rengi: Yeşil'));
      await tester.pumpAndSettle();
      expect(
        controller.state.highlighterWidth,
        InkPalette.highlighterWidths[0].width,
      );
      expect(controller.state.highlighterColor, 0xFFB9F18C);
      expect(controller.state.penWidth, 7.0);
      expect(controller.state.penColor, 0xFFB3261E);

      await tester.tap(find.byKey(const ValueKey<String>('rail-pen-tool-pen')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Renk: Kırmızı'), findsOneWidget);
      expect(find.byTooltip('Kalınlık: Kalın'), findsOneWidget);

      // Kalem -> Silgi: kapsül yüksekliği yumuşakça küçülür, içerik solarak gelir.
      final double penHeight = tester
          .getSize(find.byKey(const ValueKey<String>('editor-rail-capsule')))
          .height;
      await tester.tap(find.byTooltip('Silgi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      final double midHeight = tester
          .getSize(find.byKey(const ValueKey<String>('editor-rail-capsule')))
          .height;
      final FadeTransition fade = tester.widget<FadeTransition>(
        find.byKey(const ValueKey<String>('rail-mode-fade')),
      );
      expect(
        find.byKey(const ValueKey<String>('editor-eraser-rail')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('editor-pen-rail')),
        findsNothing,
      );
      expect(fade.opacity.value, lessThan(1.0));
      expect(midHeight, lessThan(penHeight));
      await tester.pumpAndSettle();
      final double eraserHeight = tester
          .getSize(find.byKey(const ValueKey<String>('editor-rail-capsule')))
          .height;
      expect(eraserHeight, lessThan(penHeight));
      expect(midHeight, greaterThan(eraserHeight));
      expect(
        tester
            .widget<FadeTransition>(
              find.byKey(const ValueKey<String>('rail-mode-fade')),
            )
            .opacity
            .value,
        1.0,
      );

      // Silgi -> Kalem geri döner.
      await tester.tap(find.byTooltip('Kalem'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('editor-pen-rail')),
        findsOneWidget,
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey<String>('editor-rail-capsule')))
            .height,
        closeTo(penHeight, 0.5),
      );
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'S10 popover: sağ çubuk kartı 0.90 -> 1.0 ölçek + solma ile 170ms açılıp '
    'kapanır; üst çubuk menüsü üst ortadan aynı animasyonla açılır',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      await seedTwoPageNotebook(db, 'Popover Hareketi');
      final DocumentRow doc = (await db.select(db.documents).get()).single;
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, doc.id);

      // Kalem seçenek kartı (sağ çubuk -> sola açılır).
      await tester.longPress(find.byTooltip('Kalem'));
      await tester.pump();
      ScaleTransition cardScale = tester.widget<ScaleTransition>(
        find.byKey(const ValueKey<String>('rail-card-scale')),
      );
      FadeTransition cardFade = tester.widget<FadeTransition>(
        find.byKey(const ValueKey<String>('rail-card-fade')),
      );
      expect(cardScale.alignment, Alignment.centerRight);
      expect(cardScale.scale.value, closeTo(0.90, 0.001));
      expect(cardFade.opacity.value, closeTo(0.0, 0.001));
      expect(
        tester
            .widget<RailCardTransition>(find.byType(RailCardTransition))
            .duration,
        const Duration(milliseconds: 170),
      );
      final AppPopoverArrow cardArrow = tester.widget<AppPopoverArrow>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('rail-card-scale')),
          matching: find.byType(AppPopoverArrow),
        ),
      );
      expect(cardArrow.direction, AppPopoverArrowDirection.right);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('pen-options-card')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ScaleTransition>(
              find.byKey(const ValueKey<String>('rail-card-scale')),
            )
            .scale
            .value,
        1.0,
      );

      await tester.tap(find.byTooltip('Kalem'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        find.byKey(const ValueKey<String>('pen-options-card')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ScaleTransition>(
              find.byKey(const ValueKey<String>('rail-card-scale')),
            )
            .scale
            .value,
        lessThan(1.0),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('pen-options-card')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('rail-card-scale')),
        findsNothing,
      );

      // Silgi kartı da aynı yönden ölçeklenir.
      await tester.longPress(find.byTooltip('Silgi'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('rail-card-scale')),
          matching: find.byKey(const ValueKey<String>('eraser-panel-card')),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ScaleTransition>(
              find.byKey(const ValueKey<String>('rail-card-scale')),
            )
            .alignment,
        Alignment.centerRight,
      );

      // Üst araç çubuğu: Sayfa ekle menüsü ikondan aşağı açılır.
      await tester.tap(find.byTooltip('Sayfa ekle'));
      await tester.pump();
      final ScaleTransition menuScale = tester.widget<ScaleTransition>(
        find.byKey(const ValueKey<String>('popover-scale')),
      );
      final FadeTransition menuFade = tester.widget<FadeTransition>(
        find.byKey(const ValueKey<String>('popover-fade')),
      );
      expect(menuScale.alignment, Alignment.topCenter);
      expect(menuScale.scale.value, lessThan(1.0));
      expect(menuScale.scale.value, greaterThanOrEqualTo(0.94));
      expect(menuFade.opacity.value, lessThan(1.0));
      final AppPopoverArrow menuArrow = tester.widget<AppPopoverArrow>(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is AppPopoverArrow &&
              widget.direction == AppPopoverArrowDirection.up,
        ),
      );
      expect(menuArrow.direction, AppPopoverArrowDirection.up);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ScaleTransition>(
              find.byKey(const ValueKey<String>('popover-scale')),
            )
            .scale
            .value,
        1.0,
      );
      expect(find.text('Daha Fazla Şablon...'), findsOneWidget);

      // Escape kapanış animasyonunu tersine oynatır.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        find.byKey(const ValueKey<String>('popover-scale')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ScaleTransition>(
              find.byKey(const ValueKey<String>('popover-scale')),
            )
            .scale
            .value,
        lessThan(1.0),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('popover-scale')), findsNothing);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );
}
