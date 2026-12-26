/// Mürekkep noktalarından `Path` üretimi ve kesikli çizgi yardımcıları.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui'
    show
        Canvas,
        Color,
        Offset,
        Path,
        PathMetric,
        Paint,
        PaintingStyle,
        StrokeCap,
        StrokeJoin;

import 'ink_codec.dart';

/// `[x, y, pressure, tMs]` dörtlülerinden düzgünleştirilmiş (quadratic orta
/// noktalı) bir çizgi yolu kurar.
Path inkPathFromFlat(List<double> pts) {
  final int count = pts.length ~/ kInkStride;
  final Path path = Path();
  if (count == 0) return path;
  path.moveTo(pts[0], pts[1]);
  if (count == 1) return path;
  if (count == 2) {
    path.lineTo(pts[kInkStride], pts[kInkStride + 1]);
    return path;
  }
  for (int i = 1; i < count - 1; i++) {
    final int base = i * kInkStride;
    final int next = (i + 1) * kInkStride;
    final double x = pts[base];
    final double y = pts[base + 1];
    final double mx = (x + pts[next]) / 2;
    final double my = (y + pts[next + 1]) / 2;
    path.quadraticBezierTo(x, y, mx, my);
  }
  final int last = (count - 1) * kInkStride;
  path.lineTo(pts[last], pts[last + 1]);
  return path;
}

Path inkPathFromInk(Float32List ink) {
  final List<double> flat = List<double>.filled(ink.length, 0);
  for (int i = 0; i < ink.length; i++) {
    flat[i] = ink[i];
  }
  return inkPathFromFlat(flat);
}

/// Düz polyline'dan basit path (lazer / iz / serbest şekil).
Path polylinePath(List<Offset> points, {bool close = false}) {
  final Path path = Path();
  if (points.isEmpty) return path;
  path.moveTo(points.first.dx, points.first.dy);
  for (int i = 1; i < points.length; i++) {
    path.lineTo(points[i].dx, points[i].dy);
  }
  if (close) path.close();
  return path;
}

/// Kesikli çizgi: yol metriklerini parça parça çizer.
void drawDashedPath(
  Canvas canvas,
  Path path,
  Paint paint, {
  double dashLength = 9,
  double gapLength = 6,
}) {
  for (final PathMetric metric in path.computeMetrics()) {
    double distance = 0;
    while (distance < metric.length) {
      final double end = math.min(distance + dashLength, metric.length);
      canvas.drawPath(metric.extractPath(distance, end), paint);
      distance = end + gapLength;
    }
  }
}

/// 32-bit ARGB rengi verilen alfa (0..1) ile çarparak `Color` üretir.
Color colorFromArgb(int argb, {double opacity = 1.0}) {
  final int alpha = (argb >> 24) & 0xFF;
  final int outAlpha = (alpha * opacity.clamp(0.0, 1.0)).round().clamp(0, 255);
  return Color((outAlpha << 24) | (argb & 0x00FFFFFF));
}

Paint inkPaint({
  required int color,
  required double width,
  required double opacity,
  bool filled = false,
}) {
  return Paint()
    ..color = colorFromArgb(color, opacity: opacity)
    ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;
}
