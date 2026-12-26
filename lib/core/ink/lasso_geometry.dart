/// Lasso geometrisi: nokta-poligon, poligon-dikdörtgen kesişimi.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'ink_eraser.dart';

/// Işın dökümüyle nokta poligon içinde mi? (Sınır dahil sayılır.)
bool pointInPolygon(Offset point, List<Offset> polygon) {
  if (polygon.length < 3) return false;
  bool inside = false;
  int j = polygon.length - 1;
  for (int i = 0; i < polygon.length; i++) {
    final Offset a = polygon[i];
    final Offset b = polygon[j];
    if (pointNearPath(point, <Offset>[a, b], 0.75)) return true;
    final bool crosses =
        ((a.dy > point.dy) != (b.dy > point.dy)) &&
        (point.dx <
            (b.dx - a.dx) * (point.dy - a.dy) / (b.dy - a.dy) + a.dx);
    if (crosses) inside = !inside;
    j = i;
  }
  return inside;
}

Rect polygonBounds(List<Offset> polygon) {
  if (polygon.isEmpty) return Rect.zero;
  double minX = double.infinity;
  double minY = double.infinity;
  double maxX = double.negativeInfinity;
  double maxY = double.negativeInfinity;
  for (final Offset p in polygon) {
    minX = math.min(minX, p.dx);
    minY = math.min(minY, p.dy);
    maxX = math.max(maxX, p.dx);
    maxY = math.max(maxY, p.dy);
  }
  return Rect.fromLTRB(minX, minY, maxX, maxY);
}

bool _segmentsIntersect(Offset a, Offset b, Offset c, Offset d) {
  double cross(Offset o, Offset p, Offset q) =>
      (p.dx - o.dx) * (q.dy - o.dy) - (p.dy - o.dy) * (q.dx - o.dx);
  final double d1 = cross(a, b, c);
  final double d2 = cross(a, b, d);
  final double d3 = cross(c, d, a);
  final double d4 = cross(c, d, b);
  if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
      ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) {
    return true;
  }
  bool onSegment(Offset p, Offset q, Offset r) {
    return q.dx >= math.min(p.dx, r.dx) - 1e-9 &&
        q.dx <= math.max(p.dx, r.dx) + 1e-9 &&
        q.dy >= math.min(p.dy, r.dy) - 1e-9 &&
        q.dy <= math.max(p.dy, r.dy) + 1e-9;
  }

  return (d1.abs() < 1e-9 && onSegment(a, c, b)) ||
      (d2.abs() < 1e-9 && onSegment(a, d, b)) ||
      (d3.abs() < 1e-9 && onSegment(c, a, d)) ||
      (d4.abs() < 1e-9 && onSegment(c, b, d));
}

/// İki dikdörtgenin (kenarlar dahil) kesişip kesişmediği.
bool rectsOverlap(Rect a, Rect b) {
  return a.left <= b.right &&
      a.right >= b.left &&
      a.top <= b.bottom &&
      a.bottom >= b.top;
}

/// Poligon dikdörtgenle kesişiyor mu? (köşe içeride, kenar kesişimi veya
/// dikdörtgen köşesi poligon içinde.)
bool polygonIntersectsRect(List<Offset> polygon, Rect rect) {
  if (polygon.length < 3) return false;
  final Rect pBounds = polygonBounds(polygon);
  if (!rectsOverlap(pBounds, rect)) return false;
  for (final Offset p in polygon) {
    if (rect.contains(p)) return true;
    if (p.dx >= rect.left - 1e-9 &&
        p.dx <= rect.right + 1e-9 &&
        p.dy >= rect.top - 1e-9 &&
        p.dy <= rect.bottom + 1e-9) {
      return true;
    }
  }
  if (rectOverlapInterior(rect, pBounds) &&
      pointInPolygon(rect.center, polygon)) {
    return true;
  }
  for (final Offset corner in <Offset>[
    rect.topLeft,
    rect.topRight,
    rect.bottomRight,
    rect.bottomLeft,
  ]) {
    if (pointInPolygon(corner, polygon)) return true;
  }
  final List<Offset> rectCorners = <Offset>[
    rect.topLeft,
    rect.topRight,
    rect.bottomRight,
    rect.bottomLeft,
  ];
  for (int i = 0; i < polygon.length; i++) {
    final Offset a = polygon[i];
    final Offset b = polygon[(i + 1) % polygon.length];
    for (int j = 0; j < 4; j++) {
      if (_segmentsIntersect(a, b, rectCorners[j], rectCorners[(j + 1) % 4])) {
        return true;
      }
    }
  }
  return false;
}

/// Kesişimin iç alanı var mı (sadece kenara değmesin)?
bool rectOverlapInterior(Rect a, Rect b) {
  return a.left < b.right &&
      a.right > b.left &&
      a.top < b.bottom &&
      a.bottom > b.top;
}

/// Noktanın poligon kenarlarına en kısa uzaklığı (test/yardımcı).
double distanceToPolygonEdge(Offset point, List<Offset> polygon) {
  if (polygon.length < 2) return double.infinity;
  double best = double.infinity;
  for (int i = 0; i < polygon.length; i++) {
    final Offset a = polygon[i];
    final Offset b = polygon[(i + 1) % polygon.length];
    best = math.min(
      best,
      math.sqrt(distanceSquaredToSegment(point, a, b)),
    );
  }
  return best;
}
