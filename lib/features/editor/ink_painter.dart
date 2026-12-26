import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../core/ink/graphite.dart';
import '../../core/ink/ink_codec.dart';
import '../../core/ink/ink_path.dart';
import '../../core/ink/pen_engine.dart';
import '../../core/ink/shape_geometry.dart';
import '../../data/database/app_database.dart';
import '../../data/models/object_content.dart';
import '../../data/models/object_ops.dart';
import '../../data/models/shape_style.dart';
import '../../data/models/stroke_style.dart';
import 'object_painters.dart';

StrokeStyle strokeStyleFromProps(String props) => parseStrokeStyle(props);

ShapeStyle shapeStyleFromProps(String props) => parseShapeStyle(props);

/// Kaydedilmiş tüm nesneleri (çizgi, şekil, metin, yapışkan not + içindekiler,
/// resim, çıkartma/GIF) sayfa koordinatlarında çizer.
class CommittedInkPainter extends CustomPainter {
  const CommittedInkPainter({
    required this.objects,
    required this.pageSize,
    this.images = const <String, ui.Image>{},
    this.animationPhase = 0,
    this.editingObjectId,
    this.previewMovingIds = const <String>{},
    this.previewDelta = Offset.zero,
  });

  final List<PageObjectRow> objects;
  final Size pageSize;

  /// Yüklenmiş resim nesneleri (`media_id` → görsel).
  final Map<String, ui.Image> images;

  /// GIF çıkartmaların animasyon fazı (0..1).
  final double animationPhase;

  /// Tuval üzerinde düzenlenen metin/yapışkan notun metni gizlenir.
  final String? editingObjectId;

  /// Sürükleyerek taşıma önizlemesi: seçili köklerin geçici kayması.
  final Set<String> previewMovingIds;
  final Offset previewDelta;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / pageSize.width, size.height / pageSize.height);
    final Map<String, List<PageObjectRow>> childrenByParent =
        <String, List<PageObjectRow>>{};
    for (final PageObjectRow object in objects) {
      final String? parentId = object.parentId;
      if (parentId != null) {
        childrenByParent
            .putIfAbsent(parentId, () => <PageObjectRow>[])
            .add(object);
      }
    }
    for (final PageObjectRow object in objects) {
      final String? parentId = object.parentId;
      if (parentId != null &&
          objects.any((PageObjectRow o) => o.id == parentId)) {
        continue;
      }
      _paintObject(canvas, object, childrenByParent);
    }
    canvas.restore();
  }

  void _paintObject(
    Canvas canvas,
    PageObjectRow object,
    Map<String, List<PageObjectRow>> childrenByParent,
  ) {
    final bool previewMove =
        previewMovingIds.contains(object.id) && previewDelta != Offset.zero;
    if (previewMove) {
      canvas.save();
      canvas.translate(previewDelta.dx, previewDelta.dy);
    }
    if (object.rotation != 0) {
      final Offset center = Offset(
        object.x + object.width / 2,
        object.y + object.height / 2,
      );
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(object.rotation * math.pi / 180);
      canvas.translate(-center.dx, -center.dy);
    }
    switch (object.kind) {
      case 'stroke':
        if (object.ink != null) {
          final Float32List ink = inkFromBytes(object.ink!);
          _paintFloatInk(canvas, ink, parseStrokeStyle(object.props));
        }
      case 'shape':
        _paintShape(canvas, object);
      case 'text':
        paintTextBoxObject(
          canvas,
          object,
          TextBoxContent.fromProps(object.props),
          paintText: editingObjectId != object.id,
        );
      case 'sticky':
        paintStickyNoteObject(
          canvas,
          object,
          StickyNoteContent.fromProps(object.props),
          paintText: editingObjectId != object.id,
        );
        final List<PageObjectRow>? children = childrenByParent[object.id];
        if (children != null && children.isNotEmpty) {
          canvas.save();
          canvas.translate(object.x, object.y);
          canvas.clipRect(Rect.fromLTWH(0, 0, object.width, object.height));
          for (final PageObjectRow child in children) {
            _paintObject(canvas, child, childrenByParent);
          }
          canvas.restore();
        }
      case 'image':
        paintImageObject(
          canvas,
          object,
          ImageContent.fromProps(object.props),
          object.mediaId == null ? null : images[object.mediaId],
        );
      case 'element':
        final ElementContent? content = ElementContent.fromProps(object.props);
        if (content != null) {
          paintElementObject(canvas, object, content, phase: animationPhase);
        }
    }
    if (object.rotation != 0) canvas.restore();
    if (previewMove) canvas.restore();
  }

  void _paintShape(Canvas canvas, PageObjectRow object) {
    final ShapeStyle style = parseShapeStyle(object.props);
    final Rect rect = Rect.fromLTWH(
      object.x,
      object.y,
      object.width,
      object.height,
    );
    final Float32List? ink = object.ink == null
        ? null
        : inkFromBytes(object.ink!);
    final Path path = buildShapePath(style, rect, ink: ink);
    if (style.fillColor != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = colorFromArgb(style.fillColor!, opacity: 0.85)
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );
    }
    final Paint stroke = inkPaint(
      color: style.strokeColor,
      width: style.strokeWidth,
      opacity: 1.0,
    );
    if (style.dash) {
      drawDashedPath(
        canvas,
        path,
        stroke,
        dashLength: math.max(6, style.strokeWidth * 1.8),
        gapLength: math.max(4, style.strokeWidth * 1.2),
      );
    } else {
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant CommittedInkPainter oldDelegate) {
    return !listEquals(oldDelegate.objects, objects) ||
        oldDelegate.pageSize != pageSize ||
        !identical(oldDelegate.images, images) ||
        oldDelegate.animationPhase != animationPhase ||
        oldDelegate.editingObjectId != editingObjectId ||
        oldDelegate.previewMovingIds != previewMovingIds ||
        oldDelegate.previewDelta != previewDelta;
  }
}

/// Parmak/kalem kalkmadan önceki geçici çizgiyi (ve cetvel taslağını) çizer.
class DraftInkPainter extends CustomPainter {
  const DraftInkPainter({
    required this.points,
    required this.revision,
    required this.style,
    required this.pageSize,
    this.origin = Offset.zero,
    this.prediction,
  });

  /// Düz liste: [x, y, pressure, tMs, ...] (mantıksal koordinatlar).
  final List<double> points;
  final int revision;
  final Offset origin;
  final Offset? prediction;
  final StrokeStyle style;
  final Size pageSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 4) return;
    canvas.save();
    canvas.scale(size.width / pageSize.width, size.height / pageSize.height);
    canvas.clipRect(Offset.zero & pageSize);
    canvas.translate(origin.dx, origin.dy);
    _paintFlatInk(canvas, points, style);
    // Geçici uç, gerçek noktaların basınç ve daralma hesabını etkilemez.
    final tip = prediction;
    if (tip != null) {
      final i = points.length - kInkStride;
      final width = style.penType == null
          ? style.width
          : penWidthAt(
              type: PenType.fromKey(style.penType),
              baseWidth: style.width,
              pressure: points[i + 2],
              sensitivity:
                  style.pressureSensitivity ?? kDefaultPressureSensitivity,
              tipSharpness: style.tipSharpness ?? kDefaultTipSharpness,
              t: 1,
            );
      canvas.drawLine(
        Offset(points[i], points[i + 1]),
        tip,
        Paint()
          ..color = colorFromArgb(style.color, opacity: style.opacity)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DraftInkPainter oldDelegate) {
    return oldDelegate.revision != revision ||
        oldDelegate.points != points ||
        oldDelegate.style.preset != style.preset ||
        oldDelegate.style.color != style.color ||
        oldDelegate.style.width != style.width ||
        oldDelegate.style.opacity != style.opacity ||
        oldDelegate.style.pattern != style.pattern ||
        oldDelegate.pageSize != pageSize;
  }
}

void _paintFloatInk(Canvas canvas, Float32List ink, StrokeStyle style) {
  final int count = ink.length ~/ kInkStride;
  if (count == 0) return;
  final Color color = colorFromArgb(style.color, opacity: style.opacity);
  final Paint stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = style.width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;
  if (style.tool == 'pencil' && style.preset == 'graphite') {
    applyGraphite(stroke);
  }
  if (count == 1) {
    canvas.drawCircle(
      Offset(ink[0], ink[1]),
      style.width / 2,
      stroke..style = PaintingStyle.fill,
    );
    return;
  }
  // Kalem ucu (dolma/tükenmez/fırça) basınca göre değişken genişlikte çizilir.
  final String? penTypeKey = style.penType;
  if (penTypeKey != null && style.pattern != 'dashed') {
    paintPressureStroke(
      canvas,
      ink,
      type: PenType.fromKey(penTypeKey),
      baseWidth: style.width,
      sensitivity: style.pressureSensitivity ?? kDefaultPressureSensitivity,
      tipSharpness: style.tipSharpness ?? kDefaultTipSharpness,
      color: color,
    );
    return;
  }
  final Path path = inkPathFromInk(ink);
  if (style.pattern == 'dashed') {
    drawDashedPath(
      canvas,
      path,
      stroke,
      dashLength: math.max(6, style.width * 1.8),
      gapLength: math.max(4, style.width * 1.2),
    );
  } else {
    canvas.drawPath(path, stroke);
  }
}

void _paintFlatInk(Canvas canvas, List<double> pts, StrokeStyle style) {
  final int count = pts.length ~/ kInkStride;
  if (count == 0) return;
  final Color color = colorFromArgb(style.color, opacity: style.opacity);
  final Paint stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = style.width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;
  if (style.tool == 'pencil' && style.preset == 'graphite') {
    applyGraphite(stroke);
  }
  if (count == 1) {
    canvas.drawCircle(
      Offset(pts[0], pts[1]),
      style.width / 2,
      stroke..style = PaintingStyle.fill,
    );
    return;
  }
  final String? penTypeKey = style.penType;
  if (penTypeKey != null && style.pattern != 'dashed') {
    paintPressureStroke(
      canvas,
      pts,
      type: PenType.fromKey(penTypeKey),
      baseWidth: style.width,
      sensitivity: style.pressureSensitivity ?? kDefaultPressureSensitivity,
      tipSharpness: style.tipSharpness ?? kDefaultTipSharpness,
      color: color,
    );
    return;
  }
  final Path path = inkPathFromFlat(pts);
  if (style.pattern == 'dashed') {
    drawDashedPath(
      canvas,
      path,
      stroke,
      dashLength: math.max(6, style.width * 1.8),
      gapLength: math.max(4, style.width * 1.2),
    );
  } else {
    canvas.drawPath(path, stroke);
  }
}

/// Silgi hareketi sırasında imleç halkasını ve izi gösterir.
class EraserTrailPainter extends CustomPainter {
  const EraserTrailPainter({
    required this.path,
    required this.revision,
    required this.radius,
    required this.color,
    required this.pageSize,
  });

  final List<Offset> path;
  final int revision;
  final double radius;
  final Color color;
  final Size pageSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (path.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / pageSize.width, size.height / pageSize.height);
    final Paint fill = Paint()..color = color.withValues(alpha: 0.18);
    final Paint ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (path.length > 1) {
      final Path trail = Path()..moveTo(path.first.dx, path.first.dy);
      for (int i = 1; i < path.length; i++) {
        trail.lineTo(path[i].dx, path[i].dy);
      }
      canvas.drawPath(
        trail,
        Paint()
          ..color = color.withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    final Offset cursor = path.last;
    canvas.drawCircle(cursor, radius, fill);
    canvas.drawCircle(cursor, radius, ring);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant EraserTrailPainter oldDelegate) {
    return oldDelegate.revision != revision ||
        oldDelegate.path != path ||
        oldDelegate.radius != radius ||
        oldDelegate.color != color ||
        oldDelegate.pageSize != pageSize;
  }
}
