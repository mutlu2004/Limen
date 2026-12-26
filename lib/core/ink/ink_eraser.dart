/// Silgi geometrisi: nokta/çizgi yakınlığı ve hassas silgiyle çizgi bölme.
///
/// Tüm fonksiyonlar sayfa mantıksal koordinatlarında çalışır; UI ölçeğinden
/// bağımsızdır.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'ink_codec.dart';

/// `p` noktasının `a`–`b` doğru parçasına en kısa uzaklığının karesi.
double distanceSquaredToSegment(Offset p, Offset a, Offset b) {
  final double dx = b.dx - a.dx;
  final double dy = b.dy - a.dy;
  final double lenSq = dx * dx + dy * dy;
  if (lenSq <= 1e-9) {
    final double px = p.dx - a.dx;
    final double py = p.dy - a.dy;
    return px * px + py * py;
  }
  double t = ((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / lenSq;
  t = t.clamp(0.0, 1.0);
  final double projX = a.dx + t * dx;
  final double projY = a.dy + t * dy;
  final double ex = p.dx - projX;
  final double ey = p.dy - projY;
  return ex * ex + ey * ey;
}

/// Noktanın silgi yolu (polyline) üzerinde `radius` içinde olup olmadığı.
bool pointNearPath(Offset point, List<Offset> path, double radius) {
  if (path.isEmpty) return false;
  final double r2 = radius * radius;
  if (path.length == 1) {
    final double dx = point.dx - path.first.dx;
    final double dy = point.dy - path.first.dy;
    return dx * dx + dy * dy <= r2;
  }
  for (int i = 0; i < path.length - 1; i++) {
    if (distanceSquaredToSegment(point, path[i], path[i + 1]) <= r2) {
      return true;
    }
  }
  return false;
}

/// Bir mürekkep çizgisinin silgi yoluna `radius` kadar yaklaşıp yaklaşmadığı.
bool inkNearPath(Float32List ink, List<Offset> path, double radius) {
  final int count = ink.length ~/ kInkStride;
  if (count == 0 || path.isEmpty) return false;
  // Önce noktaları kaba kutuyla ele, sonra uzun parçaları örnekle.
  double minX = double.infinity, minY = double.infinity;
  double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
  for (final Offset p in path) {
    minX = math.min(minX, p.dx);
    minY = math.min(minY, p.dy);
    maxX = math.max(maxX, p.dx);
    maxY = math.max(maxY, p.dy);
  }
  bool inBox(Offset p) =>
      p.dx >= minX - radius &&
      p.dx <= maxX + radius &&
      p.dy >= minY - radius &&
      p.dy <= maxY + radius;
  for (int i = 0; i < count; i++) {
    final double x = ink[i * kInkStride];
    final double y = ink[i * kInkStride + 1];
    if (inBox(Offset(x, y)) && pointNearPath(Offset(x, y), path, radius)) {
      return true;
    }
  }
  // Noktalar arası uzun parçalar silgi yolunu kesebilir; segment örnekle.
  final double step = math.max(radius * 0.5, 0.75);
  for (int i = 0; i < count - 1; i++) {
    final Offset a = Offset(ink[i * kInkStride], ink[i * kInkStride + 1]);
    final Offset b = Offset(
      ink[(i + 1) * kInkStride],
      ink[(i + 1) * kInkStride + 1],
    );
    if (math.max(a.dx, b.dx) < minX - radius ||
        math.min(a.dx, b.dx) > maxX + radius ||
        math.max(a.dy, b.dy) < minY - radius ||
        math.min(a.dy, b.dy) > maxY + radius) {
      continue;
    }
    final double len = (b - a).distance;
    final int steps = math.max(1, (len / step).ceil());
    for (int s = 1; s < steps; s++) {
      final Offset p = Offset.lerp(a, b, s / steps)!;
      if (inBox(p) && pointNearPath(p, path, radius)) return true;
    }
  }
  return false;
}

/// Hassas silgiyle çizgiyi temizler.
///
/// Silgi yoluna yakın örnekleri atar; kalan parçaları ayrı polyline'lara
/// böler. Çizgi silgiyle kesişmiyorsa `null` döner (değişiklik yok).
List<Float32List>? splitInkByEraser(
  Float32List ink,
  List<Offset> eraserPath,
  double radius,
) {
  final int count = ink.length ~/ kInkStride;
  if (count == 0 || eraserPath.isEmpty) return null;
  if (!inkNearPath(ink, eraserPath, radius)) return null;

  final double step = math.max(radius * 0.5, 0.75);
  final List<List<double>> runs = <List<double>>[];
  List<double>? current;

  void emit(double x, double y, double pressure, double tMs) {
    final Offset p = Offset(x, y);
    if (pointNearPath(p, eraserPath, radius)) {
      if (current != null && current!.length >= kInkStride) {
        runs.add(current!);
      }
      current = null;
      return;
    }
    current ??= <double>[];
    current!.addAll(<double>[x, y, pressure, tMs]);
  }

  if (count == 1) {
    emit(ink[0], ink[1], ink[2], ink[3]);
  } else {
    for (int i = 0; i < count; i++) {
      final double x0 = ink[i * kInkStride];
      final double y0 = ink[i * kInkStride + 1];
      final double p0 = ink[i * kInkStride + 2];
      final double t0 = ink[i * kInkStride + 3];
      if (i == count - 1) {
        emit(x0, y0, p0, t0);
        break;
      }
      final double x1 = ink[(i + 1) * kInkStride];
      final double y1 = ink[(i + 1) * kInkStride + 1];
      final double p1 = ink[(i + 1) * kInkStride + 2];
      final double t1 = ink[(i + 1) * kInkStride + 3];
      final double len = math.sqrt(
        (x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0),
      );
      final int steps = math.max(1, (len / step).ceil());
      for (int s = 0; s < steps; s++) {
        final double t = s / steps;
        emit(
          x0 + (x1 - x0) * t,
          y0 + (y1 - y0) * t,
          p0 + (p1 - p0) * t,
          t0 + (t1 - t0) * t,
        );
      }
    }
    // Son noktayı da ekle.
    final int last = (count - 1) * kInkStride;
    emit(ink[last], ink[last + 1], ink[last + 2], ink[last + 3]);
  }
  if (current != null && current!.length >= kInkStride) {
    runs.add(current!);
  }
  return runs
      .map((List<double> run) => Float32List.fromList(run))
      .toList(growable: false);
}
