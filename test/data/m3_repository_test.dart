import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/editor_preferences.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/models/object_ops.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/object_repository.dart';
import 'package:x_notebook/data/repositories/settings_repository.dart';
import 'package:x_notebook/features/editor/edit_history.dart';

import '../support/test_database.dart';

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
    fakeNow = DateTime.utc(2026, 12, 24, 10).millisecondsSinceEpoch;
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

  Map<String, dynamic> shapeProps([String shape = 'rect']) => <String, dynamic>{
    'shape': shape,
    'stroke_color': 0xFF1B1B1B,
    'stroke_width': 4.0,
  };

  Float32List horizontalInk(double y) {
    return encodeInkPoints(<InkPoint>[
      for (int i = 0; i <= 8; i++)
        InkPoint(x: 20.0 + i * 10, y: y, pressure: 0.8, tMs: i * 16.0),
    ]);
  }

  test('addObject: şekil/çizgi ekler, sayfa sınırına kırpar, hataları reddeder', () async {
    final PageRow page = await newPage('Şekiller');
    final PageObjectRow first = await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(50, 60, 120, 80),
      props: shapeProps('ellipse'),
    );
    expect(first.kind, 'shape');
    expect(first.x, 50);
    expect(first.y, 60);
    expect(first.width, 120);
    expect(first.height, 80);
    expect(first.ink, isNull);
    expect(first.zIndex, 0);
    expect(jsonDecode(first.props)['shape'], 'ellipse');

    final PageObjectRow clamped = await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTRB(500, 700, 900, 1200),
      props: shapeProps(),
    );
    expect(clamped.x, 500);
    expect(clamped.y, 700);
    expect(clamped.x + clamped.width, closeTo(page.width, 0.001));
    expect(clamped.y + clamped.height, closeTo(page.height, 0.001));
    expect(clamped.zIndex, 1);

    final PageObjectRow stroke = await objects.addObject(
      pageId: page.id,
      kind: 'stroke',
      bounds: const Rect.fromLTWH(20, 20, 80, 0),
      props: <String, dynamic>{'tool': 'pen', 'color': 1, 'width': 4},
      ink: inkToBytes(horizontalInk(20)),
    );
    expect(stroke.kind, 'stroke');
    expect(stroke.ink, isNotNull);

    expect(
      () => objects.addObject(
        pageId: page.id,
        kind: 'bogus',
        bounds: Rect.zero,
        props: shapeProps(),
      ),
      throwsArgumentError,
    );
    expect(
      () => objects.addObject(
        pageId: page.id,
        kind: 'stroke',
        bounds: Rect.zero,
        props: shapeProps(),
      ),
      throwsArgumentError,
    );
    expect(
      () => objects.addObject(
        pageId: page.id,
        kind: 'image',
        bounds: Rect.zero,
        props: shapeProps(),
      ),
      throwsArgumentError,
    );
    expect(
      () => objects.addObject(
        pageId: 'yok',
        kind: 'shape',
        bounds: Rect.zero,
        props: shapeProps(),
      ),
      throwsStateError,
    );
  });

  test('updateObjects: toplu yama tek tx uygular ve updatedAt tazelenir', () async {
    final PageRow page = await newPage('Güncelle');
    final a = await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(10, 10, 20, 20),
      props: shapeProps(),
    );
    final b = await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(40, 40, 30, 30),
      props: shapeProps(),
    );
    expect(await objects.updateObjects(const <String>[], const ObjectPatch()), isEmpty);

    final List<PageObjectRow> updated = await objects.updateObjects(
      <String>[a.id, b.id],
      const ObjectPatch(
        bounds: Rect.fromLTWH(5, 6, 70, 80),
        rotation: 45,
        props: <String, dynamic>{
          'shape': 'diamond',
          'stroke_color': 255,
          'stroke_width': 7.0,
        },
      ),
    );
    expect(updated.length, 2);
    for (final PageObjectRow row in updated) {
      expect(row.x, 5);
      expect(row.y, 6);
      expect(row.width, 70);
      expect(row.height, 80);
      expect(row.rotation, 45);
      expect(jsonDecode(row.props)['shape'], 'diamond');
      expect(row.updatedAt, greaterThan(a.updatedAt));
    }
    final List<PageObjectRow> stored = await objects.getPageObjects(page.id);
    expect(stored.map((PageObjectRow r) => r.rotation).toSet(), <double>{45});
  });

  test('duplicateObjects: kaydırılmış kopyalar üretir, mürekkebi taşır', () async {
    final PageRow page = await newPage('Kopya');
    final PageObjectRow stroke = await objects.addObject(
      pageId: page.id,
      kind: 'stroke',
      bounds: const Rect.fromLTWH(20, 50, 80, 0),
      props: <String, dynamic>{'tool': 'pen', 'color': 1, 'width': 4},
      ink: inkToBytes(horizontalInk(50)),
    );
    final PageObjectRow shape = await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(50, 60, 120, 80),
      props: shapeProps(),
    );
    expect(await objects.duplicateObjects(const <String>[]), isEmpty);

    final List<PageObjectRow> clones = await objects.duplicateObjects(
      <String>[stroke.id, shape.id],
      offset: const Offset(10, 15),
    );
    expect(clones.length, 2);
    expect(clones.map((PageObjectRow c) => c.id), isNot(contains(stroke.id)));
    expect(clones.map((PageObjectRow c) => c.id), isNot(contains(shape.id)));
    expect(clones[0].kind, 'stroke');
    expect(clones[0].x, 30);
    expect(clones[0].y, 65);
    expect(clones[0].zIndex, 2);
    expect(clones[1].kind, 'shape');
    expect(clones[1].x, 60);
    expect(clones[1].y, 75);
    expect(clones[1].zIndex, 3);
    final Float32List cloneInk = inkFromBytes(clones[0].ink!);
    expect(cloneInk[0], 30);
    expect(cloneInk[1], 65);

    final List<PageObjectRow> all = await objects.getPageObjects(page.id);
    expect(all.length, 4);
    expect(all.map((PageObjectRow r) => r.id).take(2), <String>[stroke.id, shape.id]);
    final PageObjectRow original = all.first;
    expect(original.x, 20);
    expect(original.zIndex, 0);
  });

  test('reorderZ / setOrder: katman sırası yoğun z_index ile değişir', () async {
    final PageRow page = await newPage('Sıra');
    final a = await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(0, 0, 10, 10),
      props: shapeProps(),
    );
    final b = await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(20, 0, 10, 10),
      props: shapeProps(),
    );
    final c = await objects.addObject(
      pageId: page.id,
      kind: 'shape',
      bounds: const Rect.fromLTWH(40, 0, 10, 10),
      props: shapeProps(),
    );

    Future<List<String>> order() async =>
        (await objects.getPageObjects(page.id)).map((PageObjectRow r) => r.id).toList();

    expect(await order(), <String>[a.id, b.id, c.id]);

    await objects.reorderZ(<String>[b.id], ZOrderMove.forward);
    expect(await order(), <String>[a.id, c.id, b.id]);
    await objects.reorderZ(<String>[b.id], ZOrderMove.backward);
    expect(await order(), <String>[a.id, b.id, c.id]);
    await objects.reorderZ(<String>[a.id], ZOrderMove.front);
    expect(await order(), <String>[b.id, c.id, a.id]);
    await objects.reorderZ(<String>[a.id], ZOrderMove.back);
    expect(await order(), <String>[a.id, b.id, c.id]);
    await objects.reorderZ(<String>[b.id], ZOrderMove.back);
    expect(await order(), <String>[b.id, a.id, c.id]);

    await objects.setOrder(page.id, <String>[c.id, a.id]);
    expect(await order(), <String>[c.id, a.id, b.id]);
    final List<PageObjectRow> stored = await objects.getPageObjects(page.id);
    expect(stored.map((PageObjectRow r) => r.zIndex), <int>[0, 1, 2]);

    // Geri alınabilir sıra komutu.
    final EditHistory history = EditHistory(objects);
    final List<String> before = <String>[c.id, a.id, b.id];
    const List<String> afterIds = <String>[];
    final List<String> after = <String>[b.id, c.id, a.id];
    expect(afterIds, isEmpty);
    await history.dispatch(
      ObjectOrderCommand(pageId: page.id, beforeOrder: before, afterOrder: after),
    );
    expect(await order(), after);
    expect(await history.undo(), isTrue);
    expect(await order(), before);
    expect(await history.redo(), isTrue);
    expect(await order(), after);
  });

  test('saveToolStyle aracı başına birleştirir; lasso filtresi doğrulanır', () async {
    final AppSettingsRow initial = await settings.get();
    expect(initial.toolStyles, '{}');
    expect(initial.lassoFilter, contains('"handwriting":true'));

    await settings.saveToolStyle('pen', <String, dynamic>{
      'tool': 'pen',
      'color': 0xFFB3261E,
      'width': 4.0,
      'pattern': 'dashed',
    });
    await settings.saveToolStyle('eraser', <String, dynamic>{
      'mode': 'stroke',
      'filter': <String, bool>{'pen': true, 'highlighter': false},
    });
    await settings.saveToolStyle('pen', <String, dynamic>{
      'tool': 'pen',
      'color': 0xFFB3261E,
      'width': 7.0,
      'pattern': 'solid',
    });
    final Map<String, dynamic> styles = parseToolStyles(
      (await settings.get()).toolStyles,
    );
    expect(styles.keys.toSet(), <String>{'pen', 'eraser'});
    expect((styles['pen'] as Map<String, dynamic>)['width'], 7.0);
    expect((styles['eraser'] as Map<String, dynamic>)['mode'], 'stroke');
    final Map<String, dynamic>? penStyle = await settings.getToolStyle('pen');
    expect(penStyle?['color'], 0xFFB3261E);
    expect(await settings.getToolStyle('shape'), isNull);
    expect(
      () => settings.saveToolStyle(' ', <String, dynamic>{}),
      throwsArgumentError,
    );

    final AppSettingsRow patched = await settings.update(
      const AppSettingsPatch(
        lassoFilter: <String, bool>{
          'handwriting': true,
          'images': true,
          'shapes': true,
          'arrows': false,
          'text_boxes': true,
          'tape': false,
          'sticky_notes': false,
        },
      ),
    );
    expect(parseLassoFilter(patched.lassoFilter)['shapes'], isTrue);
    expect(
      () => settings.update(
        const AppSettingsPatch(lassoFilter: <String, bool>{'bilinmeyen': true}),
      ),
      throwsArgumentError,
    );
  });

  test('tercih ayrıştırıcıları bozuk JSON ve eksik anahtarlarda güvenli', () {
    final Map<String, bool> partial = parseLassoFilter(
      '{"shapes":true,"sticky_notes":true}',
    );
    expect(partial['shapes'], isTrue);
    expect(partial['sticky_notes'], isTrue);
    expect(partial['handwriting'], isTrue);
    expect(partial['arrows'], isFalse);
    expect(parseLassoFilter('bozuk')['handwriting'], isTrue);
    expect(parseLassoFilter('[1,2]'), kDefaultLassoFilter);

    expect(parseToolStyles('bozuk'), isEmpty);
    expect(parseToolStyles('[]'), isEmpty);
    expect(toolStyleMap('metin'), isNull);
    final Map<String, bool>? filter = eraserFilterFromStyle(<String, dynamic>{
      'pen': false,
      'highlighter': true,
    });
    expect(filter?['pen'], isFalse);
    expect(filter?['pencil'], isTrue);
    expect(filter?['tape'], isTrue);
    expect(eraserFilterFromStyle('x'), isNull);
  });

  test('parseStrokeStyle ve parseShapeStyle bozuk props satırını yutar', () {
    expect(parseStrokeStyle('{').tool, 'pen');
    expect(parseStrokeStyle('{').width, 4.0);
    expect(
      parseStrokeStyle('{"tool":"highlighter","color":123,"width":18.0}').tool,
      'highlighter',
    );
    expect(parseShapeStyle('bozuk').shape, 'rect');
    expect(parseShapeStyle('{"shape":"ellipse"}').shape, 'ellipse');
    expect(objectLocalRect(
      PageObjectRow(
        id: 'a',
        pageId: 'p',
        parentId: null,
        kind: 'shape',
        zIndex: 0,
        x: 10,
        y: 20,
        width: 30,
        height: 40,
        rotation: 0,
        mediaId: null,
        ink: null,
        props: '{}',
        createdAt: 1,
        updatedAt: 1,
      ),
      pad: 2,
    ), const Rect.fromLTWH(8, 18, 34, 44));
  });
}
