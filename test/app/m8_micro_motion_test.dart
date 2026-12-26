import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';

import '../support/app_pump.dart';
import '../support/editor_motion_helpers.dart';

Float32List _horizontalInk(double y) {
  final List<InkPoint> points = <InkPoint>[
    for (int i = 0; i <= 8; i++)
      InkPoint(x: 20.0 + i * 20, y: y, pressure: 0.8, tMs: i * 16.0),
  ];
  return encodeInkPoints(points);
}

Future<void> _openSeededEditor(
  WidgetTester tester,
  AppDatabase db,
  String title,
) async {
  await seedTwoPageNotebook(db, title);
  final DocumentRow doc = (await db.select(db.documents).get()).single;
  await pumpLibraryApp(tester, db, size: const Size(1440, 900));
  await openEditorFromCard(tester, doc.id);
}

void main() {
  setUpAll(configureMotionTestDatabase);

  testWidgets(
    'üst çubuk ve dikey çubukta seçili vurgu 180ms easeOutCubic ile kayar; '
    'araç ikonları basınca 0.92 içeri göçer',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      await _openSeededEditor(tester, db, 'Mikro Vurgu');

      final Finder topHighlight = find.byKey(
        const ValueKey<String>('toolbar-tool-highlight'),
      );
      final AnimatedPositioned topWidget = tester.widget<AnimatedPositioned>(
        topHighlight,
      );
      expect(topWidget.duration, const Duration(milliseconds: 180));
      expect(topWidget.curve, Curves.easeOutCubic);

      // Basma tepkisi: dokunulan araç ikonu ~90ms'de 0.92'ye iner.
      final Finder eraserButton = find.byKey(
        const ValueKey<String>('toolbar-item-eraser'),
      );
      final Finder pressScale = find.descendant(
        of: eraserButton,
        matching: find.byType(ScaleTransition),
      );
      ScaleTransition press() => tester.widget<ScaleTransition>(pressScale);
      expect(press().scale.value, 1.0);
      final TestGesture hold = await tester.startGesture(
        tester.getCenter(eraserButton),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(press().scale.value, closeTo(0.92, 0.002));
      await hold.cancel();
      await tester.pumpAndSettle();
      expect(press().scale.value, 1.0);

      // Üst çubukta Kalem → Silgi: vurgu kapsülü ışınlanmadan kayar.
      final double topStartX = tester.getCenter(topHighlight).dx;
      await tester.tap(eraserButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final double topMidX = tester.getCenter(topHighlight).dx;
      expect(topMidX, greaterThan(topStartX));
      expect(topMidX, lessThan(tester.getCenter(eraserButton).dx));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(topHighlight).dx,
        closeTo(tester.getCenter(eraserButton).dx, 0.6),
      );

      // Sağ dikey çubuk (silgi modu): Mod → Gelişmiş Ayarlar vurgusu kayar.
      final Finder railHighlight = find.byKey(
        const ValueKey<String>('rail-tool-highlight'),
      );
      final AnimatedPositioned railWidget = tester.widget<AnimatedPositioned>(
        railHighlight,
      );
      expect(railWidget.duration, const Duration(milliseconds: 180));
      expect(railWidget.curve, Curves.easeOutCubic);
      expect(
        find.byKey(const ValueKey<String>('editor-eraser-rail')),
        findsOneWidget,
      );
      final double railStartY = tester.getTopLeft(railHighlight).dy;
      await tester.tap(
        find.byKey(const ValueKey<String>('rail-eraser-advanced')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final double railMidY = tester.getTopLeft(railHighlight).dy;
      expect(railMidY, greaterThan(railStartY));
      expect(railMidY, lessThan(railStartY + 44));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(railHighlight).dy,
        closeTo(railStartY + 44, 0.6),
      );

      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'hızlı araç tekeri 200ms easeOutBack ile merkezden yaylanarak açılır ve '
    'arka plana dokununca animasyonla kapanır',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      await _openSeededEditor(tester, db, 'Teker Yayı');

      final Finder trigger = find.byKey(
        const ValueKey<String>('quick-wheel-trigger'),
      );
      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final Finder springFinder = find.byKey(
        const ValueKey<String>('quick-wheel-spring'),
      );
      expect(springFinder, findsOneWidget);
      double springScale() =>
          tester.widget<Transform>(springFinder).transform.entry(0, 0);
      // İlk karede merkezden küçük başlar (0.86'ya yakın).
      expect(springScale(), lessThan(0.95));
      await tester.pump(const Duration(milliseconds: 84));
      expect(springScale(), greaterThan(1.0));
      await tester.pump(const Duration(milliseconds: 100));
      expect(springScale(), closeTo(1.0, 0.002));

      // Arka plana dokunuş anında kesmez; kapanış da yaylanarak söner.
      final Rect barrier = tester.getRect(
        find.byKey(const ValueKey<String>('quick-wheel-barrier')),
      );
      await tester.tapAt(barrier.topLeft + const Offset(16, 16));
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('quick-wheel-barrier')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('quick-wheel-hub')),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 160));
      expect(
        find.byKey(const ValueKey<String>('quick-wheel-hub')),
        findsOneWidget,
      );
      expect(springScale(), lessThan(1.0));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('quick-wheel-hub')),
        findsNothing,
      );
      expect(springFinder, findsNothing);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'Kağıt/Zoom Modu açılınca kağıt 0.985 küçülüp yumuşak gölge alır, '
    'Yazım Modu\'na dönünce yerine oturur; çimdikle Geri Al ikonu nabız yapar',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Kağıt Nabız');
      final DocumentRow doc = (await db.select(db.documents).get()).single;
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, doc.id);
      final EditorController controller = controllerFor(tester, page.id);

      await controller.commitStroke(_horizontalInk(80));
      await pumpUntil(
        tester,
        () async => controller.state.objects.length == 1,
        reason: 'çizgi eklenmedi',
      );
      await pumpUi(tester);

      final Finder paperScale = find.byKey(
        ValueKey<String>('page-paper-scale-${page.id}'),
      );
      final Finder pageCanvas = find.byKey(
        ValueKey<String>('page-canvas-${page.id}'),
      );
      AnimatedScale scaleWidget() => tester.widget<AnimatedScale>(paperScale);
      BoxDecoration paperDecoration() =>
          tester.widget<AnimatedContainer>(pageCanvas).decoration!
              as BoxDecoration;

      expect(scaleWidget().scale, 1.0);
      expect(scaleWidget().duration, const Duration(milliseconds: 180));
      expect(scaleWidget().curve, Curves.easeOutCubic);
      final Rect normalRect = tester.getRect(pageCanvas);
      final double normalBlur = paperDecoration().boxShadow!.first.blurRadius;

      final Offset canvasCenter = tester.getCenter(
        find.byKey(const ValueKey<String>('ink-canvas')).first,
      );
      Future<void> holdTouch() async {
        final TestGesture gesture = await tester.startGesture(
          canvasCenter,
          kind: PointerDeviceKind.touch,
        );
        await tester.pump(const Duration(milliseconds: 460));
        await gesture.up();
        await tester.pump();
      }

      await holdTouch();
      expect(
        find.byKey(const ValueKey<String>('canvas-mode-badge')),
        findsOneWidget,
      );
      expect(scaleWidget().scale, 0.985);
      expect(
        paperDecoration().boxShadow!.first.blurRadius,
        greaterThan(normalBlur),
      );
      await tester.pumpAndSettle();
      final Rect shrunkRect = tester.getRect(pageCanvas);
      expect(shrunkRect.width, closeTo(normalRect.width * 0.985, 0.6));
      expect(shrunkRect.height, closeTo(normalRect.height * 0.985, 0.6));

      await holdTouch();
      expect(find.textContaining('Yazım Modu'), findsOneWidget);
      expect(scaleWidget().scale, 1.0);
      await tester.pumpAndSettle();
      expect(tester.getRect(pageCanvas).width, closeTo(normalRect.width, 0.6));
      expect(paperDecoration().boxShadow!.first.blurRadius, normalBlur);

      // İkinci çizgiyi ekle ve iki parmakla içe çimdikleyerek Geri Al'ı tetikle.
      await controller.commitStroke(_horizontalInk(160));
      await pumpUntil(
        tester,
        () async => controller.state.objects.length == 2,
        reason: 'ikinci çizgi eklenmedi',
      );
      await pumpUi(tester);

      final Finder undoScale = find.descendant(
        of: find.byTooltip('Geri al'),
        matching: find.byType(ScaleTransition),
      );
      expect(undoScale, findsOneWidget);
      double undoScaleValue() =>
          tester.widget<ScaleTransition>(undoScale).scale.value;
      expect(undoScaleValue(), 1.0);

      final Offset center = tester.getCenter(
        find.byKey(const ValueKey<String>('ink-canvas')).first,
      );
      final TestGesture finger1 = await tester.startGesture(
        center + const Offset(-120, 0),
        kind: PointerDeviceKind.touch,
        pointer: 501,
      );
      final TestGesture finger2 = await tester.startGesture(
        center + const Offset(120, 0),
        kind: PointerDeviceKind.touch,
        pointer: 502,
      );
      await tester.pump();
      await finger1.moveTo(center + const Offset(-45, 0));
      await finger2.moveTo(center + const Offset(45, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 92));
      expect(undoScaleValue(), greaterThan(1.10));
      await finger1.up();
      await finger2.up();
      await pumpUntil(
        tester,
        () async => controller.state.objects.length == 1,
        reason: 'çimdikleme geri almadı',
      );
      await tester.pumpAndSettle();
      expect(undoScaleValue(), 1.0);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'anasayfadaki defter kartından editöre geçiş 220ms yumuşak ölçek + solma '
    'ile yapılır',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      await seedTwoPageNotebook(db, 'Rota Geçişi');
      final DocumentRow doc = (await db.select(db.documents).get()).single;
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));

      await tester.tap(find.byKey(ValueKey<String>('doc-card-${doc.id}')));
      final Finder fadeFinder = find.byKey(
        const ValueKey<String>('editor-route-fade'),
      );
      final Finder scaleFinder = find.byKey(
        const ValueKey<String>('editor-route-scale'),
      );
      // Sekme açma + rota itme birkaç mikro görev sürer; rota ilk kurulduğu
      // karede (geçişin 0. anı) yakala.
      for (int i = 0; i < 20 && fadeFinder.evaluate().isEmpty; i++) {
        await tester.pump();
      }
      expect(fadeFinder, findsOneWidget);
      expect(scaleFinder, findsOneWidget);
      FadeTransition fade() => tester.widget<FadeTransition>(fadeFinder);
      ScaleTransition scale() => tester.widget<ScaleTransition>(scaleFinder);
      expect(fade().opacity.value, closeTo(0.0, 0.01));
      expect(scale().scale.value, closeTo(0.96, 0.01));

      await tester.pump(const Duration(milliseconds: 70));
      expect(fade().opacity.value, greaterThan(0.0));
      expect(fade().opacity.value, lessThan(1.0));
      expect(scale().scale.value, greaterThan(0.96));
      expect(scale().scale.value, lessThan(1.0));

      await tester.pump(const Duration(milliseconds: 160));
      expect(fade().opacity.value, closeTo(1.0, 0.01));
      expect(scale().scale.value, closeTo(1.0, 0.01));

      final ModalRoute<dynamic>? route = ModalRoute.of(
        tester.element(find.byKey(const ValueKey<String>('editor-rail'))),
      );
      expect(route, isA<PageRouteBuilder<void>>());
      expect(route?.transitionDuration, const Duration(milliseconds: 220));
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );
}
