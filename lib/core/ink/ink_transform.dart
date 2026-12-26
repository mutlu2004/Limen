/// Mürekkep noktası dönüşümleri: taşıma, ölçekleme, döndürme.
///
/// Tüm koordinatlar sayfa mantıksal birimidir; basınç ve zaman değerleri
/// korunur.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

import 'ink_codec.dart';

Float32List translateInk(Float32List ink, Offset delta) {
  final Float32List out = Float32List(ink.length);
  for (int i = 0; i + 3 < ink.length; i += kInkStride) {
    out[i] = ink[i] + delta.dx;
    out[i + 1] = ink[i + 1] + delta.dy;
    out[i + 2] = ink[i + 2];
    out[i + 3] = ink[i + 3];
  }
  return out;
}

Float32List scaleInk(Float32List ink, double factor, Offset pivot) {
  final Float32List out = Float32List(ink.length);
  for (int i = 0; i + 3 < ink.length; i += kInkStride) {
    out[i] = pivot.dx + (ink[i] - pivot.dx) * factor;
    out[i + 1] = pivot.dy + (ink[i + 1] - pivot.dy) * factor;
    out[i + 2] = ink[i + 2];
    out[i + 3] = ink[i + 3];
  }
  return out;
}

Offset rotateOffset(Offset point, double radians) {
  final double c = math.cos(radians);
  final double s = math.sin(radians);
  return Offset(point.dx * c - point.dy * s, point.dx * s + point.dy * c);
}

/// Noktayı `center` etrafında `radians` kadar döndürür.
Offset rotateAround(Offset point, Offset center, double radians) {
  return rotateOffset(point - center, radians) + center;
}

/// Dikdörtgenin dört köşesi (sol üst, sağ üst, sağ alt, sol alt).
List<Offset> rectCorners(Rect rect) {
  return <Offset>[
    rect.topLeft,
    rect.topRight,
    rect.bottomRight,
    rect.bottomLeft,
  ];
}

/// Dikdörtgeni `center` etrafında döndürüp eksen hizalı sınır kutusunu döndürür.
Rect rotatedRectBounds(Rect rect, double radians, Offset? center) {
  if (radians == 0) return rect;
  final Offset pivot = center ?? rect.center;
  double minX = double.infinity;
  double minY = double.infinity;
  double maxX = double.negativeInfinity;
  double maxY = double.negativeInfinity;
  for (final Offset corner in rectCorners(rect)) {
    final Offset p = rotateAround(corner, pivot, radians);
    minX = math.min(minX, p.dx);
    minY = math.min(minY, p.dy);
    maxX = math.max(maxX, p.dx);
    maxY = math.max(maxY, p.dy);
  }
  return Rect.fromLTRB(minX, minY, maxX, maxY);
}

/// [Rect.fromLTRB]'in normalize edilmiş hali (negatif genişlik olmaz).
Rect normalizeRect(Rect rect) {
  return Rect.fromLTRB(
    math.min(rect.left, rect.right),
    math.min(rect.top, rect.bottom),
    math.max(rect.left, rect.right),
    math.max(rect.top, rect.bottom),
  );
}
