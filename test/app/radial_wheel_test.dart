import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/ink/pen_engine.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_content.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/page_repository.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';
import 'package:x_notebook/features/editor/editor_providers.dart';
import 'package:x_notebook/features/editor/editor_state.dart';
import 'package:x_notebook/features/editor/ink_palette.dart';
import 'package:x_notebook/features/editor/radial_wheel/radial_tip_painter.dart';

import '../support/app_pump.dart';

const ValueKey<String> _triggerKey = ValueKey<String>('quick-wheel-trigger');
const ValueKey<String> _hubKey = ValueKey<String>('quick-wheel-hub');
const ValueKey<String> _barrierKey = ValueKey<String>('quick-wheel-barrier');

Finder _byKey(String key) => find.byKey(ValueKey<String>(key));

Future<DocumentRow> _seedNotebook(AppDatabase db, String title) async {
  final DocumentRepository docs = DocumentRepository(
    db,
    clock: () => testNowMs,
  );
  final DocumentRow doc = await docs.createNotebook(
    CreateNotebookInput(title: title),
  );
  return doc;
}

Future<PageRow> _activePage(AppDatabase db, String docId) async {
  final PageRepository pages = PageRepository(db, clock: () => testNowMs);
  return (await pages.getPages(docId)).first;
}

Future<void> _openEditor(
  WidgetTester tester,
  AppDatabase db,
  DocumentRow doc,
) async {
  await pumpLibraryApp(tester, db);
  await tester.tap(find.byKey(ValueKey<String>('doc-card-${doc.id}')));
  await pumpUntil(
    tester,
    () async =>
        find.byKey(const ValueKey<String>('editor-rail')).evaluate().isNotEmpty,
    reason: 'editör açılmadı',
  );
  await pumpUi(tester);
}

EditorController _controllerFor(WidgetTester tester, String pageId) {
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

/// Tetikleyiciye dokunup 280 ms açılış animasyonunu tamamlar.
Future<void> _tapTrigger(WidgetTester tester) async {
  await tester.tap(find.byKey(_triggerKey));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 340));
  await pumpUi(tester, frames: 4);
}

/// Teker içindeki/panel içindeki bir öğeye dokunup kısa animasyonları geçer.
Future<void> _tapKey(WidgetTester tester, String key) async {
  final Finder finder = _byKey(key);
  expect(finder, findsOneWidget, reason: 'öğe bulunamadı: $key');
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  await pumpUi(tester, frames: 3);
}

Future<void> _settleClose(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 340));
  await pumpUi(tester, frames: 4);
}

Float32List _horizontalInk(double y) {
  final List<InkPoint> points = <InkPoint>[];
  for (int i = 0; i <= 8; i++) {
    points.add(InkPoint(x: 20.0 + i * 20, y: y, pressure: 0.8, tMs: i * 16.0));
  }
  return encodeInkPoints(points);
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'tetikleyici sağ altta, çubukla çakışmaz; açınca teker + altı düğme + merkez önizleme, boş alan kapatır',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final DocumentRow doc = await _seedNotebook(db, 'Teker Aç Kapa');
      await _openEditor(tester, db, doc);

      expect(find.byKey(_triggerKey), findsOneWidget);
      expect(find.byKey(_hubKey), findsNothing);
      expect(find.byKey(_barrierKey), findsNothing);
      expect(find.byTooltip('Geri al'), findsOneWidget);

      final Rect triggerRect = tester.getRect(find.byKey(_triggerKey));
      final Rect railRect = tester.getRect(
        find.byKey(const ValueKey<String>('editor-rail')),
      );
      expect(triggerRect.overlaps(railRect), isFalse);

      await _tapTrigger(tester);

      expect(find.byKey(_hubKey), findsOneWidget);
      expect(find.byKey(_barrierKey), findsOneWidget);
      for (final String key in <String>[
        'quick-wheel-undo',
        'quick-wheel-redo',
        'quick-wheel-width',
        'quick-wheel-color',
        'quick-wheel-presets',
        'quick-wheel-pen-eraser',
      ]) {
        expect(_byKey(key), findsOneWidget, reason: 'düğme yok: $key');
      }
      expect(
        find.byKey(const ValueKey<String>('radial-tip-paint')),
        findsOneWidget,
      );
      final RadialTipPreviewPainter painter =
          tester
                  .widget<CustomPaint>(
                    find.byKey(const ValueKey<String>('radial-tip-paint')),
                  )
                  .painter!
              as RadialTipPreviewPainter;
      expect(painter.kind, RadialTipKind.brush);

      // Boş tuval alanına dokunmak tekeri kapatır.
      final Rect barrier = tester.getRect(find.byKey(_barrierKey));
      await tester.tapAt(barrier.topLeft + const Offset(18, 18));
      await _settleClose(tester);
      expect(find.byKey(_hubKey), findsNothing);
      expect(find.byKey(_triggerKey), findsOneWidget);

      // Tetikleyiciye yeniden dokunmak da aç/kapa yapar.
      await _tapTrigger(tester);
      expect(find.byKey(_hubKey), findsOneWidget);
      await _tapTrigger(tester);
      await _settleClose(tester);
      expect(find.byKey(_hubKey), findsNothing);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'hızlı kalınlık, renk ve favori önayar panelleri seçimi anında duruma yazar',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final DocumentRow doc = await _seedNotebook(db, 'Teker Panelleri');
      await _openEditor(tester, db, doc);
      final PageRow page = await _activePage(db, doc.id);
      final EditorController controller = _controllerFor(tester, page.id);

      await _tapTrigger(tester);

      // Kalınlık paneli → Kalın (7.0).
      await _tapKey(tester, 'quick-wheel-width');
      expect(_byKey('quick-wheel-width-panel'), findsOneWidget);
      await _tapKey(tester, 'quick-width-option-2');
      expect(controller.state.penWidth, 7.0);
      expect(_byKey('quick-wheel-width-panel'), findsNothing);
      expect(find.byKey(_hubKey), findsOneWidget);
      expect(
        tester
            .widget<CustomPaint>(
              find.byKey(const ValueKey<String>('radial-tip-paint')),
            )
            .painter,
        isA<RadialTipPreviewPainter>().having(
          (RadialTipPreviewPainter p) => p.width,
          'width',
          7.0,
        ),
      );
      expect(
        find.byKey(const ValueKey<String>('rail-width-2-pen-7.0-true')),
        findsOneWidget,
      );

      // Renk paneli → Kırmızı.
      await _tapKey(tester, 'quick-wheel-color');
      expect(_byKey('quick-wheel-color-panel'), findsOneWidget);
      expect(_byKey('quick-color-custom'), findsOneWidget);
      await _tapKey(tester, 'quick-color-option-2');
      expect(controller.state.penColor, InkPalette.colors[2].argb);
      expect(_byKey('quick-wheel-color-panel'), findsNothing);
      expect(
        tester
            .widget<CustomPaint>(
              find.byKey(const ValueKey<String>('radial-tip-paint')),
            )
            .painter,
        isA<RadialTipPreviewPainter>().having(
          (RadialTipPreviewPainter p) => p.color,
          'color',
          Color(InkPalette.colors[2].argb),
        ),
      );
      expect(
        find.byKey(
          ValueKey<String>(
            'rail-quick-color-1-pen-${InkPalette.colors[2].argb}-true',
          ),
        ),
        findsOneWidget,
      );

      // Özel renk seçici açılır, hazır renk uygulanınca panel kapanır.
      await _tapKey(tester, 'quick-wheel-color');
      await _tapKey(tester, 'quick-color-custom');
      await tester.pump(const Duration(milliseconds: 240));
      await pumpUi(tester, frames: 4);
      expect(
        find.byKey(const ValueKey<String>('custom-color-dialog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('quick-wheel-color-panel')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('color-picker-custom-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('color-picker-hex')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey<String>('color-picker-back')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('custom-color-preset-0')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey<String>('custom-color-apply')),
      );
      await tester.pumpAndSettle();
      expect(controller.state.penColor, 0xFF1B1B1B);
      expect(
        find.byKey(const ValueKey<String>('custom-color-dialog')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('quick-wheel-color-panel')),
        findsNothing,
      );
      expect(find.byKey(_hubKey), findsOneWidget);

      // Önayar paneli → Dolma Kalem; merkez önizleme uç türünü değiştirir.
      await _tapKey(tester, 'quick-wheel-presets');
      expect(_byKey('quick-wheel-presets-panel'), findsOneWidget);
      expect(find.text('4 kayıtlı'), findsOneWidget);
      await _tapKey(tester, 'quick-preset-fountain-classic');
      expect(controller.state.tool, EditorTool.pen);
      expect(controller.state.penType, PenType.fountain);
      expect(controller.state.penColor, 0xFF1B1B1B);
      expect(controller.state.penWidth, 4.0);
      expect(_byKey('quick-wheel-presets-panel'), findsNothing);
      final RadialTipPreviewPainter painter =
          tester
                  .widget<CustomPaint>(
                    find.byKey(const ValueKey<String>('radial-tip-paint')),
                  )
                  .painter!
              as RadialTipPreviewPainter;
      expect(painter.kind, RadialTipKind.fountain);

      // Mevcut kalemi kaydet → 5 kayıtlı, isim çakışması numaralanır.
      await _tapKey(tester, 'quick-wheel-presets');
      await _tapKey(tester, 'quick-preset-save');
      expect(find.text('5 kayıtlı'), findsOneWidget);
      expect(find.text('Dolma Kalem 2'), findsOneWidget);
      expect(find.byKey(_hubKey), findsOneWidget);

      // SnackBar zamanlayıcısını boşalt.
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'kalem↔silgi geçişi ve geri al/ileri al tekerden yapılır; dikey çubuk senkron kalır',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final DocumentRow doc = await _seedNotebook(db, 'Teker Araç ve Geri Al');
      await _openEditor(tester, db, doc);
      final PageRow page = await _activePage(db, doc.id);
      final EditorController controller = _controllerFor(tester, page.id);

      await controller.commitStroke(_horizontalInk(80));
      await pumpUntil(
        tester,
        () async => controller.state.objects.length == 1,
        reason: 'çizgi eklenmedi',
      );
      await pumpUi(tester);

      await _tapTrigger(tester);

      // Kalem → Silgi.
      await _tapKey(tester, 'quick-wheel-pen-eraser');
      expect(controller.state.tool, EditorTool.eraser);
      expect(
        find.byKey(const ValueKey<String>('editor-eraser-rail')),
        findsOneWidget,
      );
      expect(find.byTooltip('Kaleme geç'), findsOneWidget);

      // Silgi → Kalem.
      await _tapKey(tester, 'quick-wheel-pen-eraser');
      expect(controller.state.tool, EditorTool.pen);
      expect(
        find.byKey(const ValueKey<String>('editor-pen-rail')),
        findsOneWidget,
      );
      expect(find.byTooltip('Silgiye geç'), findsOneWidget);

      // Geri al → nesneler boşalır, teker açık kalır.
      await _tapKey(tester, 'quick-wheel-undo');
      await pumpUntil(
        tester,
        () async => controller.state.objects.isEmpty,
        reason: 'geri alınmadı',
      );
      await pumpUi(tester);
      expect(controller.state.canRedo, isTrue);
      expect(find.byKey(_hubKey), findsOneWidget);

      // İleri al → çizgi geri gelir.
      await _tapKey(tester, 'quick-wheel-redo');
      await pumpUntil(
        tester,
        () async => controller.state.objects.length == 1,
        reason: 'ileri alınmadı',
      );
      await pumpUi(tester);
      expect(controller.state.canUndo, isTrue);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'aktif araç vurgulayıcı ve yapışkan not olunca teker seçenekleri ve önizleme uyum sağlar',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final DocumentRow doc = await _seedNotebook(db, 'Teker Araç Türleri');
      await _openEditor(tester, db, doc);
      final PageRow page = await _activePage(db, doc.id);
      final EditorController controller = _controllerFor(tester, page.id);

      controller.setTool(EditorTool.highlighter);
      await pumpUi(tester);
      await _tapTrigger(tester);

      RadialTipPreviewPainter painter() =>
          tester
                  .widget<CustomPaint>(
                    find.byKey(const ValueKey<String>('radial-tip-paint')),
                  )
                  .painter!
              as RadialTipPreviewPainter;
      expect(painter().kind, RadialTipKind.highlighter);
      expect(painter().width, InkPalette.highlighterDefaultWidth);

      await _tapKey(tester, 'quick-wheel-width');
      expect(_byKey('quick-width-option-2'), findsOneWidget);
      expect(_byKey('quick-width-option-3'), findsNothing);
      await _tapKey(tester, 'quick-width-option-2');
      expect(controller.state.highlighterWidth, 28.0);
      expect(painter().width, 28.0);

      await _tapKey(tester, 'quick-wheel-color');
      expect(_byKey('quick-color-option-6'), findsOneWidget);
      expect(_byKey('quick-color-custom'), findsOneWidget);
      await _tapKey(tester, 'quick-color-option-6');
      expect(
        controller.state.highlighterColor,
        InkPalette.highlighterQuickColors[1].argb,
      );
      expect(painter().color, Color(InkPalette.highlighterQuickColors[1].argb));
      expect(painter().kind, RadialTipKind.highlighter);

      // Yapışkan not paleti yalnızca hazır renkleri sunar; seçim anahtarı yazar.
      controller.setTool(EditorTool.sticky);
      await pumpUi(tester);
      await _tapKey(tester, 'quick-wheel-color');
      expect(_byKey('quick-wheel-color-panel'), findsOneWidget);
      expect(_byKey('quick-color-custom'), findsNothing);
      await _tapKey(tester, 'quick-color-option-0');
      expect(controller.state.stickyColorKey, kStickyColorOptions[0].key);
      expect(_byKey('quick-wheel-color-panel'), findsNothing);
      expect(find.byKey(_hubKey), findsOneWidget);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    'teker merkezden ve arka plandan sürüklenir; tetikleyici kenarda taşınır; sayfa menüsünden gizlenir',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final DocumentRow doc = await _seedNotebook(db, 'Teker Sürükle');
      await _openEditor(tester, db, doc);

      await _tapTrigger(tester);
      final Rect hubBefore = tester.getRect(find.byKey(_hubKey));

      await tester.drag(
        find.byKey(_hubKey),
        const Offset(-160, -90),
        touchSlopX: 0,
        touchSlopY: 0,
      );
      await pumpUi(tester, frames: 4);
      final Rect hubAfter = tester.getRect(find.byKey(_hubKey));
      expect(hubAfter.center.dx, lessThan(hubBefore.center.dx - 140));
      expect(hubAfter.center.dy, lessThan(hubBefore.center.dy - 70));

      // Arka plan diskinden (üst ara boşluk) sürükleme de taşır.
      await tester.dragFrom(
        hubAfter.center + const Offset(0, -100),
        const Offset(56, 34),
        touchSlopX: 0,
        touchSlopY: 0,
      );
      await pumpUi(tester, frames: 4);
      final Rect hubAfterBg = tester.getRect(find.byKey(_hubKey));
      expect(hubAfterBg.center.dx, greaterThan(hubAfter.center.dx + 40));
      expect(hubAfterBg.center.dy, greaterThan(hubAfter.center.dy + 20));

      // Tetikleyiciye dokunarak kapat, sonra kenar boyunca yukarı sürükle.
      await tester.tap(find.byKey(_triggerKey));
      await _settleClose(tester);
      expect(find.byKey(_hubKey), findsNothing);

      final Rect triggerBefore = tester.getRect(find.byKey(_triggerKey));
      await tester.drag(
        find.byKey(_triggerKey),
        const Offset(0, -220),
        touchSlopX: 0,
        touchSlopY: 0,
      );
      await pumpUi(tester, frames: 4);
      final Rect triggerAfter = tester.getRect(find.byKey(_triggerKey));
      expect(triggerAfter.top, lessThan(triggerBefore.top - 180));
      expect(triggerAfter.left, closeTo(triggerBefore.left, 0.5));

      // Taşınan tetikleyiciden aç; boş alana dokununca kapanır.
      await _tapTrigger(tester);
      expect(find.byKey(_hubKey), findsOneWidget);
      final Rect barrier = tester.getRect(find.byKey(_barrierKey));
      await tester.tapAt(barrier.topLeft + const Offset(18, 18));
      await _settleClose(tester);
      expect(find.byKey(_hubKey), findsNothing);

      // "Daha fazla" menüsünden gizle/göster.
      await tester.tap(find.byTooltip('Sayfa seçenekleri'));
      await pumpUi(tester, frames: 6);
      await pumpUntil(
        tester,
        () async => find
            .byKey(const ValueKey<String>('page-menu-goto'))
            .evaluate()
            .isNotEmpty,
        reason: 'sayfa menüsü açılmadı',
      );
      final Finder row = find.byKey(
        const ValueKey<String>('page-menu-quick-wheel'),
      );
      await tester.ensureVisible(row);
      await pumpUi(tester, frames: 3);
      expect(find.text('Hızlı Araç Tekerini Gizle'), findsOneWidget);
      await tester.tap(row);
      await pumpUi(tester, frames: 4);
      expect(find.text('Hızlı Araç Tekerini Göster'), findsOneWidget);
      expect(find.byKey(_triggerKey), findsNothing);

      await tester.tap(row);
      await pumpUi(tester, frames: 4);
      expect(find.text('Hızlı Araç Tekerini Gizle'), findsOneWidget);
      expect(find.byKey(_triggerKey), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await pumpUi(tester, frames: 6);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    '390 px dar düzende teker ve paneller ekran içinde kalır, seçim uygulanır',
    (WidgetTester tester) async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final AppDatabase db = newTestDatabase();
      final DocumentRepository docs = DocumentRepository(
        db,
        clock: () => testNowMs,
      );
      final DocumentRow doc = await docs.createNotebook(
        const CreateNotebookInput(title: 'Dar Teker'),
      );
      final PageRow page = (await _activePage(db, doc.id));
      await pumpLibraryApp(tester, db, size: const Size(390, 844));
      await tester.tap(find.byKey(ValueKey<String>('doc-card-${doc.id}')));
      await pumpUntil(
        tester,
        () async => find
            .byKey(const ValueKey<String>('editor-rail'))
            .evaluate()
            .isNotEmpty,
        reason: 'dar düzende editör açılmadı',
      );
      await pumpUi(tester);
      final EditorController controller = _controllerFor(tester, page.id);

      await _tapTrigger(tester);
      expect(find.byKey(_hubKey), findsOneWidget);
      final Rect hubRect = tester.getRect(find.byKey(_hubKey));
      expect(hubRect.left, greaterThanOrEqualTo(0));
      expect(hubRect.right, lessThanOrEqualTo(390));
      expect(hubRect.top, greaterThanOrEqualTo(0));
      expect(hubRect.bottom, lessThanOrEqualTo(844));
      for (final String key in <String>[
        'quick-wheel-undo',
        'quick-wheel-redo',
        'quick-wheel-width',
        'quick-wheel-color',
        'quick-wheel-presets',
        'quick-wheel-pen-eraser',
      ]) {
        final Rect rect = tester.getRect(_byKey(key));
        expect(rect.left, greaterThanOrEqualTo(0), reason: '$key sol taşma');
        expect(rect.right, lessThanOrEqualTo(390), reason: '$key sağ taşma');
        expect(rect.top, greaterThanOrEqualTo(0), reason: '$key üst taşma');
        expect(rect.bottom, lessThanOrEqualTo(844), reason: '$key alt taşma');
      }

      await _tapKey(tester, 'quick-wheel-color');
      final Rect panelRect = tester.getRect(_byKey('quick-wheel-color-panel'));
      expect(panelRect.left, greaterThanOrEqualTo(0));
      expect(panelRect.right, lessThanOrEqualTo(390));
      expect(panelRect.top, greaterThanOrEqualTo(0));
      expect(panelRect.bottom, lessThanOrEqualTo(844));

      await _tapKey(tester, 'quick-color-option-1');
      expect(controller.state.penColor, InkPalette.colors[1].argb);
      expect(_byKey('quick-wheel-color-panel'), findsNothing);

      await _tapKey(tester, 'quick-wheel-presets');
      final Rect presetsRect = tester.getRect(
        _byKey('quick-wheel-presets-panel'),
      );
      expect(presetsRect.left, greaterThanOrEqualTo(0));
      expect(presetsRect.right, lessThanOrEqualTo(390));
      expect(presetsRect.top, greaterThanOrEqualTo(0));
      expect(presetsRect.bottom, lessThanOrEqualTo(844));
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );
}
