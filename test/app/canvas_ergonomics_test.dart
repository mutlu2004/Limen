import 'dart:math' as math;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/data/database/app_database.dart';

import '../support/app_pump.dart';
import '../support/editor_motion_helpers.dart';

Rect canvasRect(WidgetTester tester) =>
    tester.getRect(find.byKey(const ValueKey<String>('ink-canvas')).first);

Matrix4 transformMatrix(WidgetTester tester) {
  return tester
      .widget<Transform>(find.byKey(const ValueKey<String>('canvas-view-transform')))
      .transform;
}

double matrixScale(Matrix4 m) {
  final double a = m.entry(0, 0);
  final double b = m.entry(1, 0);
  return math.sqrt(a * a + b * b);
}

double matrixAngleDegrees(Matrix4 m) {
  return math.atan2(m.entry(1, 0), m.entry(0, 0)) * 180 / math.pi;
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'parmakla 450 ms basılı tutma modu değiştirir; kalemle basılı tutma değiştirmez',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Ergonomi Mod');
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, page.documentId);

      final Offset center = tester.getCenter(
        find.byKey(const ValueKey<String>('ink-canvas')).first,
      );

      // Kalemle uzun bekleme modu değiştirmez.
      final TestGesture stylus = await tester.startGesture(
        center,
        kind: PointerDeviceKind.stylus,
      );
      await tester.pump(const Duration(milliseconds: 520));
      await stylus.up();
      await pumpUi(tester);
      expect(
        find.byKey(const ValueKey<String>('canvas-mode-badge')),
        findsNothing,
      );

      // Parmakla 450 ms basılı tutma Kağıt/Zoom Modu'na geçirir.
      final TestGesture touch = await tester.startGesture(
        center,
        kind: PointerDeviceKind.touch,
      );
      await tester.pump(const Duration(milliseconds: 460));
      await touch.up();
      await pumpUi(tester);
      expect(
        find.byKey(const ValueKey<String>('canvas-mode-badge')),
        findsOneWidget,
      );
      expect(find.textContaining('Kağıt / Zoom Modu'), findsOneWidget);

      // Tekrar basılı tutma moddan çıkarır.
      final TestGesture exitTouch = await tester.startGesture(
        center,
        kind: PointerDeviceKind.touch,
      );
      await tester.pump(const Duration(milliseconds: 460));
      await exitTouch.up();
      await pumpUi(tester);
      expect(find.textContaining('Yazım Modu'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'zoom modunda serbest döndürme, yakınlaştırma ve eğik kağıda kalem doğruluğu',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Eğik Kağıt');
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, page.documentId);

      final Finder canvasFinder = find.byKey(const ValueKey<String>('ink-canvas')).first;
      final Offset center = tester.getCenter(canvasFinder);

      // Yazım modunda dışa çimdikleme kağıdı oynatmaz.
      final Matrix4 locked = transformMatrix(tester).clone();
      final TestGesture lock1 = await tester.startGesture(
        center + const Offset(-80, 0),
        kind: PointerDeviceKind.touch,
        pointer: 101,
      );
      final TestGesture lock2 = await tester.startGesture(
        center + const Offset(80, 0),
        kind: PointerDeviceKind.touch,
        pointer: 102,
      );
      await tester.pump();
      await lock1.moveTo(center + const Offset(-140, 0));
      await lock2.moveTo(center + const Offset(140, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await lock1.up();
      await lock2.up();
      await pumpUi(tester);
      expect(transformMatrix(tester), locked);

      // Zoom moduna geç.
      final TestGesture hold = await tester.startGesture(
        center,
        kind: PointerDeviceKind.touch,
        pointer: 103,
      );
      await tester.pump(const Duration(milliseconds: 460));
      await hold.up();
      await pumpUi(tester);

      // 30° döndür ve ~1.3x yakınlaştır.
      const double radius = 80;
      final TestGesture f1 = await tester.startGesture(
        center + const Offset(-radius, 0),
        kind: PointerDeviceKind.touch,
        pointer: 104,
      );
      final TestGesture f2 = await tester.startGesture(
        center + const Offset(radius, 0),
        kind: PointerDeviceKind.touch,
        pointer: 105,
      );
      await tester.pump();
      const double targetAngle = 30 * math.pi / 180;
      const double targetRadius = 104;
      for (int i = 1; i <= 6; i++) {
        final double a = targetAngle * i / 6;
        final double r = radius + (targetRadius - radius) * i / 6;
        await f1.moveTo(
          center + Offset(-math.cos(a) * r, -math.sin(a) * r),
        );
        await f2.moveTo(center + Offset(math.cos(a) * r, math.sin(a) * r));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await f1.up();
      await f2.up();
      await pumpUi(tester);

      final Matrix4 transformed = transformMatrix(tester);
      expect(matrixAngleDegrees(transformed), closeTo(30, 0.5));
      expect(matrixScale(transformed), closeTo(targetRadius / radius, 0.03));

      // Döndürülmüş/yakınlaştırılmış tuvalde kalemle çiz: koordinatlar
      // sayfanın mantıksal koordinatlarına tam yansımalı.
      final RenderBox box = tester.renderObject(canvasFinder);
      Offset toScreen(Offset logical) {
        final Offset local = Offset(
          logical.dx / page.width * box.size.width,
          logical.dy / page.height * box.size.height,
        );
        return box.localToGlobal(local);
      }

      final Offset startLogical = Offset(page.width * 0.45, page.height * 0.45);
      final Offset endLogical = Offset(page.width * 0.55, page.height * 0.48);
      final TestGesture pen = await tester.startGesture(
        toScreen(startLogical),
        kind: PointerDeviceKind.stylus,
      );
      await pen.moveTo(toScreen(Offset.lerp(startLogical, endLogical, 0.5)!));
      await tester.pump(const Duration(milliseconds: 16));
      await pen.moveTo(toScreen(endLogical));
      await tester.pump(const Duration(milliseconds: 16));
      await pen.up();
      await pumpUi(tester);

      final List<PageObjectRow> rows = await db.select(db.pageObjects).get();
      final PageObjectRow stroke = rows.last;
      final List<InkPoint> points = decodeInkPoints(inkFromBytes(stroke.ink!));
      expect(points, isNotEmpty);
      expect(points.first.offset.dx, closeTo(startLogical.dx, 3));
      expect(points.first.offset.dy, closeTo(startLogical.dy, 3));
      expect(points.last.offset.dx, closeTo(endLogical.dx, 3));
      expect(points.last.offset.dy, closeTo(endLogical.dy, 3));

      // Toplam açı 30 + 58 = 88° -> 90°'ye hafif snap.
      final Offset newCenter = tester.getCenter(canvasFinder);
      final TestGesture s1 = await tester.startGesture(
        newCenter + const Offset(-120, 0),
        kind: PointerDeviceKind.touch,
        pointer: 106,
      );
      final TestGesture s2 = await tester.startGesture(
        newCenter + const Offset(120, 0),
        kind: PointerDeviceKind.touch,
        pointer: 107,
      );
      await tester.pump();
      const double snapTarget = 58 * math.pi / 180;
      for (int i = 1; i <= 4; i++) {
        final double a = snapTarget * i / 4;
        await s1.moveTo(
          newCenter + Offset(-math.cos(a) * 120, -math.sin(a) * 120),
        );
        await s2.moveTo(
          newCenter + Offset(math.cos(a) * 120, math.sin(a) * 120),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      await s1.up();
      await s2.up();
      await pumpUi(tester);
      final Matrix4 beforeExit = transformMatrix(tester).clone();
      expect(matrixAngleDegrees(beforeExit), closeTo(90, 0.3));

      // Yazım Modu'na dönünce zoom seviyesi ve açı korunur, tuval kilitlenir.
      final TestGesture exitHold = await tester.startGesture(
        newCenter,
        kind: PointerDeviceKind.touch,
        pointer: 108,
      );
      await tester.pump(const Duration(milliseconds: 460));
      await exitHold.up();
      await pumpUi(tester);
      expect(find.textContaining('Yazım Modu'), findsOneWidget);
      expect(transformMatrix(tester), beforeExit);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'yazım modunda parmakla sayfa kaydırma kilitli; kağıt/zoom modunda açık '
    've mod değişiminde kaydırma konumu korunur',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Kaydırma Kilidi');
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, page.documentId);

      final Finder scrollFinder = find.byKey(
        const ValueKey<String>('canvas-scroll-vertical'),
      );
      ListView scrollView() =>
          tester.widget<ListView>(scrollFinder);
      final ScrollController controller = scrollView().controller!;

      Future<void> dragTouch(Offset from) async {
        final TestGesture gesture = await tester.startGesture(
          from,
          kind: PointerDeviceKind.touch,
        );
        await tester.pump(const Duration(milliseconds: 16));
        for (int i = 0; i < 10; i++) {
          await gesture.moveBy(const Offset(0, -30));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 100));
        await pumpUi(tester);
      }

      Future<void> holdTouch(Offset at, int pointer) async {
        final TestGesture gesture = await tester.startGesture(
          at,
          kind: PointerDeviceKind.touch,
          pointer: pointer,
        );
        await tester.pump(const Duration(milliseconds: 460));
        await gesture.up();
        await pumpUi(tester);
      }

      expect(scrollView().physics, isA<NeverScrollableScrollPhysics>());
      expect(controller.offset, 0);
      final Offset start = tester.getCenter(
        find.byKey(const ValueKey<String>('ink-canvas')).first,
      );
      await dragTouch(start);
      expect(controller.offset, 0);

      // Kağıt/Zoom Modu'na geç: kaydırma açılır.
      await holdTouch(start, 301);
      expect(
        find.byKey(const ValueKey<String>('canvas-mode-badge')),
        findsOneWidget,
      );
      expect(scrollView().physics, isNot(isA<NeverScrollableScrollPhysics>()));
      await dragTouch(start);
      expect(controller.offset, greaterThan(50));
      final double scrolled = controller.offset;

      // Yazım Modu'na dön: kaydırma konumu korunur ve yeniden kilitlenir.
      final Offset afterScroll = tester.getCenter(
        find.byKey(const ValueKey<String>('ink-canvas')).first,
      );
      await holdTouch(afterScroll, 302);
      expect(find.textContaining('Yazım Modu'), findsOneWidget);
      expect(scrollView().physics, isA<NeverScrollableScrollPhysics>());
      expect(controller.offset, scrolled);
      await dragTouch(afterScroll);
      expect(controller.offset, scrolled);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'yazım modunda iki parmakla içe çimdikleme hareket başına tek Geri Al yapar',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Çimdik Geri Al');
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, page.documentId);

      final Finder canvasFinder = find.byKey(const ValueKey<String>('ink-canvas')).first;
      final Rect rect = canvasRect(tester);
      Offset toScreen(Offset logical) => Offset(
        rect.left + logical.dx / page.width * rect.width,
        rect.top + logical.dy / page.height * rect.height,
      );

      Future<void> drawLine(double y) async {
        final TestGesture pen = await tester.startGesture(
          toScreen(Offset(100, y)),
          kind: PointerDeviceKind.stylus,
        );
        await pen.moveTo(toScreen(Offset(300, y + 10)));
        await tester.pump(const Duration(milliseconds: 16));
        await pen.up();
        await pumpUi(tester);
      }

      await drawLine(160);
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'ilk çizgi eklenmedi',
      );
      await drawLine(260);
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 2,
        reason: 'ikinci çizgi eklenmedi',
      );

      // Yazım modunda dışa çimdikleme zoom yapmaz, geri alma da tetiklemez.
      final Offset center = tester.getCenter(canvasFinder);
      final Matrix4 before = transformMatrix(tester).clone();
      final TestGesture out1 = await tester.startGesture(
        center + const Offset(-50, 0),
        kind: PointerDeviceKind.touch,
        pointer: 201,
      );
      final TestGesture out2 = await tester.startGesture(
        center + const Offset(50, 0),
        kind: PointerDeviceKind.touch,
        pointer: 202,
      );
      await tester.pump();
      await out1.moveTo(center + const Offset(-140, 0));
      await out2.moveTo(center + const Offset(140, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await out1.up();
      await out2.up();
      await pumpUi(tester);
      expect(transformMatrix(tester), before);
      expect((await db.select(db.pageObjects).get()).length, 2);

      // İçe çimdikleme: tek Undo (2 -> 1). Parmaklar kalkmadan tekrar
      // yakınlaştırıp uzaklaştırmak ikinci Undo tetiklemez.
      final TestGesture in1 = await tester.startGesture(
        center + const Offset(-120, 0),
        kind: PointerDeviceKind.touch,
        pointer: 203,
      );
      final TestGesture in2 = await tester.startGesture(
        center + const Offset(120, 0),
        kind: PointerDeviceKind.touch,
        pointer: 204,
      );
      await tester.pump();
      await in1.moveTo(center + const Offset(-45, 0));
      await in2.moveTo(center + const Offset(45, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'çimdikleme geri almadı',
      );
      await in1.moveTo(center + const Offset(-140, 0));
      await in2.moveTo(center + const Offset(140, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await in1.moveTo(center + const Offset(-30, 0));
      await in2.moveTo(center + const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await pumpUi(tester);
      expect((await db.select(db.pageObjects).get()).length, 1);
      await in1.up();
      await in2.up();
      await pumpUi(tester);

      // Yeni çimdikleme hareketi tekrar bir Undo yapar (1 -> 0).
      final TestGesture again1 = await tester.startGesture(
        center + const Offset(-120, 0),
        kind: PointerDeviceKind.touch,
        pointer: 205,
      );
      final TestGesture again2 = await tester.startGesture(
        center + const Offset(120, 0),
        kind: PointerDeviceKind.touch,
        pointer: 206,
      );
      await tester.pump();
      await again1.moveTo(center + const Offset(-40, 0));
      await again2.moveTo(center + const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await pumpUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).isEmpty,
        reason: 'ikinci çimdikleme geri almadı',
      );
      await again1.up();
      await again2.up();
      await pumpUi(tester);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );
}
