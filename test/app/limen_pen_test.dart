import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/pen_engine.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/features/editor/ink_painter.dart';
import 'package:x_notebook/features/editor/editor_state.dart';

import '../support/app_pump.dart';
import '../support/editor_motion_helpers.dart';

void main() {
  setUpAll(configureMotionTestDatabase);
  Finder key(String k) => find.byKey(ValueKey(k));
  test(
    'Tahmin dönüşte durur, düz çizgide sınırlıdır ve eğim fırçayı etkiler',
    () {
      expect(
        predictInkTip([0, 0, 1, 0, 10, 0, 1, 5, 20, 0, 1, 10]),
        const Offset(24, 0),
      );
      expect(predictInkTip([0, 0, 1, 0, 10, 0, 1, 5, 10, 9, 1, 10]), isNull);
      expect(predictInkTip([0, 0, 1, 0, 10, 0, 1, 5, 20, 0, 1, 5]), isNull);
      expect(
        stylusPressure(
          pressure: 0.5,
          maxPressure: 1,
          tilt: 1,
          type: PenType.brush,
        ),
        greaterThan(0.5),
      );
      expect(
        stylusPressure(
          pressure: 0.5,
          maxPressure: 1,
          tilt: 1,
          type: PenType.ballpoint,
        ),
        0.5,
      );
    },
  );
  testWidgets(
    'Kalem tahmini geçici, düğme ile silme kalem seçimini değiştirmez',
    (tester) async {
      final db = newTestDatabase();
      final page = await seedTwoPageNotebook(db, 'Kalem');
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, page.documentId);
      final point = tester.getCenter(key('ink-canvas').first);
      final controller = controllerFor(tester, page.id);
      final pen = await tester.startGesture(
        point,
        kind: PointerDeviceKind.stylus,
      );
      // İlk temas sayfa seçimini günceller. Sadece hareket karelerini ölç.
      await tester.pump();
      final painter = tester
          .widget<CustomPaint>(key('committed-ink-layer').first)
          .painter;
      await pen.moveBy(
        const Offset(8, 0),
        timeStamp: const Duration(milliseconds: 6),
      );
      await pen.moveBy(
        const Offset(8, 0),
        timeStamp: const Duration(milliseconds: 12),
      );
      await tester.pump();
      DraftInkPainter draft() =>
          tester.widget<CustomPaint>(key('draft-ink-layer').first).painter!
              as DraftInkPainter;
      expect(draft().prediction, isNotNull);
      expect(
        tester.widget<CustomPaint>(key('committed-ink-layer').first).painter,
        same(painter),
      );
      await tester.pump(const Duration(milliseconds: 30));
      expect(draft().prediction, isNull);
      await pen.up();
      await pumpUi(tester);
      final stroke = (await db.select(db.pageObjects).get()).single;
      expect(decodeInkPoints(inkFromBytes(stroke.ink!)), hasLength(3));
      final erase = await tester.startGesture(
        point,
        kind: PointerDeviceKind.stylus,
        buttons: kPrimaryStylusButton,
      );
      await erase.moveBy(const Offset(16, 0));
      await tester.pump();
      expect(key('eraser-layer'), findsOneWidget);
      await erase.up();
      await pumpUi(tester);
      expect(await db.select(db.pageObjects).get(), isEmpty);
      expect(controller.state.tool, EditorTool.pen);
      await disposeLibraryApp(tester, db);
    },
  );
  testWidgets('Teker konumu ve düzenlenen favori kaydedilir', (tester) async {
    final db = newTestDatabase();
    final repo = SettingsRepository(db);
    final page = await seedTwoPageNotebook(db, 'Teker');
    await pumpLibraryApp(tester, db, size: const Size(1440, 900));
    await openEditorFromCard(tester, page.documentId);
    final button = key('quick-wheel-trigger');
    final start = tester.getCenter(button);
    await tester.drag(button, const Offset(-480, -270));
    await tester.pumpAndSettle();
    final end = tester.getCenter(button);
    expect(end.dx, lessThan(start.dx - 420));
    expect(end.dy, lessThan(start.dy - 220));
    expect(await repo.getToolStyle('wheelPosition'), isNotNull);
    Future<void> tap(String k) async {
      await tester.tap(key(k));
      await tester.pumpAndSettle();
    }

    await tap('quick-wheel-trigger');
    await tap('wheel-favorite-4');
    await tap('edit-pen-0');
    await tester.enterText(find.byType(TextFormField), 'Deneme');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Deneme'), findsOneWidget);
    expect(
      (await repo.getToolStyle('wheelPens')).toString(),
      contains('Deneme'),
    );
    await tap('quick-preset-save');
    await pumpUi(tester);
    expect(find.text('5 / 6'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sırala veya kaldır').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aşağı taşı'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('Deneme')).dy,
      greaterThan(tester.getCenter(find.text('Tükenmez').first).dy),
    );
    await tester.tap(find.byTooltip('Sırala veya kaldır').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorilerden kaldır'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaldır'));
    await tester.pumpAndSettle();
    expect(find.text('Deneme'), findsNothing);
    expect(find.text('4 / 6'), findsOneWidget);
    await tap('quick-wheel-presets');
    await tap('wheel-favorite-0');
    expect(controllerFor(tester, page.id).state.penType, PenType.ballpoint);
    expect(tester.getCenter(button), end);
    await disposeLibraryApp(tester, db);
  });
}
