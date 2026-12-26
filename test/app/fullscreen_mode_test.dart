import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/features/editor/editor_screen.dart';
import 'package:x_notebook/features/editor/editor_toolbar.dart';
import 'package:x_notebook/features/editor/zoom_controls.dart';

import '../support/app_pump.dart';

const ValueKey<String> _railKey = ValueKey<String>('editor-rail');
const ValueKey<String> _triggerKey = ValueKey<String>('quick-wheel-trigger');
const ValueKey<String> _hubKey = ValueKey<String>('quick-wheel-hub');
const ValueKey<String> _tabBarKey = ValueKey<String>('document-tab-bar');
const ValueKey<String> _exitKey = ValueKey<String>('fullscreen-exit-button');
const ValueKey<String> _enterKey = ValueKey<String>('editor-fullscreen-button');

Finder _editorTabBar() => find.descendant(
  of: find.byType(EditorScreen),
  matching: find.byKey(_tabBarKey),
);

Future<DocumentRow> _seedNotebook(AppDatabase db, String title) async {
  final DocumentRepository docs = DocumentRepository(
    db,
    clock: () => testNowMs,
  );
  return docs.createNotebook(CreateNotebookInput(title: title));
}

Future<void> _openEditor(
  WidgetTester tester,
  AppDatabase db,
  DocumentRow doc, {
  Size size = const Size(1440, 900),
}) async {
  await pumpLibraryApp(tester, db, size: size);
  await tester.tap(find.byKey(ValueKey<String>('doc-card-${doc.id}')));
  await pumpUntil(
    tester,
    () async => find.byKey(_railKey).evaluate().isNotEmpty,
    reason: 'editör açılmadı',
  );
  await pumpUi(tester);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets(
    'Tam Ekran düğmesi üst çubuk, sekme çubuğu ve sağ çubuğu ~180 ms slide+fade ile kaldırır; çıkış geri getirir',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final DocumentRow doc = await _seedNotebook(db, 'Odak Defteri');
      await _openEditor(tester, db, doc);

      expect(find.text('Tam Ekran'), findsOneWidget);
      expect(find.byTooltip('Tam Ekran'), findsOneWidget);
      expect(find.byKey(_enterKey), findsOneWidget);
      expect(_editorTabBar(), findsOneWidget);
      expect(find.byType(EditorToolbar), findsOneWidget);
      expect(find.byKey(_railKey), findsOneWidget);
      expect(find.byKey(_exitKey), findsNothing);
      final double toolbarTopBefore = tester
          .getTopLeft(find.byType(EditorToolbar))
          .dy;
      final double railLeftBefore = tester.getTopLeft(find.byKey(_railKey)).dx;

      await tester.tap(find.byKey(_enterKey));
      await tester.pump();
      // ~180 ms animasyonun ortasında iki çubuk da hâlâ ağaçta ve yolda.
      await tester.pump(const Duration(milliseconds: 90));
      expect(find.byType(EditorToolbar), findsOneWidget);
      expect(find.byKey(_railKey), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(EditorToolbar)).dy,
        lessThan(toolbarTopBefore),
      );
      expect(
        tester.getTopLeft(find.byKey(_railKey)).dx,
        greaterThan(railLeftBefore),
      );
      expect(find.byKey(_exitKey), findsOneWidget);
      expect(find.byKey(_triggerKey), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byType(EditorToolbar), findsNothing);
      expect(_editorTabBar(), findsNothing);
      expect(find.byKey(_railKey), findsNothing);
      expect(find.text('Tam Ekran'), findsNothing);
      expect(find.byType(ZoomControls), findsNothing);
      expect(find.byKey(_exitKey), findsOneWidget);
      expect(find.text('Tam Ekrandan Çık'), findsOneWidget);
      expect(find.byTooltip('Tam Ekrandan Çık'), findsOneWidget);
      expect(find.byKey(_triggerKey), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('ink-canvas')), findsWidgets);

      // Çıkış düğmesi küçük, yarı saydam ve ekranın sağ üst köşesinde.
      final Rect exitRect = tester.getRect(find.byKey(_exitKey));
      expect(exitRect.right, lessThanOrEqualTo(1440));
      expect(exitRect.top, lessThan(80));
      expect(exitRect.height, lessThanOrEqualTo(40));

      // Tam ekranda teker tetikleyicisi çalışır.
      await tester.tap(find.byKey(_triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 340));
      await pumpUi(tester, frames: 4);
      expect(find.byKey(_hubKey), findsOneWidget);
      await tester.tap(find.byKey(_triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 340));
      await pumpUi(tester, frames: 4);
      expect(find.byKey(_hubKey), findsNothing);

      // Çıkış: üst ve sağ çubuklar geri gelir, çıkış düğmesi kalkar.
      await tester.tap(find.byKey(_exitKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(find.byType(EditorToolbar), findsOneWidget);
      expect(find.byKey(_railKey), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(EditorToolbar), findsOneWidget);
      expect(_editorTabBar(), findsOneWidget);
      expect(find.byKey(_railKey), findsOneWidget);
      expect(find.byKey(_exitKey), findsNothing);
      expect(find.text('Tam Ekran'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets(
    '390 px dar düzende Tam Ekran düğmesi taşmaz; tam ekranda yalnızca kâğıt, tetikleyici ve çıkış kalır',
    (WidgetTester tester) async {
      final AppDatabase db = newTestDatabase();
      final DocumentRow doc = await _seedNotebook(db, 'Dar Tam Ekran');
      await _openEditor(tester, db, doc, size: const Size(390, 844));

      // Dar düzende düğme ikon-only'dir; ipucu/anlamsal etiket korunur.
      expect(find.byTooltip('Tam Ekran'), findsOneWidget);
      expect(find.byKey(_enterKey), findsOneWidget);
      expect(find.byTooltip('Diğer araçlar'), findsOneWidget);
      expect(find.byTooltip('Kalem'), findsOneWidget);
      expect(find.byTooltip('Silgi'), findsOneWidget);
      expect(find.byTooltip('Lasso'), findsOneWidget);
      final Rect enterRect = tester.getRect(find.byKey(_enterKey));
      expect(enterRect.right, lessThanOrEqualTo(390));
      expect(enterRect.left, greaterThanOrEqualTo(0));

      await tester.tap(find.byKey(_enterKey));
      await tester.pumpAndSettle();
      expect(find.byType(EditorToolbar), findsNothing);
      expect(find.byKey(_railKey), findsNothing);
      expect(_editorTabBar(), findsNothing);
      expect(find.byKey(_exitKey), findsOneWidget);
      expect(find.byKey(_triggerKey), findsOneWidget);

      final Rect exitRect = tester.getRect(find.byKey(_exitKey));
      expect(exitRect.left, greaterThanOrEqualTo(0));
      expect(exitRect.right, lessThanOrEqualTo(390));
      expect(exitRect.top, greaterThanOrEqualTo(0));

      // Teker dar düzende de açılır ve seçim yapar.
      await tester.tap(find.byKey(_triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 340));
      await pumpUi(tester, frames: 4);
      expect(find.byKey(_hubKey), findsOneWidget);
      final Rect hubRect = tester.getRect(find.byKey(_hubKey));
      expect(hubRect.left, greaterThanOrEqualTo(0));
      expect(hubRect.right, lessThanOrEqualTo(390));

      // Teker açıkken boş alana (çıkış düğmesinin olduğu noktaya) dokunmak
      // önce tekeri kapatır; tam ekrandan çıkmaz.
      await tester.tapAt(tester.getCenter(find.byKey(_exitKey)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 340));
      await pumpUi(tester, frames: 4);
      expect(find.byKey(_hubKey), findsNothing);
      expect(find.byKey(_exitKey), findsOneWidget);

      await tester.tap(find.byKey(_exitKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_railKey), findsOneWidget);
      expect(_editorTabBar(), findsOneWidget);
      expect(find.byTooltip('Tam Ekran'), findsOneWidget);
      expect(find.byTooltip('Diğer araçlar'), findsOneWidget);
      expect(find.byTooltip('Silgi'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await disposeLibraryApp(tester, db);
    },
  );

  testWidgets('Tam ekranda Escape tuşu normal görünüme döndürür', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = newTestDatabase();
    final DocumentRow doc = await _seedNotebook(db, 'Escape Defteri');
    await _openEditor(tester, db, doc);

    await tester.tap(find.byKey(_enterKey));
    await tester.pumpAndSettle();
    expect(find.byType(EditorToolbar), findsNothing);
    expect(find.byKey(_railKey), findsNothing);
    expect(find.byKey(_exitKey), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(EditorToolbar), findsOneWidget);
    expect(_editorTabBar(), findsOneWidget);
    expect(find.byKey(_railKey), findsOneWidget);
    expect(find.byKey(_exitKey), findsNothing);
    expect(tester.takeException(), isNull);
    await disposeLibraryApp(tester, db);
  });
}
