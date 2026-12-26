import 'dart:math' as math;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/units/paper_units.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/features/editor/a4_scale.dart';
import 'package:x_notebook/features/editor/display_calibration.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';

import '../support/app_pump.dart';
import '../support/editor_motion_helpers.dart';

Matrix4 _transformMatrix(WidgetTester tester) => tester
    .widget<Transform>(
      find.byKey(const ValueKey<String>('canvas-view-transform')),
    )
    .transform;

double _matrixScale(Matrix4 m) {
  final double a = m.entry(0, 0);
  final double b = m.entry(1, 0);
  return math.sqrt(a * a + b * b);
}

Future<void> _waitFor(WidgetTester tester, Finder finder) => pumpUntil(
  tester,
  () async => finder.evaluate().isNotEmpty,
  reason: 'öğe bulunamadı: $finder',
);

ProviderContainer _container(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byKey(const ValueKey<String>('editor-rail'))),
  listen: false,
);

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('mm ↔ pt dönüşümü ve A4 şablon aralıkları', () {
    expect(mmToPageUnits(25.4), closeTo(72.0, 1e-9));
    expect(pageUnitsToMm(kA4WidthMm * kPointsPerMm), closeTo(210.0, 1e-9));
    expect(kGridSpacingMm, 5.0);
    expect(kLinedSpacingMm, 7.0);
    expect(clampPenWidthMm(0.05), kMinPenWidthMm);
    expect(clampPenWidthMm(9.0), kMaxPenWidthMm);
    expect(kDefaultPxPerMm, closeTo(6.2992, 0.001));
  });

  testWidgets(
    'kalem paneli mm hızlı butonları ve sürgüsü kalınlığı mm ayarlar',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Mm Kalem');
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, page.documentId);

      await tester.longPress(find.byTooltip('Kalem'));
      await pumpUi(tester);
      expect(
        find.byKey(const ValueKey<String>('pen-width-mm-slider')),
        findsOneWidget,
      );
      expect(find.text('0.3 mm'), findsOneWidget);
      expect(find.text('0.5 mm'), findsOneWidget);
      expect(find.text('0.7 mm'), findsOneWidget);
      expect(find.text('1.0 mm'), findsOneWidget);

      final EditorController controller = controllerFor(tester, page.id);
      await tester.tap(find.byKey(const ValueKey<String>('pen-width-mm-0.5')));
      await pumpUi(tester);
      expect(controller.state.penWidthMm, closeTo(0.5, 1e-9));
      expect(controller.state.penWidth, closeTo(mmToPageUnits(0.5), 1e-9));
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('pen-width-mm-value')),
            )
            .data,
        '0.50 mm',
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('pen-width-mm-0.7')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('pen-width-mm-0.7')));
      await pumpUi(tester);
      expect(controller.state.penWidthMm, closeTo(0.7, 1e-9));

      final double before = controller.state.penWidthMm;
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('pen-width-mm-slider')),
      );
      await tester.drag(
        find.byKey(const ValueKey<String>('pen-width-mm-slider')),
        const Offset(60, 0),
      );
      await pumpUi(tester);
      expect(controller.state.penWidthMm, greaterThan(before));
      expect(controller.state.penWidthMm, lessThanOrEqualTo(kMaxPenWidthMm));
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    '1:1 A4 butonu ~200 ms animasyonla 210 mm genişlik ve yatay merkez',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'A4 Kilit');
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, page.documentId);

      final Finder button = find.byKey(
        const ValueKey<String>('a4-actual-size-button'),
      );
      expect(button, findsOneWidget);
      expect(find.text('1:1 A4'), findsOneWidget);

      final double pageLayoutWidth = tester
          .getSize(find.byKey(ValueKey<String>('page-canvas-${page.id}')))
          .width;
      final double expectedScale = a4ActualSizeScale(
        pageWidthMm: kA4WidthMm,
        pageWidthLayout: pageLayoutWidth,
        pxPerMm: kDefaultPxPerMm,
        paperScale: kPaperTransformModeScale,
      );

      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      final double midScale = _matrixScale(_transformMatrix(tester));
      expect(midScale, greaterThan(1.0));
      expect(midScale, lessThan(expectedScale));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();

      final double finalScale = _matrixScale(_transformMatrix(tester));
      expect(finalScale, closeTo(expectedScale, 1e-4));

      final Rect pageRect = tester.getRect(
        find.byKey(ValueKey<String>('page-canvas-${page.id}')),
      );
      expect(pageRect.width, closeTo(kA4WidthMm * kDefaultPxPerMm, 0.5));
      expect(pageRect.center.dx, closeTo(720.0, 0.5));
      expect(
        find.byKey(const ValueKey<String>('canvas-mode-badge')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'kalibrasyon penceresi pxPerMm değerini kalıcı kaydeder ve 1:1 A4 kullanır',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Kalibrasyon');
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, page.documentId);

      await tester.tap(find.byTooltip('Sayfa seçenekleri'));
      await pumpUi(tester);
      await _waitFor(
        tester,
        find.byKey(const ValueKey<String>('page-menu-goto')),
      );
      await tester.tap(find.text('1:1 A4'));
      await pumpUi(tester);
      await tester.pump(const Duration(milliseconds: 260));
      expect(
        find.byKey(const ValueKey<String>('canvas-mode-badge')),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Sayfa seçenekleri'));
      await pumpUi(tester);
      await _waitFor(
        tester,
        find.byKey(const ValueKey<String>('page-menu-calibrate')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('page-menu-calibrate')),
      );
      await pumpUi(tester);
      await _waitFor(
        tester,
        find.byKey(const ValueKey<String>('calibration-dialog')),
      );

      expect(find.text('Gerçek Boyut Kalibrasyonu (1:1 A4)'), findsOneWidget);
      expect(
        find.textContaining('Standart banka/kimlik kartını (85.6 mm)'),
        findsOneWidget,
      );
      final Finder card = find.byKey(
        const ValueKey<String>('calibration-reference-card'),
      );
      expect(card, findsOneWidget);
      final double initialCardWidth = tester.getSize(card).width;
      expect(initialCardWidth, closeTo(85.6 * kDefaultPxPerMm, 0.5));

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('calibration-slider')),
      );
      await tester.drag(
        find.byKey(const ValueKey<String>('calibration-slider')),
        const Offset(90, 0),
      );
      await pumpUi(tester);
      final String valueText = tester
          .widget<Text>(
            find.byKey(const ValueKey<String>('calibration-px-per-mm')),
          )
          .data!;
      final double calibrated = double.parse(
        RegExp(r'([0-9]+\.[0-9]+)').firstMatch(valueText)!.group(1)!,
      );
      expect(calibrated, greaterThan(kDefaultPxPerMm));
      expect(tester.getSize(card).width, closeTo(85.6 * calibrated, 0.5));

      await tester.tap(find.byKey(const ValueKey<String>('calibration-save')));
      await pumpUi(tester, frames: 12);
      expect(
        find.byKey(const ValueKey<String>('calibration-dialog')),
        findsNothing,
      );

      final ProviderContainer container = _container(tester);
      expect(container.read(pxPerMmProvider), closeTo(calibrated, 1e-6));
      final double? stored = await DisplayCalibrationRepository(db)
          .readPxPerMm();
      expect(stored, closeTo(calibrated, 1e-4));

      await tester.tap(
        find.byKey(const ValueKey<String>('a4-actual-size-button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      final Rect pageRect = tester.getRect(
        find.byKey(ValueKey<String>('page-canvas-${page.id}')),
      );
      expect(pageRect.width, closeTo(kA4WidthMm * calibrated, 1.0));
      expect(pageRect.center.dx, closeTo(720.0, 0.5));
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );
}
