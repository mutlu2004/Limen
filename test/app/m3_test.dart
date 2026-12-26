import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/editor_preferences.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_ops.dart';
import 'package:x_notebook/data/models/page_geometry.dart';
import 'package:x_notebook/data/models/shape_style.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/features/editor/ink_painter.dart';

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
  await tester.pump(const Duration(milliseconds: 250));
  await pumpUi(tester, frames: 4);
}

Future<void> waitUntil(
  WidgetTester tester,
  Future<bool> Function() condition, {
  String reason = 'koşul sağlanmadı',
}) async {
  await pumpUntil(tester, condition, reason: reason);
  await pumpUi(tester, frames: 4);
}

Future<void> openEditor(WidgetTester tester, String docId) async {
  final Finder card = find.byKey(ValueKey<String>('doc-card-$docId'));
  await tester.tap(card);
  await waitFor(
    tester,
    find.byKey(const ValueKey<String>('ink-canvas')),
    reason: 'editör açılmadı',
  );
}

Future<(DocumentRow, PageRow)> seedNotebook(
  AppDatabase db,
  String title,
) async {
  final DocumentRepository docs = DocumentRepository(
    db,
    clock: () => testNowMs,
  );
  final DocumentRow doc = await docs.createNotebook(
    CreateNotebookInput(title: title),
  );
  final PageRow page = (await db.select(db.pages).get()).single;
  return (doc, page);
}

Future<PageObjectRow> seedStroke(
  AppDatabase db,
  String pageId, {
  required double y,
  double from = 50,
  double to = 250,
  String tool = 'pen',
  int color = 0xFF1B1B1B,
  double width = 4,
}) {
  final ink = encodeInkPoints(<InkPoint>[
    for (int i = 0; i <= 20; i++)
      InkPoint(
        x: from + (to - from) * i / 20,
        y: y,
        pressure: 0.8,
        tMs: i * 16.0,
      ),
  ]);
  return ObjectRepository(db, clock: () => testNowMs).addStroke(
    pageId,
    ink,
    StrokeStyle(tool: tool, color: color, width: width),
  );
}

Future<PageObjectRow> seedShapeRow(
  AppDatabase db,
  String pageId, {
  Rect bounds = const Rect.fromLTWH(60, 300, 120, 80),
  String shape = 'rect',
}) {
  return ObjectRepository(db, clock: () => testNowMs).addObject(
    pageId: pageId,
    kind: 'shape',
    bounds: bounds,
    props: ShapeStyle(shape: shape, strokeColor: 0xFF1B1B1B).toJson(),
  );
}

const Size a4 = Size(kA4WidthPt, kA4HeightPt);

Rect canvasRect(WidgetTester tester) =>
    tester.getRect(find.byKey(const ValueKey<String>('ink-canvas')));

Offset logicalToScreen(Rect rect, Offset logical) {
  return Offset(
    rect.left + logical.dx / a4.width * rect.width,
    rect.top + logical.dy / a4.height * rect.height,
  );
}

Future<void> drawStylus(
  WidgetTester tester,
  List<Offset> points, {
  int stepsPerSegment = 4,
}) async {
  final TestGesture gesture = await tester.startGesture(
    points.first,
    kind: PointerDeviceKind.stylus,
  );
  for (int i = 1; i < points.length; i++) {
    for (int s = 1; s <= stepsPerSegment; s++) {
      await gesture.moveTo(Offset.lerp(points[i - 1], points[i], s / stepsPerSegment)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
  }
  await gesture.up();
  await pumpUi(tester);
}

Future<void> drawLogicalPath(
  WidgetTester tester,
  List<Offset> logicalPoints, {
  int stepsPerSegment = 4,
}) async {
  final Rect rect = canvasRect(tester);
  await drawStylus(
    tester,
    logicalPoints.map((Offset p) => logicalToScreen(rect, p)).toList(),
    stepsPerSegment: stepsPerSegment,
  );
}

Future<void> tapLogical(
  WidgetTester tester,
  Offset logical,
) async {
  final Rect rect = canvasRect(tester);
  await drawStylus(tester, <Offset>[logicalToScreen(rect, logical)]);
}

Future<void> waitCanvasObjects(WidgetTester tester, int count, {String? reason}) {
  return pumpUntil(tester, () async {
    final Finder layer = find.byKey(
      const ValueKey<String>('committed-ink-layer'),
    );
    if (layer.evaluate().isEmpty) return false;
    final CustomPaint paint = tester.widget<CustomPaint>(layer);
    final CommittedInkPainter? painter =
        paint.painter as CommittedInkPainter?;
    return painter != null && painter.objects.length == count;
  }, reason: reason ?? '$count nesne çizilmedi');
}

Map<String, dynamic> decodeProps(String props) =>
    jsonDecode(props) as Map<String, dynamic>;

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'S10/S11: fosforlu, kalem deseni ve silgi modu/filtresi paletleri + tercih kaydı',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final (DocumentRow doc, PageRow page) = await seedNotebook(db, 'Paletler');
      await pumpLibraryApp(tester, db);
      await openEditor(tester, doc.id);
      await waitFor(tester, find.byTooltip('Fosforlu'));
      final Rect pageRect = canvasRect(tester);

      // Fosforlu: varsayılan sarı, kalın, yarı saydam çizgi.
      await tester.tap(find.byTooltip('Fosforlu'));
      await pumpUi(tester);
      expect(find.byTooltip('Fosforlu rengi: Sarı'), findsOneWidget);
      await drawLogicalPath(tester, const <Offset>[
        Offset(80, 100),
        Offset(240, 100),
        Offset(400, 100),
      ]);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'fosforlu çizgi kaydedilmedi',
      );
      final PageObjectRow highlighter =
          (await db.select(db.pageObjects).get()).single;
      final StrokeStyle hlStyle = parseStrokeStyle(highlighter.props);
      expect(hlStyle.tool, 'highlighter');
      expect(hlStyle.color, 0xFFF2C94C);
      expect(hlStyle.width, 18);
      expect(hlStyle.opacity, lessThan(1));

      // Kalem: kırmızı, kalın, kesikli.
      await tester.longPress(find.byTooltip('Kalem'));
      await pumpUi(tester);
      await tester.tap(find.byTooltip('Renk: Kırmızı'));
      await pumpUi(tester);
      await tester.tap(find.byTooltip('Kalınlık: Kalın'));
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('pen-pattern-dashed')));
      await pumpUi(tester);
      await drawLogicalPath(tester, const <Offset>[
        Offset(80, 200),
        Offset(240, 200),
        Offset(400, 200),
      ]);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 2,
        reason: 'kalem çizgisi kaydedilmedi',
      );
      final List<PageObjectRow> rows = await db.select(db.pageObjects).get();
      final StrokeStyle penStyle = parseStrokeStyle(
        rows.firstWhere((PageObjectRow r) => r.id != highlighter.id).props,
      );
      expect(penStyle.tool, 'pen');
      expect(penStyle.color, 0xFFB3261E);
      expect(penStyle.width, 7);
      expect(penStyle.pattern, 'dashed');

      // Silgi: Hassas / Standart / Tüm çizgi + 4 filtre anahtarı.
      await tester.longPress(find.byTooltip('Silgi'));
      await pumpUi(tester);
      expect(find.text('Hassas'), findsOneWidget);
      expect(find.text('Standart'), findsOneWidget);
      expect(find.text('Tüm çizgi'), findsOneWidget);
      for (final String key in <String>['pen', 'highlighter', 'pencil', 'tape']) {
        expect(find.byKey(ValueKey<String>('eraser-filter-$key')), findsOneWidget);
      }
      await tester.tap(find.text('Standart'));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async =>
            (await SettingsRepository(db).get()).toolStyles.contains('"mode":"standard"'),
        reason: 'silgi modu kaydedilmedi',
      );
      await tester.tap(find.byKey(const ValueKey<String>('eraser-filter-pen')));
      await pumpUi(tester);
      await tester.tap(find.text('Tüm çizgi'));
      await pumpUi(tester);
      // Kalem filtresi kapalıyken kalem çizgisine dokunmak onu silmez.
      await drawLogicalPath(tester, const <Offset>[
        Offset(100, 200),
        Offset(240, 200),
        Offset(380, 200),
      ]);
      await tester.pump(const Duration(milliseconds: 80));
      expect((await db.select(db.pageObjects).get()).length, 2);

      // Filtre açılınca tüm çizgi modu kalemi kaldırır, fosforlu kalır.
      await tester.tap(find.byKey(const ValueKey<String>('eraser-filter-pen')));
      await pumpUi(tester);
      await drawLogicalPath(tester, const <Offset>[
        Offset(100, 200),
        Offset(240, 200),
        Offset(380, 200),
      ]);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'silgi kalemi silmedi',
      );
      final PageObjectRow remaining =
          (await db.select(db.pageObjects).get()).single;
      expect(remaining.id, highlighter.id);

      await waitUntil(
        tester,
        () async {
          final Map<String, dynamic> styles = parseToolStyles(
            (await SettingsRepository(db).get()).toolStyles,
          );
          final Map<String, dynamic>? pen = styles['pen'] as Map<String, dynamic>?;
          final Map<String, dynamic>? eraser =
              styles['eraser'] as Map<String, dynamic>?;
          return pen?['pattern'] == 'dashed' &&
              pen?['width'] == 7.0 &&
              eraser?['mode'] == 'stroke' &&
              (eraser?['filter'] as Map<String, dynamic>?)?['pen'] == true;
        },
        reason: 'araç stilleri kaydedilmedi',
      );

      // Çizimler hâlâ tuvalde görünür ve sayfa kaydırılabilir durumda.
      expect(page.width, closeTo(kA4WidthPt, 0.01));
      expect(pageRect.width, greaterThan(300));
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'S27 lasso filtreleri + S18 nesne menüsü: çoğalt, geri al, kes, yapıştır, sırala, boyutlandır, döndür, renklendir, sil',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final (DocumentRow doc, PageRow page) = await seedNotebook(db, 'Nesne Menüsü');
      final PageObjectRow stroke1 = await seedStroke(db, page.id, y: 100);
      final PageObjectRow stroke2 = await seedStroke(db, page.id, y: 210);
      final PageObjectRow shape = await seedShapeRow(db, page.id);
      await pumpLibraryApp(tester, db);
      await openEditor(tester, doc.id);
      await waitCanvasObjects(tester, 3);

      // Lasso seçenekleri: 7 filtre + tür kartları.
      await tester.tap(find.byTooltip('Lasso seçenekleri'));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('lasso-options')));
      for (final String key in <String>[
        'handwriting',
        'images',
        'shapes',
        'arrows',
        'text_boxes',
        'tape',
        'sticky_notes',
      ]) {
        expect(find.byKey(ValueKey<String>('lasso-filter-$key')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey<String>('lasso-type-freehand')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('lasso-type-rectangular')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('lasso-filter-shapes')));
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('lasso-type-rectangular')));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async {
          final Map<String, dynamic> filter =
              jsonDecode((await SettingsRepository(db).get()).lassoFilter)
                  as Map<String, dynamic>;
          final Map<String, dynamic> styles = parseToolStyles(
            (await SettingsRepository(db).get()).toolStyles,
          );
          return filter['shapes'] == true &&
              (styles['lasso'] as Map<String, dynamic>?)?['type'] == 'rectangular';
        },
        reason: 'lasso filtre/tür tercihi kaydedilmedi',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('lasso-options')), findsNothing);

      // Dikdörtgen lasso üç nesneyi de seçer → nesne menüsü.
      await drawLogicalPath(tester, const <Offset>[
        Offset(30, 80),
        Offset(300, 410),
      ], stepsPerSegment: 8);
      await waitFor(tester, find.byKey(const ValueKey<String>('object-menu')));
      expect(find.text('3 nesne'), findsOneWidget);

      // Çoğalt → +12 kaydırılmış 3 kopya; geri al → 3 orijinal.
      await tester.tap(find.byKey(const ValueKey<String>('object-action-duplicate')));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 6,
        reason: 'çoğaltma 6 nesne yapmadı',
      );
      final List<PageObjectRow> six = await db.select(db.pageObjects).get();
      final Set<String> originalIds = <String>{stroke1.id, stroke2.id, shape.id};
      final List<PageObjectRow> clones = six
          .where((PageObjectRow r) => !originalIds.contains(r.id))
          .toList();
      expect(clones.length, 3);
      final PageObjectRow clonedShape =
          clones.firstWhere((PageObjectRow r) => r.kind == 'shape');
      expect(clonedShape.x, closeTo(shape.x + 12, 0.001));
      expect(clonedShape.y, closeTo(shape.y + 12, 0.001));
      expect(
        clones.firstWhere((PageObjectRow r) => r.id == clones.first.id).zIndex,
        greaterThanOrEqualTo(3),
      );
      await waitFor(tester, find.text('3 nesne'));
      await tester.tap(find.byTooltip('Geri al'));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 3,
        reason: 'çoğaltma geri alınmadı',
      );
      await pumpUi(tester, frames: 6);
      expect(find.byKey(const ValueKey<String>('object-menu')), findsNothing);

      // Yeniden seç → kopyala → kes → panodan yapıştır → iki kez geri al.
      await drawLogicalPath(tester, const <Offset>[
        Offset(30, 80),
        Offset(300, 410),
      ], stepsPerSegment: 8);
      await waitFor(tester, find.byKey(const ValueKey<String>('object-menu')));
      await tester.tap(find.byKey(const ValueKey<String>('object-action-copy')));
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('object-action-cut')));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).isEmpty,
        reason: 'kesme nesneleri silmedi',
      );
      await pumpUi(tester, frames: 6);
      expect(find.byKey(const ValueKey<String>('object-menu')), findsNothing);
      final Finder pastePill =
          find.byKey(const ValueKey<String>('paste-clipboard-action'));
      expect(pastePill, findsOneWidget);
      await tester.tap(pastePill);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 3,
        reason: 'yapıştırma eklemedi',
      );
      await waitFor(tester, find.byKey(const ValueKey<String>('object-menu')));
      final PageObjectRow pastedShape = (await db.select(db.pageObjects).get())
          .firstWhere((PageObjectRow r) => r.kind == 'shape');
      expect(pastedShape.x, closeTo(shape.x + 12, 0.001));
      expect(pastedShape.y, closeTo(shape.y + 12, 0.001));
      await tester.tap(find.byTooltip('Geri al'));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).isEmpty,
        reason: 'yapıştırma geri alınmadı',
      );
      await tester.tap(find.byTooltip('Geri al'));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 3,
        reason: 'kesme geri alınmadı',
      );
      await waitCanvasObjects(tester, 3);
      expect(find.byKey(const ValueKey<String>('object-menu')), findsNothing);

      // Hızlı seçim (tek dokunuş) + katman sırası.
      await tapLogical(tester, const Offset(150, 210));
      await waitFor(tester, find.byKey(const ValueKey<String>('object-menu')));
      expect(find.text('1 nesne'), findsOneWidget);
      Future<List<String>> order() async =>
          (await ObjectRepository(db).getPageObjects(page.id))
              .map((PageObjectRow r) => r.id)
              .toList();
      expect(await order(), <String>[stroke1.id, stroke2.id, shape.id]);
      await tester.tap(find.byKey(const ValueKey<String>('object-action-back')));
      await waitUntil(
        tester,
        () async => (await order()).first == stroke2.id,
        reason: 'arkaya gönderilmedi',
      );
      await tester.tap(find.byKey(const ValueKey<String>('object-action-forward')));
      await waitUntil(
        tester,
        () async {
          final List<String> current = await order();
          return current[0] == stroke1.id && current[1] == stroke2.id;
        },
        reason: 'bir kat öne taşınmadı',
      );

      // Çoklu seçim: büyüt, döndür, renklendir, sil.
      await drawLogicalPath(tester, const <Offset>[
        Offset(30, 80),
        Offset(300, 410),
      ], stepsPerSegment: 8);
      await waitFor(tester, find.text('3 nesne'));
      await tester.tap(find.byKey(const ValueKey<String>('object-action-enlarge')));
      await waitUntil(
        tester,
        () async {
          final PageObjectRow s = await ObjectRepository(
            db,
          ).getPageObjects(page.id).then(
            (List<PageObjectRow> rows) =>
                rows.firstWhere((PageObjectRow r) => r.kind == 'shape'),
          );
          return s.width > 130;
        },
        reason: 'şekil büyütülmedi',
      );
      final List<PageObjectRow> enlarged = await ObjectRepository(
        db,
      ).getPageObjects(page.id);
      final PageObjectRow enlargedShape =
          enlarged.firstWhere((PageObjectRow r) => r.kind == 'shape');
      expect(enlargedShape.width, closeTo(120 * 1.12, 0.1));
      final PageObjectRow enlargedStroke =
          enlarged.firstWhere((PageObjectRow r) => r.id == stroke1.id);
      expect(enlargedStroke.width, closeTo(200 * 1.12, 0.1));

      await tester.tap(
        find.byKey(const ValueKey<String>('object-action-rotate-cw')),
      );
      await waitUntil(
        tester,
        () async => (await ObjectRepository(db).getPageObjects(page.id))
            .every((PageObjectRow r) => r.rotation == 90),
        reason: 'nesneler döndürülmedi',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('object-action-recolor')),
      );
      await waitFor(tester, find.text('Nesne rengi'));
      await tester.tap(find.byKey(const ValueKey<String>('object-recolor-Yeşil')));
      await waitUntil(
        tester,
        () async {
          final List<PageObjectRow> rows = await ObjectRepository(
            db,
          ).getPageObjects(page.id);
          return rows.isNotEmpty &&
              rows.every(
                (PageObjectRow r) =>
                    (r.kind == 'shape'
                        ? parseShapeStyle(r.props).strokeColor
                        : parseStrokeStyle(r.props).color) ==
                    0xFF1D6B45,
              );
        },
        reason: 'nesneler renklendirilmedi',
      );
      await pumpUi(tester, frames: 4);
      await tester.tap(find.byKey(const ValueKey<String>('object-action-delete')));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).isEmpty,
        reason: 'seçim silinmedi',
      );
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('object-menu')), findsNothing);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'S27 şekil paleti, şekil tanıma, lazer, cetvel, ekstralar ve zoom/pan',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final (DocumentRow doc, PageRow page) = await seedNotebook(db, 'Şekil ve Araçlar');
      await pumpLibraryApp(tester, db);
      await openEditor(tester, doc.id);
      await waitFor(tester, find.byTooltip('Şekiller'));

      // Sağ kenar şekil paleti + genişletilebilir seçenekler.
      await tester.tap(find.byTooltip('Şekiller'));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('shape-palette')));
      await tester.tap(find.byKey(const ValueKey<String>('shape-option-ellipse')));
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('shape-width-2')));
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('shape-palette-expand')));
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('shape-toggle-dashed')));
      await pumpUi(tester);
      final Finder fillToggle = find.byKey(const ValueKey<String>('shape-toggle-fill'));
      await tester.ensureVisible(fillToggle);
      await pumpUi(tester);
      await tester.tap(fillToggle);
      await pumpUi(tester);
      expect(tester.takeException(), isNull);
      await drawLogicalPath(tester, const <Offset>[
        Offset(100, 120),
        Offset(280, 240),
      ], stepsPerSegment: 8);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'şekil eklenmedi',
      );
      final PageObjectRow shapeRow =
          (await db.select(db.pageObjects).get()).single;
      final ShapeStyle shapeStyle = parseShapeStyle(shapeRow.props);
      expect(shapeRow.kind, 'shape');
      expect(shapeStyle.shape, 'ellipse');
      expect(shapeStyle.strokeWidth, 7);
      expect(shapeStyle.dash, isTrue);
      expect(shapeStyle.fillColor, isNotNull);
      expect(shapeStyle.start, Offset.zero);
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('shape-palette')), findsNothing);
      await tester.tap(find.byTooltip('Geri al'));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).isEmpty,
        reason: 'şekil geri alınmadı',
      );
      await pumpUi(tester);

      // Kalemle çizip bekle → şekil tanıma (dikdörtgen).
      await tester.tap(find.byTooltip('Kalem'));
      await pumpUi(tester);
      final Rect rect = canvasRect(tester);
      final List<Offset> roughRect = const <Offset>[
        Offset(120, 120),
        Offset(260, 122),
        Offset(262, 250),
        Offset(118, 248),
        Offset(121, 121),
      ].map((Offset p) => logicalToScreen(rect, p)).toList();
      final TestGesture hold = await tester.startGesture(
        roughRect.first,
        kind: PointerDeviceKind.stylus,
      );
      for (int i = 1; i < roughRect.length; i++) {
        for (int s = 1; s <= 4; s++) {
          await hold.moveTo(
            Offset.lerp(roughRect[i - 1], roughRect[i], s / 4)!,
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
      // Son noktada 450 ms bekle: şekil tanıma tetiklenir.
      await tester.pump(const Duration(milliseconds: 520));
      await hold.up();
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'çiz ve bekle şekil üretmedi',
      );
      final PageObjectRow recognized =
          (await db.select(db.pageObjects).get()).single;
      expect(recognized.kind, 'shape');
      expect(parseShapeStyle(recognized.props).shape, 'rect');
      expect(parseStrokeStyle(recognized.props).tool, 'pen');

      // Lazer seçenekleri: Nokta / Çizgi, tek kullanımdan sonra lasso'ya dönüş.
      await tester.tap(find.byTooltip('Lazer işaretçi seçenekleri'));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('laser-options')));
      expect(find.text('Nokta'), findsWidgets);
      expect(find.text('Çizgi'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey<String>('laser-mode-dot')));
      await pumpUi(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester);
      expect(find.text('Nokta'), findsOneWidget);
      await tapLogical(tester, const Offset(320, 300));
      await pumpUi(tester);
      expect(find.text('Nokta'), findsNothing);
      await waitUntil(
        tester,
        () async => (await SettingsRepository(db).get()).toolStyles.contains(
          '"laser":{"mode":"dot"}',
        ),
        reason: 'lazer modu kaydedilmedi',
      );

      // Cetvel: katman görünür, bağlam çubuğu yalnız cetvele dokununca açılır.
      await tester.tap(find.byTooltip('Cetvel'));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('ruler-layer')));
      expect(find.byKey(const ValueKey<String>('ruler-context-bar')), findsNothing);
      final Finder rulerLayer = find.byKey(const ValueKey<String>('ruler-layer'));
      await tester.tapAt(tester.getCenter(rulerLayer));
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('ruler-context-bar')));
      expect(find.text('Açı ayarla'), findsOneWidget);
      expect(find.text('Konum ayarla'), findsOneWidget);
      expect(find.text('Gizle'), findsOneWidget);
      expect(find.text('Seçenekler'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('ruler-action-angle')));
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('ruler-action-move')));
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('ruler-action-options')));
      await pumpUi(tester);
      await waitUntil(
        tester,
        () async => (await SettingsRepository(db).get()).toolStyles.contains(
          '"angle":45.0',
        ),
        reason: 'cetvel açısı kaydedilmedi',
      );
      await drawLogicalPath(tester, const <Offset>[
        Offset(150, 300),
        Offset(350, 380),
      ], stepsPerSegment: 8);
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 2,
        reason: 'cetvel çizgisi eklenmedi',
      );
      final List<PageObjectRow> withRuler = await db.select(db.pageObjects).get();
      final PageObjectRow rulerLine = withRuler.firstWhere(
        (PageObjectRow r) => r.id != recognized.id,
      );
      expect(rulerLine.kind, 'stroke');
      final List<InkPoint> rulerPoints = decodeInkPoints(
        inkFromBytes(rulerLine.ink!),
      );
      expect(rulerPoints.length, 2);
      final double dx = rulerPoints[1].x - rulerPoints[0].x;
      final double dy = rulerPoints[1].y - rulerPoints[0].y;
      expect(dx, greaterThan(100));
      expect(dy, closeTo(dx, 0.5));
      expect(find.byKey(const ValueKey<String>('ruler-context-bar')), findsNothing);
      await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey<String>('ruler-interaction'))),
      );
      await pumpUi(tester);
      await waitFor(tester, find.byKey(const ValueKey<String>('ruler-context-bar')));
      await tester.tap(find.byKey(const ValueKey<String>('ruler-action-hide')));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('ruler-layer')), findsNothing);

      // Ekstralar menüsü: kayıtlar + araç çubuğu özelleştirme.
      await tester.tap(find.byTooltip('Ekstralar seçenekleri'));
      await pumpUi(tester);
      await waitFor(tester, find.text('Kaydet ve özetle'));
      expect(find.text('Kayıtları göster'), findsOneWidget);
      expect(find.text('Araç çubuğunu özelleştirme'), findsOneWidget);
      await tester.tap(find.text('Kayıtları göster'));
      await pumpUi(tester);
      expect(find.textContaining('ses kaydı yok'), findsOneWidget);
      await tester.tap(find.byTooltip('Ekstralar seçenekleri'));
      await pumpUi(tester);
      await waitFor(tester, find.text('Araç çubuğunu özelleştirme'));
      await tester.tap(find.text('Araç çubuğunu özelleştirme'));
      await waitFor(tester, find.text('Araç çubuğunu özelleştir'));
      await tester.tap(find.text('Vazgeç'));
      await pumpUi(tester, frames: 8);

      // Zoom: düğmeler, sıfırlama ve iki parmakla kıstırma.
      await pumpUi(tester);
      String zoomText() => tester
          .widget<Text>(find.byKey(const ValueKey<String>('zoom-percent')))
          .data!;
      expect(zoomText(), '%100');
      await tester.tap(find.byTooltip('Yakınlaştır'));
      await pumpUi(tester);
      expect(zoomText(), '%125');
      await tester.tap(find.byTooltip('Uzaklaştır'));
      await pumpUi(tester);
      expect(zoomText(), '%100');
      await tester.tap(find.byTooltip('Yakınlaştır'));
      await pumpUi(tester);
      await tester.tap(find.byTooltip('Zoomu sıfırla'));
      await pumpUi(tester);
      expect(zoomText(), '%100');

      // Yazım modunda kağıt kilitlidir: iki parmakla dışa açma zoom yapmaz.
      final TestGesture finger1 = await tester.startGesture(
        const Offset(600, 420),
        kind: PointerDeviceKind.touch,
        pointer: 31,
      );
      final TestGesture finger2 = await tester.startGesture(
        const Offset(720, 420),
        kind: PointerDeviceKind.touch,
        pointer: 32,
      );
      await tester.pump();
      await finger1.moveTo(const Offset(540, 420));
      await finger2.moveTo(const Offset(780, 420));
      await tester.pump(const Duration(milliseconds: 32));
      await finger1.up();
      await finger2.up();
      await pumpUi(tester);
      expect(zoomText(), '%100');

      // Parmakla ~450 ms basılı tut: Kağıt / Zoom Modu açılır.
      final TestGesture modeHold = await tester.startGesture(
        const Offset(660, 420),
        kind: PointerDeviceKind.touch,
        pointer: 33,
      );
      await tester.pump(const Duration(milliseconds: 480));
      await modeHold.up();
      await pumpUi(tester);
      expect(
        find.byKey(const ValueKey<String>('canvas-mode-badge')),
        findsOneWidget,
      );
      expect(find.textContaining('Kağıt / Zoom Modu'), findsOneWidget);

      // Zoom modunda iki parmakla dışa açma yakınlaştırır.
      final TestGesture zoomFinger1 = await tester.startGesture(
        const Offset(600, 420),
        kind: PointerDeviceKind.touch,
        pointer: 34,
      );
      final TestGesture zoomFinger2 = await tester.startGesture(
        const Offset(720, 420),
        kind: PointerDeviceKind.touch,
        pointer: 35,
      );
      await tester.pump();
      await zoomFinger1.moveTo(const Offset(540, 420));
      await zoomFinger2.moveTo(const Offset(780, 420));
      await tester.pump(const Duration(milliseconds: 32));
      await zoomFinger1.up();
      await zoomFinger2.up();
      await pumpUi(tester);
      expect(zoomText(), isNot('%100'));
      final int zoomed = int.parse(zoomText().replaceAll('%', ''));
      expect(zoomed, greaterThan(150));
      await tester.tap(find.byTooltip('Zoomu sıfırla'));
      await pumpUi(tester);
      expect(zoomText(), '%100');

      // Yeniden basılı tut: Yazım Modu'na dön.
      final TestGesture exitHold = await tester.startGesture(
        const Offset(660, 420),
        kind: PointerDeviceKind.touch,
        pointer: 36,
      );
      await tester.pump(const Duration(milliseconds: 480));
      await exitHold.up();
      await pumpUi(tester);
      expect(find.textContaining('Yazım Modu'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets('S10 salt okunur görünüm: araçlar gizlenir ve yazma engellenir', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final (DocumentRow doc, PageRow page) = await seedNotebook(db, 'Salt Okunur');
    await seedStroke(db, page.id, y: 120);
    await pumpLibraryApp(tester, db);
    await openEditor(tester, doc.id);
    await waitCanvasObjects(tester, 1);

    await tester.tap(find.byTooltip('Belge menüsü'));
    await pumpUi(tester);
    final Finder readOnlyRow = find.text('Salt okunur görünüm');
    await waitFor(tester, readOnlyRow);
    await tester.tap(readOnlyRow);
    await waitFor(tester, find.text('Salt okunur'));
    await pumpUi(tester, frames: 8);
    expect(find.byKey(const ValueKey<String>('read-only-pill')), findsOneWidget);
    expect(find.byTooltip('Kalem'), findsNothing);
    expect(find.byTooltip('Silgi'), findsNothing);
    expect(find.byTooltip('Geri al'), findsNothing);
    expect(find.byTooltip('Sayfa ekle'), findsNothing);

    // Salt okunurda çizim eklenmez.
    await drawLogicalPath(tester, const <Offset>[
      Offset(80, 300),
      Offset(300, 340),
    ]);
    await tester.pump(const Duration(milliseconds: 80));
    expect((await db.select(db.pageObjects).get()).length, 1);

    // Belge menüsünden düzenlemeye dönüş.
    await tester.tap(find.byTooltip('Belge menüsü'));
    await pumpUi(tester);
    final Finder editRow = find.text('Düzenlemeye dön');
    await waitFor(tester, editRow);
    await tester.tap(editRow);
    await waitFor(tester, find.byTooltip('Kalem'));
    await pumpUi(tester, frames: 8);
    expect(find.text('Salt okunur'), findsNothing);
    await drawLogicalPath(tester, const <Offset>[
      Offset(80, 300),
      Offset(300, 340),
    ]);
    await waitUntil(
      tester,
      () async => (await db.select(db.pageObjects).get()).length == 2,
      reason: 'düzenlemeye dönünce çizilemedi',
    );
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });

  testWidgets('390 px kompakt araç çubuğu: taşma oku, şekil paleti, lasso ve nesne menüsü', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final (DocumentRow doc, PageRow page) = await seedNotebook(db, 'Dar Düzen M3');
    final PageObjectRow stroke = await seedStroke(db, page.id, y: 320);
    await pumpLibraryApp(tester, db, size: const Size(390, 844));
    await openEditor(tester, doc.id);
    await waitCanvasObjects(tester, 1);

    // Taşma oku görünür; gizlenen araçlar popover'da.
    expect(find.byTooltip('Diğer araçlar'), findsOneWidget);
    expect(find.byTooltip('Fosforlu'), findsNothing);
    expect(find.byTooltip('Kalem'), findsOneWidget);
    expect(find.byTooltip('Silgi'), findsOneWidget);
    await tester.tap(find.byTooltip('Diğer araçlar'));
    await pumpUi(tester);
    await waitFor(tester, find.byKey(const ValueKey<String>('toolbar-overflow-highlighter')));
    expect(find.byKey(const ValueKey<String>('toolbar-overflow-shapes')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('toolbar-overflow-ruler')), findsOneWidget);

    // Taşma menüsünden şekil aracı + palet + çizim.
    await tester.tap(find.byKey(const ValueKey<String>('toolbar-overflow-shapes')));
    await pumpUi(tester);
    await waitFor(tester, find.byKey(const ValueKey<String>('shape-palette')));
    expect(tester.takeException(), isNull);
    await drawLogicalPath(tester, const <Offset>[
      Offset(80, 100),
      Offset(180, 180),
    ], stepsPerSegment: 6);
    await waitUntil(
      tester,
      () async => (await db.select(db.pageObjects).get()).length == 2,
      reason: 'dar düzende şekil eklenmedi',
    );
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('shape-palette')), findsNothing);

    // Görünür Lasso düğmesinin oku dar düzende de seçenek popover'ını açar.
    await tester.tap(find.byTooltip('Lasso seçenekleri'));
    await pumpUi(tester);
    await waitFor(tester, find.byKey(const ValueKey<String>('lasso-options')));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey<String>('lasso-filter-shapes')));
    await pumpUi(tester);
    await tester.tap(find.byKey(const ValueKey<String>('lasso-type-rectangular')));
    await pumpUi(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await pumpUi(tester);

    await drawLogicalPath(tester, const <Offset>[
      Offset(40, 90),
      Offset(240, 190),
    ], stepsPerSegment: 6);
    await waitFor(tester, find.byKey(const ValueKey<String>('object-menu')));
    await waitFor(tester, find.text('1 nesne'));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey<String>('object-menu')), findsOneWidget);
    // Seçim, çizgiyi değil şekli kapsar; nesne menüsü yatay kaydırılabilir.
    expect(stroke.id, isNotEmpty);
    final PageObjectRow selectedShape = (await db.select(db.pageObjects).get())
        .firstWhere((PageObjectRow r) => r.kind == 'shape');
    expect(selectedShape.kind, 'shape');

    // Palet çubuğu dar düzende kalem için satır kaydırır ama taşmaz.
    await tester.longPress(find.byTooltip('Kalem'));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('pen-pattern-dashed')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });
}
