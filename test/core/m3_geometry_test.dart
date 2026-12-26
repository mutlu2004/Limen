import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/core/ink/ink_codec.dart';
import 'package:x_notebook/core/ink/ink_transform.dart';
import 'package:x_notebook/core/ink/lasso_geometry.dart';
import 'package:x_notebook/core/ink/shape_geometry.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/object_ops.dart';
import 'package:x_notebook/data/models/shape_style.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';

List<Offset> _ellipsePoints(Offset center, double rx, double ry, {int n = 36}) {
  final List<Offset> pts = <Offset>[];
  for (int i = 0; i <= n; i++) {
    final double a = i / n * 2 * math.pi;
    pts.add(Offset(center.dx + rx * math.cos(a), center.dy + ry * math.sin(a)));
  }
  return pts;
}

List<Offset> _rectPoints(Rect rect) {
  final List<Offset> pts = <Offset>[];
  const int perEdge = 6;
  final List<Offset> corners = <Offset>[
    rect.topLeft,
    rect.topRight,
    rect.bottomRight,
    rect.bottomLeft,
    rect.topLeft,
  ];
  for (int c = 0; c < 4; c++) {
    for (int i = 0; i < perEdge; i++) {
      pts.add(Offset.lerp(corners[c], corners[c + 1], i / perEdge)!);
    }
  }
  pts.add(rect.topLeft);
  return pts;
}

void main() {
  test('şekil tanıma: dikdörtgen, elips, çizgi, üçgen, eşkenar dörtgen', () {
    final RecognizedShape? rect = recognizeShape(
      _rectPoints(const Rect.fromLTWH(20, 20, 120, 70)),
    );
    expect(rect?.kind, ShapeKind.rect);
    expect(rect?.bounds.left, closeTo(20, 0.01));
    expect(rect?.bounds.width, closeTo(120, 0.01));

    final RecognizedShape? ellipse = recognizeShape(
      _ellipsePoints(const Offset(150, 150), 80, 80),
    );
    expect(ellipse?.kind, ShapeKind.ellipse);
    expect(ellipse?.bounds.width, closeTo(160, 0.5));

    final List<Offset> linePts = <Offset>[
      for (int i = 0; i <= 16; i++)
        Offset(10 + i * 9.0, 20 + i * 3.0 + (i.isEven ? 0.4 : -0.4)),
    ];
    final RecognizedShape? line = recognizeShape(linePts);
    expect(line?.kind, ShapeKind.line);
    expect(line?.start.dx, closeTo(0, 0.05));
    expect(line?.start.dy, closeTo(0, 0.05));
    expect(line?.end.dx, closeTo(1, 0.05));
    expect(line?.end.dy, closeTo(1, 0.05));

    final List<Offset> tri = <Offset>[
      for (int i = 0; i <= 8; i++)
        Offset.lerp(const Offset(100, 20), const Offset(170, 140), i / 8)!,
      for (int i = 1; i <= 8; i++)
        Offset.lerp(const Offset(170, 140), const Offset(30, 140), i / 8)!,
      for (int i = 1; i <= 8; i++)
        Offset.lerp(const Offset(30, 140), const Offset(100, 20), i / 8)!,
    ];
    expect(recognizeShape(tri)?.kind, ShapeKind.triangle);

    final List<Offset> diamond = <Offset>[
      for (int i = 0; i <= 8; i++)
        Offset.lerp(const Offset(100, 20), const Offset(170, 100), i / 8)!,
      for (int i = 1; i <= 8; i++)
        Offset.lerp(const Offset(170, 100), const Offset(100, 180), i / 8)!,
      for (int i = 1; i <= 8; i++)
        Offset.lerp(const Offset(100, 180), const Offset(30, 100), i / 8)!,
      for (int i = 1; i <= 8; i++)
        Offset.lerp(const Offset(30, 100), const Offset(100, 20), i / 8)!,
    ];
    expect(recognizeShape(diamond)?.kind, ShapeKind.diamond);
  });

  test('şekil tanıma: karalama ve kısa çizim tanınmaz', () {
    expect(recognizeShape(const <Offset>[]), isNull);
    expect(
      recognizeShape(<Offset>[
        for (int i = 0; i < 20; i++) Offset(i * 10.0, (i % 2) * 60.0),
      ]),
      isNull,
    );
  });

  test('şekil yolu ve isabet testi', () {
    const Rect rect = Rect.fromLTWH(40, 40, 100, 80);
    const ShapeStyle rectStyle = ShapeStyle(
      shape: 'rect',
      strokeColor: 0xFF1B1B1B,
      strokeWidth: 4,
    );
    final path = buildShapePath(rectStyle, rect);
    expect(path.contains(rect.center), isTrue);
    expect(shapePathHitTest(path, const Offset(140, 80), tolerance: 5), isTrue);
    expect(shapePathHitTest(path, const Offset(300, 300)), isFalse);

    const ShapeStyle lineStyle = ShapeStyle(
      shape: 'line',
      strokeColor: 0xFF1B1B1B,
      strokeWidth: 4,
    );
    final linePath = buildShapePath(lineStyle, rect);
    expect(shapePathHitTest(linePath, const Offset(90, 80), tolerance: 5), isTrue);
    expect(shapePathHitTest(linePath, const Offset(90, 20), tolerance: 5), isFalse);

    const ShapeStyle polyStyle = ShapeStyle(
      shape: 'polygon',
      strokeColor: 0xFF1B1B1B,
      strokeWidth: 4,
      sides: 6,
    );
    final polyPath = buildShapePath(polyStyle, rect);
    expect(polyPath.getBounds().width, greaterThan(84));
    expect(polyPath.getBounds().height, greaterThan(78));
    expect(polyPath.contains(rect.center), isTrue);
  });

  test('şekil sürükleme taslağı uçları normalize eder', () {
    final ShapeDraft draft = shapeDraftForDrag(
      ShapeKind.line,
      const Offset(200, 100),
      const Offset(100, 200),
    );
    expect(draft.bounds.left, 100);
    expect(draft.bounds.top, 100);
    expect(draft.start, const Offset(1, 0));
    expect(draft.end, const Offset(0, 1));

    final ShapeDraft closed = shapeDraftForDrag(
      ShapeKind.rect,
      const Offset(50, 50),
      const Offset(60, 60),
    );
    expect(closed.start, Offset.zero);
    expect(closed.end, const Offset(1, 1));
    expect(closed.bounds.width, greaterThanOrEqualTo(6));
    expect(closed.bounds.height, greaterThanOrEqualTo(6));
  });

  test('lasso geometrisi: poligon içi ve dikdörtgen kesişimi', () {
    const List<Offset> square = <Offset>[
      Offset(0, 0),
      Offset(100, 0),
      Offset(100, 100),
      Offset(0, 100),
    ];
    expect(pointInPolygon(const Offset(50, 50), square), isTrue);
    expect(pointInPolygon(const Offset(150, 50), square), isFalse);
    expect(polygonBounds(square), const Rect.fromLTWH(0, 0, 100, 100));
    expect(
      polygonIntersectsRect(square, const Rect.fromLTWH(90, 90, 40, 40)),
      isTrue,
    );
    expect(
      polygonIntersectsRect(square, const Rect.fromLTWH(120, 0, 20, 20)),
      isFalse,
    );
    expect(
      rectsOverlap(const Rect.fromLTRB(0, 0, 10, 10), const Rect.fromLTRB(10, 0, 20, 10)),
      isTrue,
    );
  });

  test('mürekkep taşıma/ölçekleme ve döndürülmüş sınır kutusu', () {
    final Float32List ink = encodeInkPoints(const <InkPoint>[
      InkPoint(x: 10, y: 20, pressure: 0.5, tMs: 0),
      InkPoint(x: 30, y: 40, pressure: 0.7, tMs: 16),
    ]);
    final Float32List moved = translateInk(ink, const Offset(5, -5));
    expect(moved[0], 15);
    expect(moved[1], 15);
    expect(moved[2], 0.5);
    expect(moved[kInkStride], 35);
    expect(moved[kInkStride + 1], 35);

    final Float32List scaled = scaleInk(ink, 2.0, const Offset(10, 20));
    expect(scaled[0], 10);
    expect(scaled[1], 20);
    expect(scaled[kInkStride], 50);
    expect(scaled[kInkStride + 1], 60);

    final Rect rotated = rotatedRectBounds(
      const Rect.fromLTWH(0, 0, 100, 50),
      1.5707963267948966,
      const Offset(50, 25),
    );
    expect(rotated.width, closeTo(50, 0.01));
    expect(rotated.height, closeTo(100, 0.01));
    expect(rotated.center.dx, closeTo(50, 0.01));
    expect(rotated.center.dy, closeTo(25, 0.01));
  });

  test('nesne satırı işlemleri: ölçekle, döndür, renklendir, klonla', () {
    final PageObjectRow shape = PageObjectRow(
      id: 's1',
      pageId: 'p1',
      parentId: null,
      kind: 'shape',
      zIndex: 0,
      x: 100,
      y: 100,
      width: 80,
      height: 40,
      rotation: 0,
      mediaId: null,
      ink: null,
      props:
          '{"shape":"rect","stroke_color":4281019673,"stroke_width":4.0}',
      createdAt: 1,
      updatedAt: 1,
    );
    final PageObjectRow scaled = scaleRow(
      shape,
      1.5,
      const Offset(140, 120),
      now: 9,
    );
    expect(scaled.width, closeTo(120, 0.001));
    expect(scaled.height, closeTo(60, 0.001));
    expect(objectCenter(scaled).dx, closeTo(140, 0.001));
    expect(objectCenter(scaled).dy, closeTo(120, 0.001));
    expect(scaled.updatedAt, 9);

    final PageObjectRow rotated = rotateRow(shape, 90, now: 9);
    expect(rotated.rotation, 90);
    expect(rotateRow(rotated, 300).rotation, 30);
    expect(rotateRow(shape, -90).rotation, 270);

    final PageObjectRow recolored = recolorRow(shape, 0xFF1D6B45, now: 9);
    expect(parseShapeStyle(recolored.props).strokeColor, 0xFF1D6B45);

    final Float32List ink = encodeInkPoints(const <InkPoint>[
      InkPoint(x: 10, y: 20, pressure: 1, tMs: 0),
      InkPoint(x: 40, y: 50, pressure: 1, tMs: 10),
    ]);
    final PageObjectRow stroke = PageObjectRow(
      id: 'c1',
      pageId: 'p1',
      parentId: null,
      kind: 'stroke',
      zIndex: 1,
      x: 10,
      y: 20,
      width: 30,
      height: 30,
      rotation: 0,
      mediaId: null,
      ink: inkToBytes(ink),
      props: '{"tool":"pen","color":4281019673,"width":4.0}',
      createdAt: 2,
      updatedAt: 2,
    );
    final PageObjectRow movedStroke = translateRow(
      stroke,
      const Offset(5, 5),
      id: 'c2',
      zIndex: 5,
      clearParent: true,
      now: 11,
    );
    expect(movedStroke.id, 'c2');
    expect(movedStroke.x, 15);
    expect(movedStroke.y, 25);
    expect(movedStroke.zIndex, 5);
    final Float32List movedInk = inkFromBytes(movedStroke.ink!);
    expect(movedInk[0], 15);
    expect(movedInk[1], 25);

    final PageObjectRow strokeScaled = scaleRow(
      stroke,
      2.0,
      const Offset(10, 20),
    );
    expect(strokeScaled.x, 10);
    expect(strokeScaled.y, 20);
    expect(strokeScaled.width, closeTo(60, 0.001));

    final PageObjectRow recoloredStroke = recolorRow(stroke, 0xFFB3261E);
    expect(parseStrokeStyle(recoloredStroke.props).color, 0xFFB3261E);

    final PageObjectRow clone = cloneRow(
      stroke,
      id: 'c9',
      zIndex: 7,
      offset: const Offset(12, 12),
      now: 20,
    );
    expect(clone.id, 'c9');
    expect(clone.zIndex, 7);
    expect(clone.x, 22);
    expect(clone.y, 32);
    expect(clone.createdAt, 20);
    expect(clone.updatedAt, 20);

    final Rect? union = objectsBounds(<PageObjectRow>[shape, stroke]);
    expect(union?.left, 10);
    expect(union?.right, 180);
    expect(union?.bottom, 140);
  });

  test('hizalama yapıştırma kayması kenar ve orta çizgiye çalışır', () {
    expect(
      alignmentSnapDelta(
        const Rect.fromLTWH(-6, 190, 112, 20),
        const Size(400, 400),
      ),
      const Offset(6, 0),
    );
    expect(
      alignmentSnapDelta(
        const Rect.fromLTWH(94, 190, 112, 20),
        const Size(400, 400),
      ),
      const Offset(-6, 0),
    );
    expect(
      alignmentSnapDelta(
        const Rect.fromLTWH(94, 50, 112, 50),
        const Size(1000, 1000),
      ),
      Offset.zero,
    );
  });
}
