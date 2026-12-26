import 'dart:typed_data';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/ink/shape_geometry.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/editor_preferences.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_ops.dart';
import 'package:x_notebook/data/models/shape_style.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';
import 'package:x_notebook/features/editor/editor_state.dart';
import 'package:x_notebook/features/editor/ink_palette.dart';

import '../support/test_database.dart';

Future<void> waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 3),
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
    await Future<void>.delayed(const Duration(milliseconds: 6));
  }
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

  Float32List horizontalInk(
    double y, {
    double from = 20,
    double to = 180,
    double step = 10,
  }) {
    return encodeInkPoints(<InkPoint>[
      for (int i = 0; i * step + from <= to; i++)
        InkPoint(x: from + i * step, y: y, pressure: 0.8, tMs: i * 16.0),
    ]);
  }

  test('araç stilleri tool_styles ve lasso_filter olarak kalıcıdır ve geri yüklenir', () async {
    final PageRow page = await newPage('Stiller');
    final EditorController c1 = await makeController(page.id);
    addTearDown(c1.dispose);
    expect(c1.state.penPattern, 'solid');
    expect(c1.state.lassoFilter['shapes'], isFalse);

    c1.setPenColor(0xFFB3261E);
    c1.setPenWidth(7);
    c1.setPenPattern('dashed');
    c1.setHighlighterColor(0xFF1D6B45);
    c1.setHighlighterWidth(28);
    c1.setEraserMode(EraserMode.standard);
    c1.setEraserFilter('pen', false);
    c1.setShapeKind(ShapeKind.diamond);
    c1.setShapeColor(0xFF9A4A00);
    c1.setShapeWidth(7);
    c1.setShapeDashed(true);
    c1.setShapeFill(true);
    c1.setShapeRecognition(false);
    c1.setLassoType(LassoType.rectangular);
    c1.setLassoFilter('shapes', true);
    c1.setLassoFilter('arrows', true);
    c1.setLaserMode(LaserMode.dot);
    c1.rotateRuler();
    c1.moveRuler();

    await waitForAsync(() async {
      final AppSettingsRow row = await settings.get();
      final Map<String, dynamic> styles = parseToolStyles(row.toolStyles);
      final Map<String, bool> filter = parseLassoFilter(row.lassoFilter);
      return styles.keys.toSet().containsAll(<String>{
            'pen',
            'highlighter',
            'eraser',
            'shape',
            'lasso',
            'laser',
            'ruler',
          }) &&
          filter['shapes'] == true &&
          filter['arrows'] == true &&
          (styles['eraser'] as Map<String, dynamic>)['mode'] == 'standard';
    }, reason: 'stil tercihleri yazılmadı');

    final AppSettingsRow saved = await settings.get();
    final Map<String, dynamic> savedStyles = parseToolStyles(
      saved.toolStyles,
    );
    expect((savedStyles['pen'] as Map<String, dynamic>)['pattern'], 'dashed');
    expect((savedStyles['pen'] as Map<String, dynamic>)['width'], 7.0);
    expect(
      (savedStyles['eraser'] as Map<String, dynamic>)['filter']['pen'],
      false,
    );
    expect((savedStyles['shape'] as Map<String, dynamic>)['kind'], 'diamond');
    expect((savedStyles['shape'] as Map<String, dynamic>)['recognition'], false);
    expect((savedStyles['lasso'] as Map<String, dynamic>)['type'], 'rectangular');
    expect((savedStyles['laser'] as Map<String, dynamic>)['mode'], 'dot');
    expect((savedStyles['ruler'] as Map<String, dynamic>)['angle'], 45.0);
    expect((savedStyles['ruler'] as Map<String, dynamic>)['offset'], 36.0);

    final EditorController c2 = await makeController(page.id);
    addTearDown(c2.dispose);
    await waitFor(
      () =>
          c2.state.penColor == 0xFFB3261E &&
          c2.state.penPattern == 'dashed' &&
          c2.state.shapeKind == ShapeKind.diamond &&
          c2.state.lassoFilter['shapes'] == true,
      reason: 'tercihler geri yüklenmedi',
    );
    expect(c2.state.penWidth, 7);
    expect(c2.state.highlighterColor, 0xFF1D6B45);
    expect(c2.state.highlighterWidth, 28);
    expect(c2.state.eraserMode, EraserMode.standard);
    expect(c2.state.eraserFilter.contains('pen'), isFalse);
    expect(c2.state.eraserFilter.contains('highlighter'), isTrue);
    expect(c2.state.shapeColor, 0xFF9A4A00);
    expect(c2.state.shapeWidth, 7);
    expect(c2.state.shapeDashed, isTrue);
    expect(c2.state.shapeFill, isTrue);
    expect(c2.state.shapeRecognition, isFalse);
    expect(c2.state.lassoType, LassoType.rectangular);
    expect(c2.state.lassoFilter['arrows'], isTrue);
    expect(c2.state.laserMode, LaserMode.dot);
    expect(c2.state.rulerAngle, 45);
    expect(c2.state.rulerOffset, 36);
  });

  test('fosforlu çizgi stiliyle kaydedilir; silgi modları ve filtresi çalışır', () async {
    final PageRow page = await newPage('Silgi');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);

    c.setHighlighterColor(0xFFB3261E);
    c.setHighlighterWidth(28);
    c.setTool(EditorTool.highlighter);
    await c.commitStroke(horizontalInk(100));
    await waitFor(() => c.state.objects.length == 1, reason: 'fosforlu eklenmedi');
    final StrokeStyle hlStyle = parseStrokeStyle(c.state.objects.single.props);
    expect(hlStyle.tool, 'highlighter');
    expect(hlStyle.color, 0xFFB3261E);
    expect(hlStyle.width, 28);
    expect(hlStyle.opacity, closeTo(InkPalette.highlighterOpacity, 0.001));
    expect(c.state.objects.single.kind, 'stroke');

    c.setTool(EditorTool.pen);
    c.setPenColor(0xFF1B1B1B);
    c.setPenWidth(4);
    await c.commitStroke(horizontalInk(50));
    await waitFor(() => c.state.objects.length == 2, reason: 'kalem eklenmedi');

    c.setTool(EditorTool.eraser);
    c.setEraserMode(EraserMode.stroke);
    c.setEraserFilter('pen', false);
    c.setEraserFilter('highlighter', false);
    // Filtre dışındaki iki çizgiye de silgi işlemi dokunmaz.
    await c.eraseAlong(const <Offset>[Offset(100, 95), Offset(100, 105)], 8);
    await c.eraseAlong(const <Offset>[Offset(100, 45), Offset(100, 55)], 8);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(c.state.objects.length, 2);

    // Kalem filtresi açılınca tüm çizgi modu kalemi kaldırır.
    c.setEraserFilter('pen', true);
    await c.eraseAlong(const <Offset>[Offset(100, 45), Offset(100, 55)], 8);
    await waitFor(() => c.state.objects.length == 1, reason: 'kalem silinmedi');
    expect(parseStrokeStyle(c.state.objects.single.props).tool, 'highlighter');
    await c.undo();
    await waitFor(() => c.state.objects.length == 2, reason: 'silme geri alınmadı');

    // Standart mod daha geniş siler ve böler.
    c.setEraserFilter('highlighter', true);
    c.setEraserFilter('pen', true);
    c.setEraserMode(EraserMode.standard);
    await c.eraseAlong(
      const <Offset>[Offset(100, 10), Offset(100, 70)],
      8,
    );
    await waitFor(() => c.state.objects.length == 3, reason: 'standart silgi bölmedi');
    final List<PageObjectRow> pieces = c.state.objects
        .where((PageObjectRow o) => parseStrokeStyle(o.props).tool == 'pen')
        .toList();
    expect(pieces.length, 2);
    for (final PageObjectRow piece in pieces) {
      for (final InkPoint point in decodeInkPoints(inkFromBytes(piece.ink!))) {
        expect((point.x - 100).abs(), greaterThan(16));
      }
    }
    expect(c.state.objects.any((PageObjectRow o) => parseStrokeStyle(o.props).tool == 'highlighter'), isTrue);

    // Şekiller silgiyle silinmez.
    await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(60, 300, 80, 80),
      props: <String, dynamic>{
        'shape': 'rect',
        'stroke_color': 0xFF1B1B1B,
        'stroke_width': 4.0,
      },
    );
    await waitFor(() => c.state.objects.length == 4, reason: 'şekil gelmedi');
    c.setEraserMode(EraserMode.stroke);
    await c.eraseAlong(const <Offset>[Offset(100, 330), Offset(100, 350)], 8);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(c.state.objects.length, 4);
  });

  test('şekil ekleme stili, geri al/ileri al ve hassas olmayan araç dönüşü', () async {
    final PageRow page = await newPage('Şekil');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);
    c.setPageSize(const Size(595.28, 841.89));

    c.setTool(EditorTool.shape);
    c.setShapeKind(ShapeKind.triangle);
    c.setShapeColor(0xFF1D6B45);
    c.setShapeWidth(7);
    c.setShapeDashed(true);
    c.setShapeFill(true);
    await c.commitShapeDraft(
      shapeDraftForDrag(ShapeKind.triangle, const Offset(100, 100), const Offset(200, 180)),
    );
    await waitFor(() => c.state.objects.length == 1, reason: 'şekil eklenmedi');
    final PageObjectRow shape = c.state.objects.single;
    expect(shape.kind, 'shape');
    expect(shape.x, 100);
    expect(shape.y, 100);
    expect(shape.width, 100);
    expect(shape.height, 80);
    expect(shape.ink, isNull);
    final ShapeStyle style = parseShapeStyle(shape.props);
    expect(style.shape, 'triangle');
    expect(style.strokeColor, 0xFF1D6B45);
    expect(style.strokeWidth, 7);
    expect(style.dash, isTrue);
    expect(style.fillColor, isNotNull);
    expect(c.state.tool, EditorTool.lasso, reason: 'şekil aracı lasso\'ya dönmeli');

    await c.undo();
    await waitFor(() => c.state.objects.isEmpty, reason: 'şekil geri alınmadı');
    await c.redo();
    await waitFor(() => c.state.objects.length == 1, reason: 'şekil ileri alınmadı');

    // Kalemle tanınan şekil kalem stiliyle eklenir ve kalem aktif kalır.
    c.setTool(EditorTool.pen);
    c.setPenColor(0xFF1F3A68);
    c.setPenWidth(4);
    await c.commitRecognizedShape(
      const RecognizedShape(
        kind: ShapeKind.ellipse,
        bounds: Rect.fromLTWH(300, 300, 120, 80),
      ),
    );
    await waitFor(() => c.state.objects.length == 2, reason: 'tanınan şekil eklenmedi');
    final ShapeStyle recognized = parseShapeStyle(c.state.objects.last.props);
    expect(recognized.shape, 'ellipse');
    expect(recognized.strokeColor, 0xFF1F3A68);
    expect(recognized.strokeWidth, 4);
    expect(c.state.tool, EditorTool.pen);
    await c.undo();
    await waitFor(() => c.state.objects.length == 1);

    // Lazer tek kullanımdan sonra lasso'ya döner; cetvel kalır.
    c.setTool(EditorTool.laser);
    c.completeTransientTool();
    expect(c.state.tool, EditorTool.lasso);
    c.setTool(EditorTool.shape);
    c.completeTransientTool();
    expect(c.state.tool, EditorTool.lasso);
    c.setTool(EditorTool.ruler);
    c.completeTransientTool();
    expect(c.state.tool, EditorTool.ruler);
  });

  test('lasso seçimi: serbest/dikdörtgen, 7 filtre ve tek dokunuşla seçim', () async {
    final PageRow page = await newPage('Lasso');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);
    c.setPageSize(const Size(595.28, 841.89));

    c.setTool(EditorTool.pen);
    await c.commitStroke(horizontalInk(100));
    await waitFor(() => c.state.objects.length == 1);
    final String strokeId = c.state.objects.single.id;

    c.setTool(EditorTool.shape);
    c.setShapeKind(ShapeKind.rect);
    await c.commitShapeDraft(
      shapeDraftForDrag(ShapeKind.rect, const Offset(30, 60), const Offset(130, 140)),
    );
    await waitFor(() => c.state.objects.length == 2);
    final String rectId = c.state.objects.last.id;

    c.setTool(EditorTool.shape);
    c.setShapeKind(ShapeKind.line);
    await c.commitShapeDraft(
      shapeDraftForDrag(ShapeKind.line, const Offset(300, 100), const Offset(400, 100)),
    );
    await waitFor(() => c.state.objects.length == 3);
    final String lineId = c.state.objects.last.id;

    const List<Offset> aroundStrokeAndRect = <Offset>[
      Offset(10, 40),
      Offset(200, 40),
      Offset(200, 160),
      Offset(10, 160),
    ];
    c.setLassoType(LassoType.freehand);
    c.selectInFreehand(aroundStrokeAndRect);
    expect(c.state.selectedIds, <String>{strokeId});

    c.setLassoFilter('shapes', true);
    c.selectInFreehand(aroundStrokeAndRect);
    expect(c.state.selectedIds, <String>{strokeId, rectId});

    c.setLassoFilter('arrows', true);
    c.selectInFreehand(const <Offset>[
      Offset(290, 80),
      Offset(410, 80),
      Offset(410, 120),
      Offset(290, 120),
    ]);
    expect(c.state.selectedIds, <String>{lineId});

    c.setLassoType(LassoType.rectangular);
    c.setLassoFilter('shapes', false);
    c.selectInRect(const Rect.fromLTRB(10, 40, 200, 160));
    expect(c.state.selectedIds, <String>{strokeId});

    // Hızlı seçim: en üstteki uygun nesne; filtreye uymayan atlanır.
    c.setLassoFilter('shapes', true);
    c.selectAtPoint(const Offset(100, 100));
    expect(c.state.selectedIds, <String>{rectId});
    c.setLassoFilter('shapes', false);
    c.selectAtPoint(const Offset(100, 100));
    expect(c.state.selectedIds, <String>{strokeId});
    c.selectAtPoint(const Offset(350, 100));
    expect(c.state.selectedIds, <String>{lineId});
    c.selectAtPoint(const Offset(500, 500));
    expect(c.state.selectedIds, isEmpty);

    // Salt okunur seçim yapmaz; silinen seçim geri alınınca akıştan temizlenir.
    c.selectAtPoint(const Offset(100, 100));
    expect(c.state.selectedIds, <String>{strokeId});
    c.setReadOnly(true);
    expect(c.state.selectedIds, isEmpty);
    c.selectAtPoint(const Offset(100, 100));
    expect(c.state.selectedIds, isEmpty);
    c.setReadOnly(false);

    c.setLassoFilter('shapes', true);
    c.selectAtPoint(const Offset(100, 100));
    expect(c.state.selectedIds, <String>{rectId});
    await c.deleteSelection();
    await waitFor(() => c.state.objects.length == 2, reason: 'seçim silinmedi');
    expect(c.state.selectedIds, isEmpty);
    await c.undo();
    await waitFor(() => c.state.objects.length == 3, reason: 'silme geri alınmadı');
    expect(c.state.selectedIds, isEmpty);
  });

  test('nesne menüsü: kopyala/kes/yapıştır/çoğalt/sil, sırala, boyutlandır, döndür, renklendir', () async {
    final PageRow page = await newPage('Nesne Menüsü');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);
    c.setPageSize(const Size(1000, 1000));
    c.setAlignObjects(false);

    c.setTool(EditorTool.pen);
    await c.commitStroke(horizontalInk(100, to: 220));
    await c.commitStroke(horizontalInk(200, to: 220));
    c.setTool(EditorTool.shape);
    c.setShapeKind(ShapeKind.rect);
    await c.commitShapeDraft(
      shapeDraftForDrag(ShapeKind.rect, const Offset(40, 300), const Offset(140, 380)),
    );
    await waitFor(() => c.state.objects.length == 3, reason: 'başlangıç nesneleri gelmedi');
    final List<PageObjectRow> originals = List<PageObjectRow>.of(c.state.objects);
    final String stroke1 = originals[0].id;
    final String stroke2 = originals[1].id;
    final String shapeId = originals[2].id;

    c.setLassoFilter('shapes', true);
    c.selectInRect(const Rect.fromLTRB(0, 0, 300, 500));
    expect(c.state.selectedIds, <String>{stroke1, stroke2, shapeId});

    // Kopyala + çoğalt + geri al/ileri al.
    c.copySelection();
    expect(c.state.hasClipboard, isTrue);
    expect(c.state.selectedIds.length, 3);
    await c.duplicateSelection();
    await waitFor(() => c.state.objects.length == 6, reason: 'çoğaltma eklenmedi');
    final Set<String> clonedIds = Set<String>.of(c.state.selectedIds);
    expect(clonedIds.length, 3);
    expect(clonedIds.contains(stroke1), isFalse);
    expect(clonedIds.contains(shapeId), isFalse);
    for (final PageObjectRow clone in c.state.objects.where(
      (PageObjectRow o) => clonedIds.contains(o.id),
    )) {
      final PageObjectRow source = originals.firstWhere(
        (PageObjectRow o) => o.id != clone.id && o.kind == clone.kind && (o.y - (clone.y - 12)).abs() < 0.01,
      );
      expect(clone.x, closeTo(source.x + 12, 0.001));
      expect(clone.y, closeTo(source.y + 12, 0.001));
      expect(clone.zIndex, greaterThanOrEqualTo(3));
    }
    await c.undo();
    await waitFor(() => c.state.objects.length == 3, reason: 'çoğaltma geri alınmadı');
    expect(c.state.selectedIds, isEmpty);
    await c.redo();
    await waitFor(() => c.state.objects.length == 6, reason: 'çoğaltma ileri alınmadı');
    await c.undo();
    await waitFor(() => c.state.objects.length == 3);
    c.clearSelection();

    // Kes → pano → yapıştır → geri al.
    c.selectInRect(const Rect.fromLTRB(0, 0, 300, 500));
    await c.cutSelection();
    await waitFor(() => c.state.objects.isEmpty, reason: 'kesme silmedi');
    expect(c.state.hasClipboard, isTrue);
    expect(c.state.selectedIds, isEmpty);
    await c.pasteClipboard();
    await waitFor(() => c.state.objects.length == 3, reason: 'yapıştırma eklemedi');
    final List<PageObjectRow> pasted = List<PageObjectRow>.of(c.state.objects);
    expect(pasted.map((PageObjectRow o) => o.id), isNot(contains(stroke1)));
    expect(c.state.selectedIds, pasted.map((PageObjectRow o) => o.id).toSet());
    final PageObjectRow pastedShape = pasted.firstWhere((PageObjectRow o) => o.kind == 'shape');
    expect(pastedShape.x, closeTo(52, 0.001));
    expect(pastedShape.y, closeTo(312, 0.001));
    final PageObjectRow pastedStroke = pasted.firstWhere((PageObjectRow o) => o.kind == 'stroke');
    expect(pastedStroke.x, closeTo(32, 0.001));
    await c.undo();
    await waitFor(() => c.state.objects.isEmpty);
    await c.undo();
    await waitFor(() => c.state.objects.length == 3, reason: 'kesme geri alınmadı');
    expect(c.state.objects.map((PageObjectRow o) => o.id).toSet(), <String>{stroke1, stroke2, shapeId});

    // Katman sırası: tek nesne seçip arkaya/öne taşı.
    c.selectAtPoint(const Offset(100, 200));
    expect(c.state.selectedIds, <String>{stroke2});
    await c.arrangeSelection(ZOrderMove.back);
    await waitFor(() => c.state.objects.first.id == stroke2, reason: 'arkaya gönderilmedi');
    await c.arrangeSelection(ZOrderMove.forward);
    await waitFor(() => c.state.objects.map((PageObjectRow o) => o.id).toList().join(',') == '$stroke1,$stroke2,$shapeId');
    await c.arrangeSelection(ZOrderMove.front);
    await waitFor(() => c.state.objects.last.id == stroke2, reason: 'öne getirilmedi');
    expect(c.state.objects.map((PageObjectRow o) => o.id).toList(), <String>[stroke1, shapeId, stroke2]);
    await c.arrangeSelection(ZOrderMove.backward);
    await waitFor(() => c.state.objects.map((PageObjectRow o) => o.id).toList().join(',') == '$stroke1,$stroke2,$shapeId');
    await c.arrangeSelection(ZOrderMove.back);
    await waitFor(() => c.state.objects.first.id == stroke2);
    await c.undo();
    await waitFor(() => c.state.objects.first.id == stroke1, reason: 'sıra geri alınmadı');

    // Ölçekle: genişlikler 1.12 katına çıkar; geri alınır.
    c.selectInRect(const Rect.fromLTRB(0, 0, 300, 500));
    expect(c.state.selectedIds.length, 3);
    final Map<String, double> widthsBefore = <String, double>{
      for (final PageObjectRow o in c.state.objects)
        if (o.kind == 'shape') o.id: o.width,
    };
    final PageObjectRow beforeStroke = c.state.objects.firstWhere(
      (PageObjectRow o) => o.kind == 'stroke' && o.id == stroke2,
    );
    await c.resizeSelection(1.12);
    await waitFor(
      () {
        final PageObjectRow? s = c.state.objects.where((PageObjectRow o) => widthsBefore.containsKey(o.id)).firstOrNull;
        return s != null && (s.width - widthsBefore[s.id]! * 1.12).abs() < 0.05;
      },
      reason: 'şekil ölçeklenmedi',
    );
    final PageObjectRow afterShape = c.state.objects.firstWhere((PageObjectRow o) => widthsBefore.containsKey(o.id));
    expect(afterShape.width, closeTo(widthsBefore[afterShape.id]! * 1.12, 0.05));
    final PageObjectRow afterStroke = c.state.objects.firstWhere((PageObjectRow o) => o.id == stroke2);
    expect(afterStroke.width, closeTo(beforeStroke.width * 1.12, 0.05));
    await c.undo();
    await waitFor(
      () {
        final PageObjectRow s = c.state.objects.firstWhere((PageObjectRow o) => widthsBefore.containsKey(o.id));
        return (s.width - widthsBefore[s.id]!).abs() < 0.001;
      },
      reason: 'ölçek geri alınmadı',
    );

    // Döndür: tüm nesneler 90°; geri alınır.
    await c.rotateSelection(90);
    await waitFor(
      () => c.state.objects.length == 3 && c.state.objects.every((PageObjectRow o) => o.rotation == 90),
      reason: 'döndürülmedi',
    );
    await c.undo();
    await waitFor(
      () => c.state.objects.every((PageObjectRow o) => o.rotation == 0),
      reason: 'dönüş geri alınmadı',
    );

    // Renklendir: çizgilerde color, şekilde stroke_color.
    await c.recolorSelection(0xFF1D6B45);
    await waitFor(
      () => c.state.objects.every(
        (PageObjectRow o) =>
            (o.kind == 'shape'
                ? parseShapeStyle(o.props).strokeColor
                : parseStrokeStyle(o.props).color) ==
            0xFF1D6B45,
      ),
      reason: 'renklendirilmedi',
    );
    await c.undo();
    await waitFor(
      () => c.state.objects.every(
        (PageObjectRow o) =>
            (o.kind == 'shape'
                ? parseShapeStyle(o.props).strokeColor
                : parseStrokeStyle(o.props).color) ==
            0xFF1B1B1B,
      ),
      reason: 'renk geri alınmadı',
    );

    // Sil + geri al.
    await c.deleteSelection();
    await waitFor(() => c.state.objects.isEmpty, reason: 'seçim silinmedi');
    expect(c.state.selectedIds, isEmpty);
    await c.undo();
    await waitFor(() => c.state.objects.length == 3, reason: 'silme geri alınmadı');
  });

  test('salt okunur mod tüm yazma işlemlerini engeller; hizalama yapıştırması', () async {
    final PageRow page = await newPage('Salt Okunur');
    final EditorController c = await makeController(page.id);
    addTearDown(c.dispose);
    c.setPageSize(const Size(400, 400));
    c.setLassoFilter('shapes', true);

    c.setTool(EditorTool.shape);
    c.setShapeKind(ShapeKind.rect);
    await c.commitShapeDraft(
      shapeDraftForDrag(ShapeKind.rect, const Offset(140, 100), const Offset(200, 160)),
    );
    await waitFor(() => c.state.objects.length == 1);
    final String shapeId = c.state.objects.single.id;

    // Hizalama kapalı: sağ kenar 203.6; açık: sayfa orta çizgisi 200'e yapışır.
    c.setAlignObjects(false);
    c.selectAtPoint(const Offset(170, 130));
    expect(c.state.selectedIds, <String>{shapeId});
    await c.resizeSelection(1.12);
    await waitFor(
      () => c.state.objects.single.width > 67.0,
      reason: 'ölçeklenmedi',
    );
    final PageObjectRow unsnapped = c.state.objects.single;
    expect(unsnapped.width, closeTo(60 * 1.12, 0.05));
    expect(unsnapped.x + unsnapped.width, closeTo(203.6, 0.05));
    await c.undo();
    await waitFor(() => (c.state.objects.single.width - 60).abs() < 0.001);

    c.setAlignObjects(true);
    await c.resizeSelection(1.12);
    await waitFor(
      () => c.state.objects.single.width > 67.0,
      reason: 'hizalı ölçeklenmedi',
    );
    final PageObjectRow snapped = c.state.objects.single;
    expect(snapped.width, closeTo(60 * 1.12, 0.05));
    expect(snapped.x + snapped.width, closeTo(200.0, 0.05));
    expect(snapped.x, closeTo(200.0 - 67.2, 0.05));

    // Salt okunur: tüm yazmalar engellenir, seçim temizlenir.
    c.setReadOnly(true);
    expect(c.state.selectedIds, isEmpty);
    await c.commitStroke(horizontalInk(50));
    c.setTool(EditorTool.shape);
    await c.commitShapeDraft(
      shapeDraftForDrag(ShapeKind.rect, const Offset(10, 10), const Offset(80, 80)),
    );
    await c.commitRecognizedShape(
      const RecognizedShape(
        kind: ShapeKind.ellipse,
        bounds: Rect.fromLTWH(10, 10, 50, 50),
      ),
    );
    await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(250, 250, 20, 20),
      props: <String, dynamic>{'shape': 'rect', 'stroke_color': 0xFF1B1B1B, 'stroke_width': 4.0},
    );
    await waitFor(() => c.state.objects.length == 2, reason: 'dış nesne gelmedi');
    final List<String> idsWithExternal = c.state.objects.map((PageObjectRow o) => o.id).toList();
    c.selectInRect(const Rect.fromLTRB(0, 0, 400, 400));
    expect(c.state.selectedIds, isEmpty);
    await c.deleteSelection();
    await c.duplicateSelection();
    await c.pasteClipboard();
    await c.cutSelection();
    await c.resizeSelection(1.2);
    await c.rotateSelection(90);
    await c.recolorSelection(0xFFB3261E);
    await c.arrangeSelection(ZOrderMove.front);
    await c.undo();
    await c.redo();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(c.state.objects.map((PageObjectRow o) => o.id).toList(), idsWithExternal);
    expect(c.state.objects.every((PageObjectRow o) => o.rotation == 0), isTrue);

    c.setReadOnly(false);
    c.setTool(EditorTool.pen);
    await c.commitStroke(horizontalInk(50));
    await waitFor(() => c.state.objects.length == 3, reason: 'salt okunur kalkınca yazılamadı');
  });
}
