/// Şekil geometrisi, çizim yolu, isabet testi ve "çiz ve bekle" tanıma.
library;

import 'package:x_notebook/core/ui_text.dart';

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Path, PathMetrics, Rect;

import '../../data/models/shape_style.dart';
import 'ink_path.dart';
import 'ink_transform.dart';

enum ShapeKind {
  line('line', 'Çizgi', open: true),
  connector('connector', 'Kırık bağlayıcı', open: true),
  curve('curve', 'Kavisli bağlayıcı', open: true),
  rect('rect', 'Dikdörtgen'),
  ellipse('ellipse', 'Daire'),
  triangle('triangle', 'Üçgen'),
  diamond('diamond', 'Eşkenar dörtgen'),
  polygon('polygon', 'Altıgen');

  const ShapeKind(this.key, this._label, {this.open = false});

  final String key;
  final String _label;
  String get label => uiText(_label);
  final bool open;

  static ShapeKind? fromKey(String? key) {
    for (final ShapeKind kind in ShapeKind.values) {
      if (kind.key == key) return kind;
    }
    return null;
  }

  static ShapeKind fromStyle(String? key) {
    return fromKey(key) ?? ShapeKind.rect;
  }
}

/// Şekil aracıyla sürükleme sonucu: normalize sınırlar + uç noktaları.
class ShapeDraft {
  const ShapeDraft({
    required this.kind,
    required this.bounds,
    required this.start,
    required this.end,
  });

  final ShapeKind kind;
  final Rect bounds;

  /// 0..1 normalize uçlar.
  final Offset start;
  final Offset end;
}

/// Sürükleme başlangıç/bitişinden şekil taslağı üretir.
ShapeDraft shapeDraftForDrag(ShapeKind kind, Offset from, Offset to) {
  Rect bounds = normalizeRect(Rect.fromPoints(from, to));
  if (!kind.open) {
    // Kapalı şekillerde çok küçük sürüklemeyi de görünür kıl.
    const double minSide = 6.0;
    if (bounds.width < minSide) {
      bounds = Rect.fromCenter(
        center: bounds.center,
        width: minSide,
        height: bounds.height,
      );
    }
    if (bounds.height < minSide) {
      bounds = Rect.fromCenter(
        center: bounds.center,
        width: bounds.width,
        height: minSide,
      );
    }
    return ShapeDraft(
      kind: kind,
      bounds: bounds,
      start: Offset.zero,
      end: const Offset(1, 1),
    );
  }
  final Offset start = _normalizePoint(from, bounds);
  final Offset end = _normalizePoint(to, bounds);
  return ShapeDraft(kind: kind, bounds: bounds, start: start, end: end);
}

Offset _normalizePoint(Offset point, Rect bounds) {
  final double x = bounds.width <= 1e-9
      ? 0.5
      : ((point.dx - bounds.left) / bounds.width).clamp(0.0, 1.0);
  final double y = bounds.height <= 1e-9
      ? 0.5
      : ((point.dy - bounds.top) / bounds.height).clamp(0.0, 1.0);
  return Offset(x, y);
}

Offset normalizedToPoint(Offset normalized, Rect rect) {
  return Offset(
    rect.left + rect.width * normalized.dx,
    rect.top + rect.height * normalized.dy,
  );
}

/// `ShapeStyle` ve sınır kutusundan çizilebilir yolu üretir.
Path buildShapePath(ShapeStyle style, Rect rect, {Float32List? ink}) {
  final ShapeKind? kind = ShapeKind.fromKey(style.shape);
  final Path path = Path();
  if (kind == null) {
    // `freeform` gibi bilinmeyen türlerde ink varsa onu çiz.
    if (ink != null && ink.isNotEmpty) return inkPathFromInk(ink);
    path.addRect(rect);
    return path;
  }
  final Offset start = normalizedToPoint(style.start, rect);
  final Offset end = normalizedToPoint(style.end, rect);
  switch (kind) {
    case ShapeKind.line:
      path
        ..moveTo(start.dx, start.dy)
        ..lineTo(end.dx, end.dy);
    case ShapeKind.connector:
      final double midX = (start.dx + end.dx) / 2;
      path
        ..moveTo(start.dx, start.dy)
        ..lineTo(midX, start.dy)
        ..lineTo(midX, end.dy)
        ..lineTo(end.dx, end.dy);
    case ShapeKind.curve:
      final double midX = (start.dx + end.dx) / 2;
      path
        ..moveTo(start.dx, start.dy)
        ..cubicTo(midX, start.dy, midX, end.dy, end.dx, end.dy);
    case ShapeKind.rect:
      path.addRect(rect);
    case ShapeKind.ellipse:
      path.addOval(rect);
    case ShapeKind.triangle:
      path
        ..moveTo(rect.center.dx, rect.top)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(rect.left, rect.bottom)
        ..close();
    case ShapeKind.diamond:
      path
        ..moveTo(rect.center.dx, rect.top)
        ..lineTo(rect.right, rect.center.dy)
        ..lineTo(rect.center.dx, rect.bottom)
        ..lineTo(rect.left, rect.center.dy)
        ..close();
    case ShapeKind.polygon:
      final int sides = style.sides.clamp(3, 12);
      final double cx = rect.center.dx;
      final double cy = rect.center.dy;
      final double rx = rect.width / 2;
      final double ry = rect.height / 2;
      for (int i = 0; i < sides; i++) {
        final double angle = -math.pi / 2 + i * 2 * math.pi / sides;
        final double x = cx + rx * math.cos(angle);
        final double y = cy + ry * math.sin(angle);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
  }
  return path;
}

/// Şekil yolunun noktaya yakınlığı (kapalı şekillerde iç alan dahil).
bool shapePathHitTest(
  Path path,
  Offset point, {
  double tolerance = 6,
  bool closed = true,
  Float32List? ink,
}) {
  if (closed && path.contains(point)) return true;
  final double r2 = tolerance * tolerance;
  for (final PathMetricLike metric in _samplePath(path)) {
    final double dx = metric.point.dx - point.dx;
    final double dy = metric.point.dy - point.dy;
    if (dx * dx + dy * dy <= r2) return true;
  }
  return false;
}

class PathMetricLike {
  const PathMetricLike(this.point);
  final Offset point;
}

Iterable<PathMetricLike> _samplePath(Path path, {double step = 3}) sync* {
  final PathMetrics metrics = path.computeMetrics();
  for (final metric in metrics) {
    double distance = 0;
    while (distance <= metric.length) {
      final tangent = metric.getTangentForOffset(distance);
      if (tangent != null) yield PathMetricLike(tangent.position);
      distance += step;
    }
    final tangent = metric.getTangentForOffset(metric.length);
    if (tangent != null) yield PathMetricLike(tangent.position);
  }
}

/// Serbest çizimden tanınan şekil.
class RecognizedShape {
  const RecognizedShape({
    required this.kind,
    required this.bounds,
    this.start = Offset.zero,
    this.end = const Offset(1, 1),
    this.sides = 6,
  });

  final ShapeKind kind;
  final Rect bounds;
  final Offset start;
  final Offset end;
  final int sides;
}

/// Mürekkep noktalarından şekil tanıma (çiz ve bekle).
///
/// Desteklenenler: çizgi, dikdörtgen, daire/elips, üçgen, eşkenar dörtgen ve
/// düzgün çokgen. Tanınamayan serbest çizimlerde `null` döner.
RecognizedShape? recognizeShape(List<Offset> rawPoints) {
  final List<Offset> points = _dedupe(rawPoints);
  if (points.length < 6) return null;
  final Rect bbox = _bounds(points);
  final double diag = math.sqrt(
    bbox.width * bbox.width + bbox.height * bbox.height,
  );
  if (diag < 12) return null;

  double pathLength = 0;
  for (int i = 1; i < points.length; i++) {
    pathLength += (points[i] - points[i - 1]).distance;
  }
  if (pathLength > diag * 14) return null;

  final Offset first = points.first;
  final Offset last = points.last;
  final double gap = (last - first).distance;
  final bool closed = gap <= math.max(8.0, diag * 0.22);

  if (!closed) {
    final double chord = gap;
    if (chord < diag * 0.7 || chord < 8) return null;
    double maxDeviation = 0;
    final Offset dir = (last - first) / chord;
    for (final Offset p in points) {
      final Offset rel = p - first;
      final double cross = (rel.dx * dir.dy - rel.dy * dir.dx).abs();
      maxDeviation = math.max(maxDeviation, cross);
    }
    if (maxDeviation > math.max(4.0, chord * 0.09)) return null;
    return RecognizedShape(
      kind: ShapeKind.line,
      bounds: bbox,
      start: _normalizePoint(first, bbox),
      end: _normalizePoint(last, bbox),
    );
  }

  if (bbox.width < 6 || bbox.height < 6) return null;

  // Elips/daire: normalize radyal uzaklık dağılımı tekdüze.
  final double radialCv = _radialCv(points, bbox);
  if (radialCv < 0.075) {
    return RecognizedShape(kind: ShapeKind.ellipse, bounds: bbox);
  }

  final List<Offset> simplified = _simplifyClosed(points, diag * 0.055);
  final int corners = simplified.length;
  if (corners == 3) {
    return RecognizedShape(kind: ShapeKind.triangle, bounds: bbox);
  }
  if (corners == 4) {
    final _CornerAffinity affinity = _cornerAffinity(simplified, bbox);
    if (affinity.cornerDistance <= affinity.midpointDistance) {
      return RecognizedShape(kind: ShapeKind.rect, bounds: bbox);
    }
    return RecognizedShape(kind: ShapeKind.diamond, bounds: bbox);
  }
  if (corners >= 5 && corners <= 8 && radialCv < 0.14) {
    return RecognizedShape(
      kind: ShapeKind.polygon,
      bounds: bbox,
      sides: corners,
    );
  }
  // Gürültülü dikdörtgen / kapanmış dörtgen.
  if (radialCv >= 0.11) {
    return RecognizedShape(kind: ShapeKind.rect, bounds: bbox);
  }
  return null;
}

List<Offset> _dedupe(List<Offset> raw) {
  final List<Offset> out = <Offset>[];
  for (final Offset p in raw) {
    if (out.isEmpty || (p - out.last).distance >= 0.5) out.add(p);
  }
  return out;
}

Rect _bounds(List<Offset> points) {
  double minX = double.infinity;
  double minY = double.infinity;
  double maxX = double.negativeInfinity;
  double maxY = double.negativeInfinity;
  for (final Offset p in points) {
    minX = math.min(minX, p.dx);
    minY = math.min(minY, p.dy);
    maxX = math.max(maxX, p.dx);
    maxY = math.max(maxY, p.dy);
  }
  return Rect.fromLTRB(minX, minY, maxX, maxY);
}

double _radialCv(List<Offset> points, Rect bbox) {
  final Offset c = bbox.center;
  final double rx = math.max(bbox.width / 2, 0.001);
  final double ry = math.max(bbox.height / 2, 0.001);
  final List<double> rs = <double>[];
  for (final Offset p in points) {
    final double nx = (p.dx - c.dx) / rx;
    final double ny = (p.dy - c.dy) / ry;
    rs.add(math.sqrt(nx * nx + ny * ny));
  }
  final double mean = rs.reduce((double a, double b) => a + b) / rs.length;
  if (mean <= 0) return double.infinity;
  double variance = 0;
  for (final double r in rs) {
    variance += (r - mean) * (r - mean);
  }
  variance /= rs.length;
  return math.sqrt(variance) / mean;
}

List<Offset> _simplifyClosed(List<Offset> points, double epsilon) {
  // Çok uzun çizimlerde RDP maliyetini sınırlamak için örnekle.
  List<Offset> sampled = points;
  if (points.length > 220) {
    final List<Offset> reduced = <Offset>[];
    final double step = (points.length - 1) / 200;
    for (double i = 0; i <= 200; i++) {
      reduced.add(points[(i * step).round()]);
    }
    sampled = reduced;
  }
  final List<Offset> rdp = _rdp(sampled, epsilon);
  final List<Offset> corners = List<Offset>.of(rdp);
  if (corners.length > 1 &&
      (corners.first - corners.last).distance <= math.max(4.0, epsilon * 2)) {
    corners.removeLast();
  }
  return corners;
}

List<Offset> _rdp(List<Offset> pts, double epsilon) {
  if (pts.length < 3) return List<Offset>.of(pts);
  double maxDist = 0;
  int index = 0;
  final Offset a = pts.first;
  final Offset b = pts.last;
  final double dx = b.dx - a.dx;
  final double dy = b.dy - a.dy;
  final double lenSq = dx * dx + dy * dy;
  for (int i = 1; i < pts.length - 1; i++) {
    final Offset p = pts[i];
    double dist;
    if (lenSq <= 1e-9) {
      dist = (p - a).distance;
    } else {
      double t = ((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / lenSq;
      t = t.clamp(0.0, 1.0);
      final double px = a.dx + t * dx;
      final double py = a.dy + t * dy;
      dist = math.sqrt((p.dx - px) * (p.dx - px) + (p.dy - py) * (p.dy - py));
    }
    if (dist > maxDist) {
      maxDist = dist;
      index = i;
    }
  }
  if (maxDist > epsilon) {
    final List<Offset> left = _rdp(pts.sublist(0, index + 1), epsilon);
    final List<Offset> right = _rdp(pts.sublist(index), epsilon);
    return <Offset>[...left.take(left.length - 1), ...right];
  }
  return <Offset>[a, b];
}

class _CornerAffinity {
  const _CornerAffinity(this.cornerDistance, this.midpointDistance);
  final double cornerDistance;
  final double midpointDistance;
}

_CornerAffinity _cornerAffinity(List<Offset> corners, Rect bbox) {
  final List<Offset> boxCorners = rectCorners(bbox);
  final List<Offset> midpoints = <Offset>[
    Offset(bbox.center.dx, bbox.top),
    Offset(bbox.right, bbox.center.dy),
    Offset(bbox.center.dx, bbox.bottom),
    Offset(bbox.left, bbox.center.dy),
  ];
  // Kutuların eksen hizası varsayımı; döndürülmüş şekillerde de yakınlık
  // puanlaması çoğunlukla doğru sınıflandırır.
  final double scale = math.max(bbox.width, bbox.height).clamp(1.0, 99999.0);
  double cornerScore = 0;
  double midScore = 0;
  for (final Offset corner in corners) {
    double bestCorner = double.infinity;
    for (final Offset bc in boxCorners) {
      bestCorner = math.min(bestCorner, (corner - bc).distance);
    }
    double bestMid = double.infinity;
    for (final Offset m in midpoints) {
      bestMid = math.min(bestMid, (corner - m).distance);
    }
    cornerScore += bestCorner;
    midScore += bestMid;
  }
  return _CornerAffinity(cornerScore / scale, midScore / scale);
}

/// Boş `ink` dışında kullanılmayan yardımcı (şekil ink'i ileride freeform).
Float32List? shapeInk(ShapeStyle style, Float32List? ink) =>
    style.shape == 'freeform' ? ink : null;
