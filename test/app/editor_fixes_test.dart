import 'dart:math' as math;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/app.dart';
import 'package:x_notebook/app/providers.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/ink/pen_engine.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/editor_preferences.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_ops.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/design_system/primitives.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';
import 'package:x_notebook/features/editor/editor_providers.dart';
import 'package:x_notebook/features/editor/editor_state.dart';
import 'package:x_notebook/features/editor/ink_palette.dart';

import '../support/app_pump.dart';
import '../support/test_fonts.dart' hide pumpUi;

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
  await pumpUi(tester, frames: 5);
}

Future<void> waitUntil(
  WidgetTester tester,
  Future<bool> Function() condition, {
  String reason = 'koşul sağlanmadı',
}) async {
  await pumpUntil(tester, condition, reason: reason);
  await pumpUi(tester, frames: 4);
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

Future<void> openEditor(WidgetTester tester, String docId) async {
  await tester.tap(find.byKey(ValueKey<String>('doc-card-$docId')));
  await waitFor(
    tester,
    find.byKey(const ValueKey<String>('editor-rail')),
    reason: 'editör açılmadı',
  );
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

Future<PageObjectRow> seedStroke(
  AppDatabase db,
  String pageId,
  String tool,
) async {
  final points = <InkPoint>[
    for (int i = 0; i <= 10; i++)
      InkPoint(x: 60.0 + i * 12, y: 120.0, pressure: 0.8, tMs: i * 16.0),
  ];
  return ObjectRepository(db, clock: () => testNowMs).addStroke(
    pageId,
    encodeInkPoints(points),
    StrokeStyle(
      tool: tool,
      color: tool == 'tape'
          ? InkPalette.tapeDefaultColor
          : InkPalette.defaultColor,
      width: tool == 'tape' ? InkPalette.tapeDefaultWidth : 4,
      opacity: tool == 'tape' ? InkPalette.tapeOpacity : 1,
    ),
  );
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('varsayılan açılış Anasayfa kitaplıktır', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final (DocumentRow doc, PageRow page) = await seedNotebook(
      db,
      'Açılış Defteri',
    );
    await DocumentRepository(
      db,
      clock: () => testNowMs,
    ).touchOpened(doc.id, pageId: page.id);
    await loadTestFonts();
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => testNowMs),
        ],
        child: const XNotebookApp(),
      ),
    );
    await pumpUi(tester, frames: 16);
    expect(find.text('Belgeler'), findsWidgets);
    expect(find.byKey(const ValueKey<String>('ink-canvas')), findsNothing);
    await disposeLibraryApp(tester, db);
  });

  testWidgets('kalem türleri bağımsız ayarlara ve türe özel kontrollere sahiptir', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final (DocumentRow doc, PageRow page) = await seedNotebook(
      db,
      'Kalem Türleri',
    );
    await pumpLibraryApp(tester, db, size: const Size(1440, 900));
    await openEditor(tester, doc.id);
    final EditorController controller = controllerFor(tester, page.id);

    await tester.longPress(find.byTooltip('Kalem'));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('pen-options-card')), findsOneWidget);

    // Varsayılan fırça: basınç + stabilizasyon var, keskinlik yok.
    expect(find.byKey(const ValueKey<String>('pen-sharpness-slider')), findsNothing);
    expect(find.byKey(const ValueKey<String>('pen-pressure-slider')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('pen-stabilization-slider')), findsOneWidget);

    // Dolma kalem: keskinlik + basınç + stabilizasyon.
    await tester.tap(find.byKey(const ValueKey<String>('pen-type-fountain')));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('pen-sharpness-slider')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('pen-pressure-slider')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('pen-stabilization-slider')), findsOneWidget);
    expect(find.text('UÇ KESKİNLİĞİ'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey<String>('pen-sharpness-slider')),
      const Offset(80, 0),
    );
    await pumpUi(tester);
    final double fountainSharpness = controller.state.tipSharpness;
    expect(fountainSharpness, greaterThan(0.5));
    controller.setPressureSensitivity(0.9);
    controller.setPenStabilization(0.3);

    // Tükenmez kalem: yalnız stabilizasyon + Çiz ve tut.
    await tester.tap(find.byKey(const ValueKey<String>('pen-type-ballpoint')));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('pen-sharpness-slider')), findsNothing);
    expect(find.byKey(const ValueKey<String>('pen-pressure-slider')), findsNothing);
    expect(find.byKey(const ValueKey<String>('pen-stabilization-slider')), findsOneWidget);
    expect(find.text('Çiz ve tut'), findsOneWidget);
    expect(controller.state.pressureSensitivity, kDefaultPressureSensitivity);
    controller.setPenStabilization(0.6);
    controller.setPenDrawHold(false);
    expect(controller.state.penDrawHold, isFalse);

    // Fırça ayarları dolma/tükenmezden bağımsız kalır.
    await tester.tap(find.byKey(const ValueKey<String>('pen-type-brush')));
    await pumpUi(tester);
    expect(controller.state.pressureSensitivity, kDefaultPressureSensitivity);
    expect(controller.state.penStabilization, kDefaultPenStabilization);
    expect(controller.state.penDrawHold, isTrue);
    controller.setPressureSensitivity(0.2);

    await tester.tap(find.byKey(const ValueKey<String>('pen-type-fountain')));
    await pumpUi(tester);
    expect(controller.state.tipSharpness, closeTo(fountainSharpness, 0.001));
    expect(controller.state.pressureSensitivity, 0.9);
    expect(controller.state.penStabilization, 0.3);
    expect(controller.state.penDrawHold, isTrue);

    await tester.tap(find.byKey(const ValueKey<String>('pen-type-ballpoint')));
    await pumpUi(tester);
    expect(controller.state.penStabilization, 0.6);
    expect(controller.state.penDrawHold, isFalse);

    // Kalıcılık: tür ayarları ayrı ayrı geri yüklenir.
    await waitUntil(
      tester,
      () async {
        final Map<String, dynamic> styles = parseToolStyles(
          (await SettingsRepository(db).get()).toolStyles,
        );
        final Map<String, dynamic>? pen = toolStyleMap(styles['pen']);
        return pen?['types'] is Map;
      },
      reason: 'kalem türü ayarları kaydedilmedi',
    );
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });

  testWidgets('alt araç panelleri basılı tutunca açılır ve işlevleri çalışır', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final (DocumentRow doc, PageRow page) = await seedNotebook(
      db,
      'Alt Araç Panelleri',
    );
    await seedStroke(db, page.id, 'tape');
    await pumpLibraryApp(tester, db, size: const Size(1440, 900));
    await openEditor(tester, doc.id);
    final EditorController controller = controllerFor(tester, page.id);

    // Kurşun kalem: ilk tık seçer, basılı tutmak paneli açar.
    await tester.tap(find.byKey(const ValueKey<String>('rail-pen-tool-pencil')));
    await pumpUi(tester);
    expect(controller.state.tool, EditorTool.pencil);
    expect(find.byKey(const ValueKey<String>('pencil-options-card')), findsNothing);
    await tester.longPress(find.byKey(const ValueKey<String>('rail-pen-tool-pencil')));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('pencil-options-card')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('pencil-preview-curve')), findsOneWidget);
    expect(find.text('Çiz ve tut'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('pencil-draw-hold-row')));
    await pumpUi(tester);
    expect(controller.state.pencilDrawAndHold, isFalse);

    // Vurgulayıcı paneli.
    await tester.tap(find.byKey(const ValueKey<String>('rail-pen-tool-highlighter')));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('pencil-options-card')), findsNothing);
    expect(find.byKey(const ValueKey<String>('highlighter-options-card')), findsNothing);
    await tester.longPress(find.byKey(const ValueKey<String>('rail-pen-tool-highlighter')));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('highlighter-options-card')), findsOneWidget);
    expect(find.text('ÇİZGİ STABİLİZASYONU'), findsOneWidget);
    expect(find.text('Düz bir çizgi çiz'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey<String>('highlighter-stabilization-slider')),
      const Offset(90, 0),
    );
    await pumpUi(tester);
    expect(controller.state.highlighterStabilization, greaterThan(0));
    await tester.tap(find.byKey(const ValueKey<String>('highlighter-straight-line-row')));
    await pumpUi(tester);
    expect(controller.state.highlighterStraightLine, isTrue);

    // Bant paneli + tüm bantları kaldır.
    const String tapeTooltip = 'Bant';
    await tester.tap(find.byTooltip(tapeTooltip));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('highlighter-options-card')), findsNothing);
    expect(find.byKey(const ValueKey<String>('tape-options-card')), findsNothing);
    expect(
      tester.widget<AppToolButton>(find.byKey(const ValueKey<String>('toolbar-item-pen'))).selected,
      isTrue,
      reason: 'sağ çubuktan bant seçilince üstteki Kalem seçimi korunmalı',
    );
    await tester.longPress(find.byTooltip(tapeTooltip));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('tape-options-card')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('tape-preview-curve')), findsOneWidget);
    expect(find.text('Düz bant'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('tape-straight-row')));
    await pumpUi(tester);
    expect(controller.state.tapeStraight, isTrue);
    expect(find.text('Hepsini sayfadan kaldır'), findsOneWidget);
    await tester.tap(find.text('Hepsini sayfadan kaldır'));
    await waitUntil(
      tester,
      () async {
        final List<PageObjectRow> rows = await ObjectRepository(
          db,
        ).getPageObjects(page.id);
        return rows.every((PageObjectRow row) => parseStrokeStyle(row.props).tool != 'tape');
      },
      reason: 'bantlar kaldırılmadı',
    );
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });

  testWidgets('cetvel iki parmakla ve uçtan serbest döner; bağlam çubuğu otomatik gizlenir', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final (DocumentRow doc, PageRow page) = await seedNotebook(db, 'Cetvel');
    await pumpLibraryApp(tester, db, size: const Size(1440, 900));
    await openEditor(tester, doc.id);
    final EditorController controller = controllerFor(tester, page.id);

    await tester.tap(find.byTooltip('Cetvel'));
    await pumpUi(tester);
    await waitFor(tester, find.byKey(const ValueKey<String>('ruler-layer')));
    expect(find.byKey(const ValueKey<String>('ruler-context-bar')), findsNothing);

    final Finder interaction = find.byKey(
      const ValueKey<String>('ruler-interaction'),
    );
    await tester.tapAt(tester.getCenter(interaction));
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('ruler-context-bar')), findsOneWidget);

    // Boş alana (sayfaya) dokununca çubuk gizlenir.
    final Rect canvasRect = tester.getRect(
      find.byKey(const ValueKey<String>('ink-canvas')).first,
    );
    await tester.tapAt(
      Offset(
        canvasRect.left + canvasRect.width * 0.15,
        canvasRect.top + canvasRect.height * 0.15,
      ),
    );
    await pumpUi(tester);
    expect(find.byKey(const ValueKey<String>('ruler-context-bar')), findsNothing);

    // Cetvele tekrar dokunup iki parmakla serbest döndür.
    await tester.tapAt(tester.getCenter(interaction));
    await pumpUi(tester);
    final Offset center = tester.getCenter(interaction);
    final TestGesture first = await tester.startGesture(
      center + const Offset(-70, 0),
      kind: PointerDeviceKind.touch,
      pointer: 41,
    );
    final TestGesture second = await tester.startGesture(
      center + const Offset(70, 0),
      kind: PointerDeviceKind.touch,
      pointer: 42,
    );
    await tester.pump();
    const double radians = 30 * math.pi / 180;
    const double radius = 70;
    for (int i = 1; i <= 6; i++) {
      final double a = radians * i / 6;
      await first.moveTo(
        center + Offset(-math.cos(a) * radius, -math.sin(a) * radius),
      );
      await second.moveTo(
        center + Offset(math.cos(a) * radius, math.sin(a) * radius),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await first.up();
    await second.up();
    await pumpUi(tester);
    expect(controller.state.rulerAngle, closeTo(30, 3));

    // Sağ uçtan tutup 20° daha döndür.
    final Offset handle = tester.getCenter(
      find.byKey(const ValueKey<String>('ruler-handle-right')),
    );
    final Offset rulerCenter = tester.getCenter(interaction);
    final double startAngle = controller.state.rulerAngle * math.pi / 180;
    final double endAngle = startAngle + 20 * math.pi / 180;
    final Offset handleVector = handle - rulerCenter;
    final Offset rotated =
        rulerCenter +
        Offset(
          handleVector.dx * math.cos(endAngle - startAngle) -
              handleVector.dy * math.sin(endAngle - startAngle),
          handleVector.dx * math.sin(endAngle - startAngle) +
              handleVector.dy * math.cos(endAngle - startAngle),
        );
    final TestGesture drag = await tester.startGesture(
      handle,
      kind: PointerDeviceKind.touch,
      pointer: 43,
    );
    await tester.pump();
    await drag.moveTo(rotated);
    await tester.pump(const Duration(milliseconds: 16));
    await drag.up();
    await pumpUi(tester);
    expect(controller.state.rulerAngle, closeTo(50, 4));

    await waitUntil(
      tester,
      () async {
        final Map<String, dynamic> styles = parseToolStyles(
          (await SettingsRepository(db).get()).toolStyles,
        );
        final Map<String, dynamic>? ruler = toolStyleMap(styles['ruler']);
        final double? angle = doubleFromStyle(ruler?['angle']);
        return angle != null && angle > 40;
      },
      reason: 'serbest cetvel açısı kaydedilmedi',
    );
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });
}
