import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/ink/pen_engine.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/editor_preferences.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';
import 'package:x_notebook/data/models/object_ops.dart';
import 'package:x_notebook/features/editor/editor_state.dart';

import '../support/test_database.dart';

Future<void> waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 4),
  String reason = 'koşul sağlanmadı',
}) async {
  final Stopwatch watch = Stopwatch()..start();
  while (!condition()) {
    if (watch.elapsed > timeout) fail('Zaman aşımı: $reason');
    await Future<void>.delayed(const Duration(milliseconds: 4));
  }
}

Future<void> waitForAsync(
  Future<bool> Function() condition, {
  Duration timeout = const Duration(seconds: 4),
  String reason = 'koşul sağlanmadı',
}) async {
  final Stopwatch watch = Stopwatch()..start();
  while (!await condition()) {
    if (watch.elapsed > timeout) fail('Zaman aşımı: $reason');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

Float32List horizontalInk(
  double y, {
  double from = 20,
  double to = 180,
  double step = 10,
}) {
  return encodeInkPoints(<InkPoint>[
    for (int i = 0; from + i * step <= to; i++)
      InkPoint(x: from + i * step, y: y, pressure: 0.8, tMs: i * 16.0),
  ]);
}

void main() {
  late AppDatabase db;
  late DocumentRepository docs;
  late ObjectRepository objects;
  late SettingsRepository settings;
  late int fakeNow;

  int tick() {
    fakeNow += 10;
    return fakeNow;
  }

  setUp(() {
    fakeNow = DateTime.utc(2026, 12, 24, 11).millisecondsSinceEpoch;
    db = createMemoryDatabase();
    docs = DocumentRepository(db, clock: tick);
    objects = ObjectRepository(db, clock: tick);
    settings = SettingsRepository(db, clock: tick);
  });

  tearDown(() async {
    await db.close();
  });

  Future<PageRow> newPage(String title) async {
    await docs.createNotebook(CreateNotebookInput(title: title));
    return (await db.select(db.pages).get()).single;
  }

  Future<EditorController> makeController(String pageId) async {
    final EditorController controller = EditorController(
      objectRepo: objects,
      pageId: pageId,
      clock: tick,
      settingsRepo: settings,
    );
    await waitFor(() => !controller.state.isLoading, reason: 'editör yüklenmedi');
    return controller;
  }

  test('kalem ucu, basınç ve stabilizasyon kaydedilir, çizime ve geri yüklemeye yansır', () async {
    final PageRow page = await newPage('Kalem Uçları');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);

    expect(c.state.penType, PenType.brush);
    expect(c.state.pressureSensitivity, 0.5);
    expect(c.state.penStabilization, 0.0);

    c.setPenType(PenType.fountain);
    c.setPressureSensitivity(0.8);
    c.setPenStabilization(0.4);
    c.setPenWidth(7);
    await c.commitStroke(horizontalInk(100));
    await waitFor(() => c.state.objects.length == 1, reason: 'kalem çizgisi eklenmedi');

    final StrokeStyle style = parseStrokeStyle(c.state.objects.single.props);
    expect(style.tool, 'pen');
    expect(style.penType, 'fountain');
    expect(style.pressureSensitivity, closeTo(0.8, 0.0001));
    expect(style.stabilization, closeTo(0.4, 0.0001));
    expect(style.width, 7);

    await waitForAsync(() async {
      final Map<String, dynamic> styles = parseToolStyles(
        (await settings.get()).toolStyles,
      );
      final Map<String, dynamic>? pen = toolStyleMap(styles['pen']);
      return pen != null &&
          pen['pen_type'] == 'fountain' &&
          (pen['pressure_sensitivity'] as num).toDouble() == 0.8 &&
          (pen['stabilization'] as num).toDouble() == 0.4;
    }, reason: 'kalem tercihleri kaydedilmedi');

    final EditorController c2 = await makeController(page.id);
    addTearDown(c2.dispose);
    await waitFor(
      () =>
          c2.state.penType == PenType.fountain &&
          c2.state.pressureSensitivity == 0.8 &&
          c2.state.penStabilization == 0.4,
      reason: 'kalem tercihleri geri yüklenmedi',
    );

    // Sınır dışı değerler 0..1 aralığına kırpılır.
    c2.setPressureSensitivity(4.2);
    c2.setPenStabilization(-1);
    expect(c2.state.pressureSensitivity, 1.0);
    expect(c2.state.penStabilization, 0.0);
  });

  test('kurşun kalem ve bant ayrı araç olarak kaydedilir; silgi filtreleri korur', () async {
    final PageRow page = await newPage('Filtreler');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);

    c.setTool(EditorTool.pen);
    await c.commitStroke(horizontalInk(50));
    c.setTool(EditorTool.pencil);
    await c.commitStroke(horizontalInk(100));
    c.setTool(EditorTool.tape);
    await c.commitStroke(horizontalInk(150));
    await waitFor(() => c.state.objects.length == 3, reason: 'üç çizgi eklenmedi');

    final List<StrokeStyle> styles = c.state.objects
        .map((PageObjectRow o) => parseStrokeStyle(o.props))
        .toList();
    expect(styles.map((StrokeStyle s) => s.tool).toSet(), <String>{
      'pen',
      'pencil',
      'tape',
    });
    expect(styles.firstWhere((StrokeStyle s) => s.tool == 'tape').opacity, lessThan(1));

    c.setTool(EditorTool.eraser);
    c.setEraserMode(EraserMode.stroke);
    c.setEraserFilter('pencil', false);
    c.setEraserFilter('tape', false);
    // Kalem, kurşun kalem ve bandın üçünü de kesen dikey silgi yolu.
    await c.eraseAlong(const <Offset>[Offset(100, 20), Offset(100, 180)], 8);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(c.state.objects.length, 2, reason: 'yalnız kalem silinmeli');
    expect(
      c.state.objects
          .map((PageObjectRow o) => parseStrokeStyle(o.props).tool)
          .toSet(),
      <String>{'pencil', 'tape'},
    );

    // Kurşun kalem filtresi açılınca yalnız o silinir; bant kapalı olduğu için kalır.
    c.setEraserFilter('pencil', true);
    await c.eraseAlong(const <Offset>[Offset(100, 20), Offset(100, 180)], 8);
    await waitFor(() => c.state.objects.length == 1, reason: 'kurşun kalem silinmedi');
    expect(parseStrokeStyle(c.state.objects.single.props).tool, 'tape');

    // Darbe silgisi + bant filtresi açık → bant şeridi tamamen kalkar.
    c.setEraserFilter('tape', true);
    c.setEraserMode(EraserMode.dab);
    await c.eraseAlong(const <Offset>[Offset(30, 120), Offset(30, 180)], 8);
    await waitFor(() => c.state.objects.isEmpty, reason: 'bant silinmedi');
  });

  test('silgi boyutu çarpanı silme genişliğini değiştirir; darbe silgisi tüm çizgiyi kaldırır', () async {
    final PageRow page = await newPage('Silgi Boyutu');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);

    Float32List shortStroke() => encodeInkPoints(const <InkPoint>[
      InkPoint(x: 90, y: 50, pressure: 0.5, tMs: 0),
      InkPoint(x: 100, y: 50, pressure: 0.5, tMs: 16),
      InkPoint(x: 110, y: 50, pressure: 0.5, tMs: 32),
    ]);
    await c.commitStroke(shortStroke());
    await waitFor(() => c.state.objects.length == 1);

    c.setTool(EditorTool.eraser);
    c.setEraserMode(EraserMode.precision);
    c.setEraserScale(0.6);
    await c.eraseAlong(const <Offset>[Offset(100, 20), Offset(100, 80)], 8);
    await waitFor(() => c.state.objects.length == 2, reason: 'küçük silgi parçalamadı');

    await c.undo();
    await waitFor(() => c.state.objects.length == 1);
    c.setEraserScale(1.6);
    await c.eraseAlong(const <Offset>[Offset(100, 20), Offset(100, 80)], 8);
    await waitFor(() => c.state.objects.isEmpty, reason: 'büyük silgi tüm noktaları silmedi');

    await waitForAsync(() async {
      final Map<String, dynamic> styles = parseToolStyles(
        (await settings.get()).toolStyles,
      );
      final Map<String, dynamic>? eraser = toolStyleMap(styles['eraser']);
      return eraser != null && (eraser['size'] as num).toDouble() == 1.6;
    }, reason: 'silgi boyutu kaydedilmedi');

    // Darbe silgisi: çizginin yalnız ucuna dokunmak tüm çizgiyi kaldırır.
    await c.undo();
    await waitFor(() => c.state.objects.length == 1);
    c.setTool(EditorTool.pen);
    await c.commitStroke(horizontalInk(300));
    await waitFor(() => c.state.objects.length == 2);
    c.setTool(EditorTool.eraser);
    c.setEraserMode(EraserMode.dab);
    await c.eraseAlong(const <Offset>[Offset(25, 280), Offset(25, 320)], 8);
    await waitFor(() => c.state.objects.length == 1, reason: 'darbe silgisi çizgiyi kaldırmadı');
  });

  test('seçimi otomatik kaldır, silgi tercihleri ve sayfayı temizle (geri alınabilir)', () async {
    final PageRow page = await newPage('Otomatik Seçim');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);

    await c.commitStroke(horizontalInk(50, to: 120));
    await c.commitStroke(horizontalInk(200, to: 120));
    await waitFor(() => c.state.objects.length == 2);
    final String firstId = c.state.objects.first.id;

    c.setTool(EditorTool.lasso);
    c.selectAtPoint(const Offset(60, 50));
    expect(c.state.selectedIds, <String>{firstId});

    // Silgiye geçerken seçim korunur.
    c.setTool(EditorTool.eraser);
    expect(c.state.selectedIds, <String>{firstId});

    // Otomatik kaldır kapalıyken uzakta silmek seçimi bozmaz.
    await c.eraseAlong(const <Offset>[Offset(400, 400), Offset(410, 400)], 8);
    expect(c.state.selectedIds, <String>{firstId});

    // Otomatik kaldır açılırken mevcut seçim hemen kaldırılır.
    c.setEraserAutoDeselect(true);
    expect(c.state.selectedIds, isEmpty);

    // Seçim yeniden oluşturulup silgiye geçilince silme anında da kaldırılır.
    c.setTool(EditorTool.lasso);
    c.selectAtPoint(const Offset(60, 50));
    expect(c.state.selectedIds, <String>{firstId});
    c.setTool(EditorTool.eraser);
    expect(c.state.selectedIds, <String>{firstId});
    await c.eraseAlong(const <Offset>[Offset(400, 400), Offset(410, 400)], 8);
    expect(c.state.selectedIds, isEmpty);
    expect(c.state.objects.length, 2);

    await waitForAsync(() async {
      final Map<String, dynamic> styles = parseToolStyles(
        (await settings.get()).toolStyles,
      );
      final Map<String, dynamic>? eraser = toolStyleMap(styles['eraser']);
      return eraser != null && eraser['auto_deselect'] == true;
    }, reason: 'otomatik kaldır tercihi kaydedilmedi');

    await c.clearPage();
    await waitFor(() => c.state.objects.isEmpty, reason: 'sayfa temizlenmedi');
    await c.undo();
    await waitFor(() => c.state.objects.length == 2, reason: 'temizleme geri alınamadı');
  });
}
