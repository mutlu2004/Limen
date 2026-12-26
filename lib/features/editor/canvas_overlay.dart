import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/ink/ink_path.dart';
import '../../core/ink/ink_transform.dart';
import '../../core/ink/shape_geometry.dart';
import '../../data/database/app_database.dart';
import '../../data/models/object_ops.dart';
import '../../data/models/shape_style.dart';

/// Tuval üstü kaplama: seçim çerçeveleri, lasso izi, şekil önizlemesi, lazer.
class CanvasOverlayPainter extends CustomPainter {
  const CanvasOverlayPainter({
    required this.pageSize,
    required this.selectedRows,
    required this.selectionColor,
    this.origins = const <String, Offset>{},
    this.previewMovingIds = const <String>{},
    this.previewDelta = Offset.zero,
    this.lassoPolygon,
    this.lassoRect,
    this.shapePreview,
    this.laserPoints = const <Offset>[],
    this.laserIsLine = true,
    this.laserColor = const Color(0xFFE53935),
    this.searchHighlightRows = const <PageObjectRow>[],
    this.searchHighlightColor,
  });

  final Size pageSize;
  final List<PageObjectRow> selectedRows;
  final Color selectionColor;

  /// Çocuk nesnelerin sayfa koordinatındaki kökeni (ebeveyn notun x,y'si).
  final Map<String, Offset> origins;
  final Set<String> previewMovingIds;
  final Offset previewDelta;
  final List<Offset>? lassoPolygon;
  final Rect? lassoRect;
  final ShapeDraft? shapePreview;
  final List<Offset> laserPoints;
  final bool laserIsLine;
  final Color laserColor;

  /// S13 sonuçtan sayfaya atlayınca vurgulanan metin/yapışkan not nesneleri.
  final List<PageObjectRow> searchHighlightRows;
  final Color? searchHighlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / pageSize.width, size.height / pageSize.height);

    for (final PageObjectRow row in searchHighlightRows) {
      _paintSearchHighlight(canvas, row);
    }
    for (final PageObjectRow row in selectedRows) {
      _paintSelection(canvas, row);
    }
    _paintLasso(canvas);
    _paintShapePreview(canvas);
    _paintLaser(canvas);

    canvas.restore();
  }

  void _paintSearchHighlight(Canvas canvas, PageObjectRow row) {
    final Offset origin = origins[row.id] ?? Offset.zero;
    final Rect local = objectLocalRect(row, pad: 6).shift(origin);
    final Offset center = objectCenter(row) + origin;
    final double radians = row.rotation * math.pi / 180;
    final List<Offset> corners = <Offset>[
      for (final Offset corner in <Offset>[
        local.topLeft,
        local.topRight,
        local.bottomRight,
        local.bottomLeft,
      ])
        rotateAround(corner, center, radians),
    ];
    final Path path = Path()..moveTo(corners[0].dx, corners[0].dy);
    for (int i = 1; i < corners.length; i++) {
      path.lineTo(corners[i].dx, corners[i].dy);
    }
    path.close();
    final Color color = searchHighlightColor ?? selectionColor;
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintSelection(Canvas canvas, PageObjectRow row) {
    final Offset preview = previewMovingIds.contains(row.id)
        ? previewDelta
        : Offset.zero;
    final Offset origin = (origins[row.id] ?? Offset.zero) + preview;
    final Rect local = objectLocalRect(row, pad: 6).shift(origin);
    final Offset center = objectCenter(row) + origin;
    final double radians = row.rotation * math.pi / 180;
    final List<Offset> corners = <Offset>[
      for (final Offset corner in <Offset>[
        local.topLeft,
        local.topRight,
        local.bottomRight,
        local.bottomLeft,
      ])
        rotateAround(corner, center, radians),
    ];
    final Path path = Path()..moveTo(corners[0].dx, corners[0].dy);
    for (int i = 1; i < corners.length; i++) {
      path.lineTo(corners[i].dx, corners[i].dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = selectionColor.withValues(alpha: 0.06)
        ..style = PaintingStyle.fill,
    );
    final Paint outline = Paint()
      ..color = selectionColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    drawDashedPath(canvas, path, outline, dashLength: 7, gapLength: 4);
    final Paint handleFill = Paint()..color = selectionColor;
    final Paint handleStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final Offset corner in corners) {
      canvas.drawCircle(corner, 4.2, handleFill);
      canvas.drawCircle(corner, 4.2, handleStroke);
    }
  }

  void _paintLasso(Canvas canvas) {
    final List<Offset>? polygon = lassoPolygon;
    final Rect? rect = lassoRect;
    if (polygon != null && polygon.length > 1) {
      final Path path = polylinePath(polygon, close: true);
      canvas.drawPath(
        path,
        Paint()
          ..color = selectionColor.withValues(alpha: 0.08)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = selectionColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );
    }
    if (rect != null) {
      final Rect normalized = Rect.fromPoints(rect.topLeft, rect.bottomRight);
      canvas.drawRect(
        normalized,
        Paint()
          ..color = selectionColor.withValues(alpha: 0.08)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        normalized,
        Paint()
          ..color = selectionColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void _paintShapePreview(Canvas canvas) {
    final ShapeDraft? draft = shapePreview;
    if (draft == null) return;
    final ShapeStyle style = ShapeStyle(
      shape: draft.kind.key,
      strokeColor: 0xFF2563A6,
      strokeWidth: 3,
      start: draft.start,
      end: draft.end,
    );
    final Path path = buildShapePath(style, draft.bounds);
    _paintPreviewPath(canvas, path, style);
  }

  void _paintPreviewPath(Canvas canvas, Path path, ShapeStyle style) {
    if (style.fillColor != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = colorFromArgb(style.fillColor!, opacity: 0.85)
          ..style = PaintingStyle.fill,
      );
    }
    final Paint stroke = Paint()
      ..color = colorFromArgb(style.strokeColor, opacity: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = style.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    if (style.dash) {
      drawDashedPath(canvas, path, stroke);
    } else {
      canvas.drawPath(path, stroke);
    }
  }

  void _paintLaser(Canvas canvas) {
    if (laserPoints.isEmpty) return;
    if (!laserIsLine || laserPoints.length == 1) {
      final Offset p = laserPoints.last;
      canvas.drawCircle(
        p,
        16,
        Paint()..color = laserColor.withValues(alpha: 0.16),
      );
      canvas.drawCircle(
        p,
        8,
        Paint()..color = laserColor.withValues(alpha: 0.35),
      );
      canvas.drawCircle(p, 4.5, Paint()..color = laserColor);
      return;
    }
    final Path path = polylinePath(laserPoints);
    canvas.drawPath(
      path,
      Paint()
        ..color = laserColor.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = laserColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CanvasOverlayPainter oldDelegate) {
    return oldDelegate.pageSize != pageSize ||
        oldDelegate.selectedRows != selectedRows ||
        oldDelegate.origins != origins ||
        oldDelegate.previewMovingIds != previewMovingIds ||
        oldDelegate.previewDelta != previewDelta ||
        oldDelegate.selectionColor != selectionColor ||
        oldDelegate.lassoPolygon != lassoPolygon ||
        oldDelegate.lassoRect != lassoRect ||
        oldDelegate.shapePreview != shapePreview ||
        oldDelegate.laserPoints != laserPoints ||
        oldDelegate.laserIsLine != laserIsLine ||
        oldDelegate.laserColor != laserColor ||
        oldDelegate.searchHighlightRows != searchHighlightRows ||
        oldDelegate.searchHighlightColor != searchHighlightColor;
  }
}
