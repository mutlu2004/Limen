import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/features/editor/edit_history.dart';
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
    if (watch.elapsed > timeout) {
      fail('Zaman aşımı: $reason');
    }
    await Future<void>.delayed(const Duration(milliseconds: 4));
  }
}

void main() {
  late AppDatabase db;
  late DocumentRepository docs;
  late ObjectRepository objects;
  late int fakeNow;

  int tick() {
    fakeNow += 10;
    return fakeNow;
  }

  setUp(() {
    fakeNow = DateTime.utc(2026, 12, 23, 10).millisecondsSinceEpoch;
    db = createMemoryDatabase();
    docs = DocumentRepository(db, clock: tick);
    objects = ObjectRepository(db, clock: tick);
  });

  tearDown(() async {
    await db.close();
  });

  Float32List horizontalInk(
    double y, {
    double from = 20,
    double to = 180,
    double step = 10,
  }) {
    final List<InkPoint> points = <InkPoint>[];
    int i = 0;
    for (double x = from; x <= to; x += step) {
      points.add(InkPoint(x: x, y: y, pressure: 0.8, tMs: i * 16.0));
      i++;
    }
    return encodeInkPoints(points);
  }

  test('kalem stili ve aracı değişir', () async {
    await docs.createNotebook(const CreateNotebookInput(title: 'Araçlar'));
    final PageRow page = (await db.select(db.pages).get()).single;
    final EditorController controller = EditorController(
      objectRepo: objects,
      pageId: page.id,
      clock: tick,
    );
    addTearDown(controller.dispose);
    await waitFor(() => !controller.state.isLoading);
    expect(controller.state.tool, EditorTool.pen);
    expect(controller.state.eraserMode, EraserMode.precision);

    controller.setTool(EditorTool.eraser);
    controller.setEraserMode(EraserMode.stroke);
    controller.setPenColor(InkPalette.colors[2].argb);
    controller.setPenWidth(InkPalette.widths[2].width);
    expect(controller.state.tool, EditorTool.eraser);
    expect(controller.state.eraserMode, EraserMode.stroke);
    expect(controller.state.penColor, InkPalette.colors[2].argb);
    expect(controller.state.penWidth, 7.0);
  });

  test('çizgi ekle → geri al → ileri al', () async {
    await docs.createNotebook(const CreateNotebookInput(title: 'Geri Al'));
    final PageRow page = (await db.select(db.pages).get()).single;
    final EditorController controller = EditorController(
      objectRepo: objects,
      pageId: page.id,
      clock: tick,
    );
    addTearDown(controller.dispose);
    await waitFor(() => !controller.state.isLoading);

    controller.setPenColor(0xFF1F3A68);
    controller.setPenWidth(7);
    final Float32List ink = horizontalInk(50);
    await controller.commitStroke(ink);
    await waitFor(
      () => controller.state.objects.length == 1,
      reason: 'çizgi eklenmedi',
    );
    expect(controller.state.canUndo, isTrue);
    expect(controller.state.canRedo, isFalse);

    final PageObjectRow saved = controller.state.objects.single;
    expect(saved.kind, 'stroke');
    expect(saved.x, 20);
    expect(saved.y, 50);
    expect(saved.width, 160);
    final Map<String, dynamic> props =
        jsonDecode(saved.props) as Map<String, dynamic>;
    expect(props['color'], 0xFF1F3A68);
    expect(props['width'], 7);
    expect(inkFromBytes(saved.ink!).length, ink.length);

    await controller.undo();
    await waitFor(
      () => controller.state.objects.isEmpty,
      reason: 'geri alınmadı',
    );
    expect(controller.state.canUndo, isFalse);
    expect(controller.state.canRedo, isTrue);

    await controller.redo();
    await waitFor(
      () => controller.state.objects.length == 1,
      reason: 'ileri alınmadı',
    );
    expect(controller.state.objects.single.id, saved.id);
    expect(controller.state.canUndo, isTrue);
    expect(controller.state.canRedo, isFalse);
  });

  test(
    'silgi tüm çizgi modu çizgiyi kaldırır, uzak hareket bir şey yapmaz',
    () async {
      await docs.createNotebook(const CreateNotebookInput(title: 'Silgi'));
      final PageRow page = (await db.select(db.pages).get()).single;
      final EditorController controller = EditorController(
        objectRepo: objects,
        pageId: page.id,
        clock: tick,
      );
      addTearDown(controller.dispose);
      await waitFor(() => !controller.state.isLoading);

      await controller.commitStroke(horizontalInk(50));
      await waitFor(() => controller.state.objects.length == 1);
      controller.setTool(EditorTool.eraser);
      controller.setEraserMode(EraserMode.stroke);

      // Uzak silgi: nesne kalır, geçmişe yeni adım eklenmez.
      await controller.eraseAlong(const <Offset>[Offset(100, 200)], 8);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(controller.state.objects.length, 1);

      await controller.eraseAlong(const <Offset>[
        Offset(100, 45),
        Offset(100, 55),
      ], 8);
      await waitFor(
        () => controller.state.objects.isEmpty,
        reason: 'çizgi silinmedi',
      );

      await controller.undo();
      await waitFor(
        () => controller.state.objects.length == 1,
        reason: 'silme geri alınmadı',
      );
    },
  );

  test(
    'hassas silgi çizgiyi iki parçaya böler; geri al/ileri al sırayı korur',
    () async {
      await docs.createNotebook(const CreateNotebookInput(title: 'Hassas'));
      final PageRow page = (await db.select(db.pages).get()).single;
      final EditorController controller = EditorController(
        objectRepo: objects,
        pageId: page.id,
        clock: tick,
      );
      addTearDown(controller.dispose);
      await waitFor(() => !controller.state.isLoading);

      final Float32List original = horizontalInk(50);
      await controller.commitStroke(original);
      await waitFor(() => controller.state.objects.length == 1);
      final String originalId = controller.state.objects.single.id;

      controller.setEraserMode(EraserMode.precision);
      await controller.eraseAlong(const <Offset>[
        Offset(100, 20),
        Offset(100, 80),
      ], 6);
      await waitFor(
        () => controller.state.objects.length == 2,
        reason: 'çizgi bölünmedi',
      );

      final List<PageObjectRow> pieces = controller.state.objects;
      expect(
        pieces.map((PageObjectRow p) => p.id),
        isNot(contains(originalId)),
      );
      expect(pieces.map((PageObjectRow p) => p.zIndex), <int>[0, 1]);
      for (final PageObjectRow piece in pieces) {
        for (final InkPoint point in decodeInkPoints(
          inkFromBytes(piece.ink!),
        )) {
          expect((point.x - 100).abs(), greaterThanOrEqualTo(5.5));
        }
      }

      await controller.undo();
      await waitFor(
        () => controller.state.objects.length == 1,
        reason: 'bölme geri alınmadı',
      );
      expect(controller.state.objects.single.id, originalId);
      expect(controller.state.objects.single.ink, inkToBytes(original));

      await controller.redo();
      await waitFor(
        () => controller.state.objects.length == 2,
        reason: 'bölme ileri alınmadı',
      );
      expect(controller.state.objects.map((PageObjectRow p) => p.zIndex), <int>[
        0,
        1,
      ]);
    },
  );

  test('EditHistory en fazla limit kadar adım saklar', () async {
    await docs.createNotebook(const CreateNotebookInput(title: 'Sınır'));
    final PageRow page = (await db.select(db.pages).get()).single;
    final EditHistory history = EditHistory(objects, limit: 2);
    for (int i = 0; i < 3; i++) {
      await history.dispatch(
        ObjectChangeCommand(
          pageId: page.id,
          before: const <PageObjectRow>[],
          after: <PageObjectRow>[
            PageObjectRow(
              id: 'stroke-$i',
              pageId: page.id,
              parentId: null,
              kind: 'stroke',
              zIndex: i,
              x: 0,
              y: 0,
              width: 10,
              height: 10,
              rotation: 0,
              mediaId: null,
              ink: inkToBytes(horizontalInk(50)),
              props: '{"tool":"pen","color":4281019673,"width":4.0,"opacity":1.0,"pattern":"solid"}',
              createdAt: i + 1,
              updatedAt: i + 1,
            ),
          ],
        ),
      );
    }
    expect(history.undoDepth, 2);
    expect(history.redoDepth, 0);
    expect((await objects.watchPageObjects(page.id).first).length, 3);
    expect(await history.undo(), isTrue);
    expect(await history.undo(), isTrue);
    expect(await history.undo(), isFalse);
    expect((await objects.watchPageObjects(page.id).first).length, 1);
    expect(history.redoDepth, 2);
  });
}
