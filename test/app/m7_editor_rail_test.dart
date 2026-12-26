import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/widgets/app_popover_arrow.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/ink/pen_engine.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/editor_preferences.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/page_geometry.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/page_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';
import 'package:x_notebook/features/editor/editor_providers.dart';
import 'package:x_notebook/data/models/object_ops.dart';
import 'package:x_notebook/features/editor/editor_state.dart';
import 'package:x_notebook/features/editor/ink_palette.dart';
import 'package:x_notebook/features/editor/pen_preview.dart';

import '../support/app_pump.dart';

void expectWidthSamples(WidgetTester tester) {
  final samples = find.byKey(const ValueKey<String>('rail-width-sample'));
  expect(samples, findsNWidgets(3));
  for (int i = 0; i < 3; i++) {
    expect(tester.getSize(samples.at(i)).height, 2.0 * (i + 1));
  }
}

void expectRailArrow(WidgetTester tester, String button) {
  final arrow = find.descendant(
    of: find.byKey(const ValueKey<String>('rail-card-scale')),
    matching: find.byType(AppPopoverArrow),
  );
  expect(
    tester.getCenter(arrow).dy,
    closeTo(tester.getCenter(find.byKey(ValueKey<String>(button))).dy, 1),
  );
}

Future<PageRow> seedTwoPageNotebook(AppDatabase db, String title) async {
  final DocumentRepository docs = DocumentRepository(db, clock: () => testNowMs);
  final PageRepository pages = PageRepository(db, clock: () => testNowMs);
  final DocumentRow doc = await docs.createNotebook(
    CreateNotebookInput(title: title),
  );
  final PageRow first = (await pages.getPages(doc.id)).single;
  await pages.insertPage(doc.id, anchor: PageAnchor.append);
  return first;
}

Future<void> openEditorFromCard(WidgetTester tester, String docId) async {
  await tester.tap(find.byKey(ValueKey<String>('doc-card-$docId')));
  await waitFor(
    tester,
    find.byKey(const ValueKey<String>('editor-rail')),
    reason: 'editör açılmadı',
  );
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
  await tester.pump(const Duration(milliseconds: 200));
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

EditorController controllerFor(WidgetTester tester, String pageId) {
  final BuildContext context = tester.element(
    find.byKey(const ValueKey<String>('editor-rail')),
  );
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  return container.read(
    editorControllerProvider(EditorArgs(pageId: pageId)).notifier,
  );
}

Offset logicalToScreen(WidgetTester tester, Offset logical) {
  final Rect rect = tester.getRect(
    find.byKey(const ValueKey<String>('ink-canvas')).first,
  );
  return Offset(
    rect.left + logical.dx / kA4WidthPt * rect.width,
    rect.top + logical.dy / kA4HeightPt * rect.height,
  );
}

Future<void> drawStylus(
  WidgetTester tester,
  Offset fromLogical,
  Offset toLogical, {
  int steps = 10,
}) async {
  final Offset start = logicalToScreen(tester, fromLogical);
  final Offset end = logicalToScreen(tester, toLogical);
  final TestGesture gesture = await tester.startGesture(
    start,
    kind: PointerDeviceKind.stylus,
  );
  for (int i = 1; i <= steps; i++) {
    await gesture.moveTo(Offset.lerp(start, end, i / steps)!);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await pumpUi(tester);
}

Future<PageObjectRow> seedStroke(
  AppDatabase db,
  String pageId, {
  required double y,
  required String tool,
  double from = 60,
  double to = 220,
}) {
  final Float32List ink = encodeInkPoints(<InkPoint>[
    for (int i = 0; i <= 16; i++)
      InkPoint(
        x: from + (to - from) * i / 16,
        y: y,
        pressure: 0.8,
        tMs: i * 16.0,
      ),
  ]);
  final int color = tool == 'highlighter'
      ? InkPalette.highlighterDefaultColor
      : (tool == 'tape' ? InkPalette.tapeDefaultColor : InkPalette.defaultColor);
  final double width = tool == 'highlighter'
      ? InkPalette.highlighterDefaultWidth
      : (tool == 'tape' ? InkPalette.tapeDefaultWidth : 4.0);
  return ObjectRepository(db, clock: () => testNowMs).addStroke(
    pageId,
    ink,
    StrokeStyle(
      tool: tool,
      color: color,
      width: width,
      opacity: tool == 'highlighter'
          ? InkPalette.highlighterOpacity
          : (tool == 'tape' ? InkPalette.tapeOpacity : 1.0),
    ),
  );
}

PenPreviewPainter previewPainter(WidgetTester tester) {
  final CustomPaint paint = tester.widget<CustomPaint>(
    find.byKey(const ValueKey<String>('pen-preview-curve')),
  );
  return paint.painter! as PenPreviewPainter;
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'S10/S11 kalem modu: iki katlı çubuk, geri al hapı, sayfa göstergesi, dikey çubuk ve kalem kartı',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Kalem Modu');
      final DocumentRow doc = (await db.select(db.documents).get()).single;
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, doc.id);

      // Yerleşim: iki katlı üst çubuk, sol üst geri al hapı, sol alt sayfa.
      expect(find.byKey(const ValueKey<String>('document-tab-bar')), findsWidgets);
      expect(find.byTooltip('Geri al'), findsOneWidget);
      expect(find.byTooltip('İleri al'), findsOneWidget);
      final Finder indicator = find.byKey(const ValueKey<String>('page-indicator'));
      expect(indicator, findsOneWidget);
      expect(
        find.descendant(of: indicator, matching: find.text('1 / 2')),
        findsOneWidget,
      );

      // Sağ dikey kalem çubuğu: 5 alt araç, 3 kalınlık, 3 hızlı renk + özel.
      expect(find.byKey(const ValueKey<String>('editor-pen-rail')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('editor-eraser-rail')), findsNothing);
      for (final String tip in <String>[
        'Kalem',
        'Kurşun kalem',
        'Vurgulayıcı',
        'Bant',
        'Şekil',
        'Kalınlık: İnce',
        'Kalınlık: Orta',
        'Kalınlık: Kalın',
        'Renk: Siyah',
        'Renk: Kırmızı',
        'Renk: Beyaz',
        'Özel renk seç',
      ]) {
        expect(find.byTooltip(tip), findsOneWidget, reason: 'ipucu yok: $tip');
      }
      expect(find.byKey(const ValueKey<String>('rail-custom-color')), findsOneWidget);

      final EditorController controller = controllerFor(tester, page.id);
      expect(controller.state.tool, EditorTool.pen);
      expect(controller.state.penType, PenType.brush);
      expect(controller.state.pressureSensitivity, 0.5);
      expect(controller.state.penStabilization, 0.0);

      // Aktif kaleme basılı tut → sola açılan kart.
      await tester.longPress(find.byTooltip('Kalem'));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('pen-options-card')), findsOneWidget);
      expectRailArrow(tester, 'rail-pen-tool-pen');
      expectWidthSamples(tester);
      expect(find.text('Fırça Uçlu Kalem'), findsWidgets);
      expect(find.text('Dolma Kalem'), findsOneWidget);
      expect(find.text('Tükenmez Kalem'), findsOneWidget);
      expect(find.text('BASINÇ DUYARLILIĞI'), findsOneWidget);
      expect(find.text('ÇİZGİ STABİLİZASYONU'), findsOneWidget);
      expect(find.text('AYARLAR'), findsOneWidget);
      expect(find.text('Çiz ve tut'), findsOneWidget);
      expect(find.text('Kalem hareketleri'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pen-preview-curve')), findsOneWidget);
      expect(previewPainter(tester).penType, PenType.brush);

      // Üç uç türü + canlı önizleme eğrisi.
      await tester.tap(find.byKey(const ValueKey<String>('pen-type-fountain')));
      await pumpUi(tester);
      expect(controller.state.penType, PenType.fountain);
      expect(previewPainter(tester).penType, PenType.fountain);
      expect(find.text('Dolma Kalem'), findsWidgets);
      expect(find.byKey(const ValueKey<String>('pen-sharpness-slider')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('pen-pressure-slider')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('pen-type-ballpoint')));
      await pumpUi(tester);
      expect(controller.state.penType, PenType.ballpoint);
      expect(previewPainter(tester).penType, PenType.ballpoint);
      expect(find.byKey(const ValueKey<String>('pen-sharpness-slider')), findsNothing);
      expect(find.byKey(const ValueKey<String>('pen-pressure-slider')), findsNothing);
      expect(find.byKey(const ValueKey<String>('pen-stabilization-slider')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('pen-type-fountain')));
      await pumpUi(tester);

      // Basınç duyarlılığı, uç keskinliği ve stabilizasyon kaydırıcıları.
      final double pressureBefore = controller.state.pressureSensitivity;
      await tester.drag(
        find.byKey(const ValueKey<String>('pen-pressure-slider')),
        const Offset(90, 0),
      );
      await pumpUi(tester);
      expect(controller.state.pressureSensitivity, greaterThan(pressureBefore));
      expect(previewPainter(tester).sensitivity, controller.state.pressureSensitivity);
      final double sharpnessBefore = controller.state.tipSharpness;
      await tester.drag(
        find.byKey(const ValueKey<String>('pen-sharpness-slider')),
        const Offset(60, 0),
      );
      await pumpUi(tester);
      expect(controller.state.tipSharpness, greaterThan(sharpnessBefore));
      await tester.drag(
        find.byKey(const ValueKey<String>('pen-stabilization-slider')),
        const Offset(110, 0),
      );
      await pumpUi(tester);
      expect(controller.state.penStabilization, greaterThan(0));

      // Çiz ve tut anahtarı + kalem hareketleri satırı.
      expect(controller.state.shapeRecognition, isTrue);
      await tester.tap(find.byKey(const ValueKey<String>('pen-draw-hold-row')));
      await pumpUi(tester);
      expect(controller.state.shapeRecognition, isFalse);
      await tester.tap(find.byKey(const ValueKey<String>('pen-draw-hold-row')));
      await pumpUi(tester);
      expect(controller.state.shapeRecognition, isTrue);
      await tester.tap(find.byKey(const ValueKey<String>('pen-movements-row')));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('pen-movements-dialog')), findsOneWidget);
      await tester.tap(find.text('Kapat'));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('pen-movements-dialog')), findsNothing);

      // Çizgi deseni anahtarı (eski palet uyumluluğu).
      await tester.tap(find.byKey(const ValueKey<String>('pen-pattern-dashed')));
      await pumpUi(tester);
      expect(controller.state.penPattern, 'dashed');
      expect(previewPainter(tester).dashed, isTrue);
      await tester.tap(find.byKey(const ValueKey<String>('pen-pattern-solid')));
      await pumpUi(tester);

      // Çubuktaki kalınlık ve hızlı renkler.
      await tester.tap(find.byTooltip('Kalınlık: Kalın'));
      await pumpUi(tester);
      expect(controller.state.penWidth, 7.0);
      await tester.tap(find.byTooltip('Renk: Kırmızı'));
      await pumpUi(tester);
      expect(controller.state.penColor, 0xFFB3261E);

      // Özel renk seçici.
      await tester.tap(find.byKey(const ValueKey<String>('rail-custom-color')));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('custom-color-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('custom-color-preset-9')));
      await pumpUi(tester);
      await tester.tap(find.byKey(const ValueKey<String>('custom-color-apply')));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('custom-color-dialog')), findsNothing);
      expect(controller.state.penColor, 0xFF2563A6);

      // Vurgulayıcıya geç: hızlı renkler ve ipucu değişir.
      await tester.tap(find.byTooltip('Fosforlu'));
      await pumpUi(tester);
      expect(controller.state.tool, EditorTool.highlighter);
      expectWidthSamples(tester);
      expect(find.byKey(const ValueKey<String>('pen-options-card')), findsNothing);
      expect(find.byTooltip('Fosforlu rengi: Sarı'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('rail-quick-color-1')));
      await pumpUi(tester);
      expect(controller.state.highlighterColor, 0xFFB9F18C);

      // Kurşun kalem ve bant: gerçek çizim kaydı kendi araç kimlikleriyle.
      await tester.tap(find.byTooltip('Kurşun kalem'));
      await pumpUi(tester);
      expect(controller.state.tool, EditorTool.pencil);
      await drawStylus(tester, const Offset(80, 420), const Offset(240, 430));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).any(
          (PageObjectRow r) => parseStrokeStyle(r.props).tool == 'pencil',
        ),
        reason: 'kurşun kalem çizgisi kaydedilmedi',
      );
      final PageObjectRow pencilRow = (await db.select(db.pageObjects).get())
          .firstWhere((PageObjectRow r) => parseStrokeStyle(r.props).tool == 'pencil');
      expect(pencilRow.kind, 'stroke');

      await tester.tap(find.byTooltip('Bant'));
      await pumpUi(tester);
      expect(controller.state.tool, EditorTool.tape);
      expectWidthSamples(tester);
      await drawStylus(tester, const Offset(80, 480), const Offset(240, 490));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).any(
          (PageObjectRow r) => parseStrokeStyle(r.props).tool == 'tape',
        ),
        reason: 'bant çizgisi kaydedilmedi',
      );
      final StrokeStyle tapeStyle = parseStrokeStyle(
        (await db.select(db.pageObjects).get())
            .firstWhere((PageObjectRow r) => parseStrokeStyle(r.props).tool == 'tape')
            .props,
      );
      expect(tapeStyle.opacity, lessThan(1));
      expect(tapeStyle.width, InkPalette.tapeWidths[1].width);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'S11 silgi modu: Standart/Darbe kartı, filtreler, otomatik seçim, temizle ve boyutlar',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final PageRow page = await seedTwoPageNotebook(db, 'Silgi Modu');
      final DocumentRow doc = (await db.select(db.documents).get()).single;
      await seedStroke(db, page.id, y: 100, tool: 'pen');
      await seedStroke(db, page.id, y: 160, tool: 'pencil');
      await seedStroke(db, page.id, y: 220, tool: 'highlighter');
      await seedStroke(db, page.id, y: 280, tool: 'tape');
      await pumpLibraryApp(tester, db, size: const Size(1440, 900));
      await openEditorFromCard(tester, doc.id);
      await pumpUi(tester, frames: 6);
      expect((await db.select(db.pageObjects).get()).length, 4);

      await tester.tap(find.byTooltip('Silgi'));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('eraser-panel-card')), findsNothing);
      await tester.tap(find.byTooltip('Silgi'));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('eraser-panel-card')), findsNothing);
      await tester.longPress(find.byTooltip('Silgi'));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('editor-eraser-rail')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('editor-pen-rail')), findsNothing);
      expect(find.byKey(const ValueKey<String>('eraser-panel-card')), findsOneWidget);

      // Kart: modlar + gelişmiş ayarlar.
      expect(find.text('Standart Silgi'), findsOneWidget);
      expect(find.text('Darbe Silgisi'), findsOneWidget);
      expect(find.text('Hassas'), findsOneWidget);
      expect(find.text('Standart'), findsOneWidget);
      expect(find.text('Tüm çizgi'), findsOneWidget);
      expect(find.text('Gelişmiş Ayarlar'), findsOneWidget);
      expect(find.text('SİLGİ FİLTRESİ'), findsOneWidget);
      for (final String label in <String>[
        'Kalem',
        'Kurşun kalem',
        'Vurgulayıcı',
        'Bant',
        'Seçimi otomatik kaldır',
        'Sayfayı Temizle',
      ]) {
        expect(find.text(label), findsOneWidget, reason: 'silgi metni yok: $label');
      }
      for (final String key in kEraserFilterKeys) {
        expect(find.byKey(ValueKey<String>('eraser-filter-$key')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey<String>('eraser-auto-deselect')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('eraser-clear-page')), findsOneWidget);
      expect(find.byTooltip('Silgi modu'), findsOneWidget);
      expect(find.byTooltip('Gelişmiş Ayarlar'), findsOneWidget);
      for (int i = 0; i < 3; i++) {
        expect(find.byKey(ValueKey<String>('rail-eraser-size-$i')), findsOneWidget);
      }

      final EditorController controller = controllerFor(tester, page.id);
      expect(controller.state.tool, EditorTool.eraser);
      expect(controller.state.eraserMode, EraserMode.precision);

      // Mod seçimleri.
      await tester.tap(find.byKey(const ValueKey<String>('eraser-mode-standard')));
      await pumpUi(tester);
      expect(controller.state.eraserMode, EraserMode.standard);
      await tester.tap(find.byKey(const ValueKey<String>('eraser-mode-dab')));
      await pumpUi(tester);
      expect(controller.state.eraserMode, EraserMode.dab);
      await tester.tap(find.byKey(const ValueKey<String>('eraser-mode-stroke')));
      await pumpUi(tester);
      expect(controller.state.eraserMode, EraserMode.stroke);
      expect(
        (await SettingsRepository(db, clock: () => testNowMs).get()).toolStyles,
        contains('"mode":"stroke"'),
      );

      // Boyut ve otomatik seçim kaldırma.
      await tester.tap(find.byKey(const ValueKey<String>('rail-eraser-size-2')));
      await pumpUi(tester);
      expect(controller.state.eraserScale, InkPalette.eraserScales[2]);
      await tester.tap(find.byKey(const ValueKey<String>('eraser-auto-deselect')));
      await pumpUi(tester);
      expect(controller.state.eraserAutoDeselect, isTrue);
      await tester.tap(find.byKey(const ValueKey<String>('eraser-auto-deselect')));
      await pumpUi(tester);
      expect(controller.state.eraserAutoDeselect, isFalse);

      // Vurgulayıcı filtresi kapalıyken silgi onu korur; diğer üçünü kaldırır.
      await tester.tap(find.byKey(const ValueKey<String>('eraser-filter-highlighter')));
      await pumpUi(tester);
      expect(controller.state.eraserFilter.contains('highlighter'), isFalse);
      await drawStylus(
        tester,
        const Offset(140, 70),
        const Offset(140, 310),
        steps: 16,
      );
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'silgi filtreleri uygulanmadı',
      );
      final PageObjectRow remaining = (await db.select(db.pageObjects).get()).single;
      expect(parseStrokeStyle(remaining.props).tool, 'highlighter');

      // Sayfayı Temizle + geri al.
      await tester.tap(find.byKey(const ValueKey<String>('eraser-clear-page')));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).isEmpty,
        reason: 'sayfa temizlenmedi',
      );
      expect(find.text('Sayfa temizlendi.'), findsOneWidget);
      await tester.tap(find.byTooltip('Geri al'));
      await waitUntil(
        tester,
        () async => (await db.select(db.pageObjects).get()).length == 1,
        reason: 'sayfa temizleme geri alınamadı',
      );

      // Gelişmiş Ayarlar / Silgi modu görünüm geçişleri ve kapanma.
      await tester.tap(find.byTooltip('Gelişmiş Ayarlar'));
      await pumpUi(tester);
      expectRailArrow(tester, 'rail-eraser-advanced');
      expect(find.byKey(const ValueKey<String>('eraser-mode-standard')), findsNothing);
      expect(find.byKey(const ValueKey<String>('eraser-filter-pen')), findsOneWidget);
      await tester.longPress(find.byTooltip('Silgi modu'));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('eraser-mode-standard')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('eraser-filter-pen')), findsNothing);
      await tester.longPress(find.byTooltip('Silgi modu'));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('eraser-panel-card')), findsNothing);
      await tester.tap(find.byTooltip('Gelişmiş Ayarlar'));
      await pumpUi(tester);
      expect(find.byKey(const ValueKey<String>('eraser-filter-pen')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('eraser-mode-standard')), findsNothing);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );
}
