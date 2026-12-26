/// Kalem uç türleri, basınç duyarlılığı ve çizgi stabilizasyonu için saf
/// hesaplamalar. UI'dan bağımsızdır; hem önizleme hem çizim motoru kullanır.
library;

import 'package:x_notebook/core/ui_text.dart';

import 'dart:math' as math;

import 'package:flutter/painting.dart'
    show Canvas, Color, Offset, Paint, PaintingStyle, StrokeCap, StrokeJoin;

/// Üç kalem ucu: dolma, tükenmez ve fırça.
enum PenType {
  fountain,
  ballpoint,
  brush;

  String get key => name;

  String get label => switch (this) {
    PenType.fountain => uiText('Dolma Kalem'),
    PenType.ballpoint => uiText('Tükenmez Kalem'),
    PenType.brush => uiText('Fırça Uçlu Kalem'),
  };

  static PenType fromKey(String? key) {
    for (final PenType type in PenType.values) {
      if (type.key == key) return type;
    }
    return PenType.brush;
  }
}

const PenType kDefaultPenType = PenType.brush;
const double kDefaultPressureSensitivity = 0.5;
const double kDefaultPenStabilization = 0.0;
const double kDefaultTipSharpness = 0.5;

/// Uç türüne göre basıncın çizgi kalınlığına etkisi.
///
/// Tükenmez uç neredeyse sabit kalır, dolma kalem orta tepki verir, fırça uç
/// basınçla belirgin biçimde kalınlaşıp incelir.
double penTypeStrength(PenType type) => switch (type) {
  PenType.fountain => 1.0,
  PenType.ballpoint => 0.38,
  PenType.brush => 2.0,
};

double _smooth(double t) {
  final double x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// Çizginin [t] (0..1) konumundaki normalize uç daralması.
///
/// [tipSharpness] yalnız dolma kalem ucunda etkilidir (0 = künt, 1 = sivri).
double _taper(PenType type, double t, double tipSharpness) {
  final double edge = math.min(t, 1 - t).clamp(0.0, 1.0);
  switch (type) {
    case PenType.fountain:
      final double sharp = tipSharpness.clamp(0.0, 1.0);
      final double minFactor = 0.82 - 0.60 * sharp;
      return minFactor + (1 - minFactor) * _smooth(edge / 0.09);
    case PenType.ballpoint:
      return 0.78 + 0.22 * _smooth(edge / 0.05);
    case PenType.brush:
      return 0.34 + 0.66 * _smooth(edge / 0.14);
  }
}

/// [t] konumunda, [pressure] (0..1) ve [sensitivity] (0..1) ile efektif kalınlık.
double penWidthAt({
  required PenType type,
  required double baseWidth,
  required double pressure,
  required double sensitivity,
  required double t,
  double tipSharpness = kDefaultTipSharpness,
}) {
  final double s = sensitivity.clamp(0.0, 1.0);
  final double p = pressure.clamp(0.0, 1.0);
  final double pressureTerm = (p - 0.5) * s;
  final double factor = 1 + pressureTerm * penTypeStrength(type);
  final double width = baseWidth * factor * _taper(type, t, tipSharpness);
  return math.max(0.35, width);
}

/// Kalem girdisini yumuşatır: stabilizasyon %0'da ham nokta, %100'de ağır
/// yumuşatma (yeni noktanın %15'i kadar ilerleme).
Offset stabilizeInkPoint({
  required Offset previous,
  required Offset raw,
  required double stabilization,
}) {
  final double s = stabilization.clamp(0.0, 1.0);
  if (s <= 0) return raw;
  final double alpha = 1 - s * 0.85;
  return Offset(
    previous.dx + (raw.dx - previous.dx) * alpha,
    previous.dy + (raw.dy - previous.dy) * alpha,
  );
}

/// Basınca göre değişen genişlikte çizgi çizer.
///
/// [flat] dörtlüleri `[x, y, pressure, tMs]` biçimindedir; [start] ilk
/// dörtlünün indeksidir (ör. ofsetli düz listeler için).
void paintPressureStroke(
  Canvas canvas,
  List<double> flat, {
  required PenType type,
  required double baseWidth,
  required double sensitivity,
  required Color color,
  int stride = 4,
  int start = 0,
  double tipSharpness = kDefaultTipSharpness,
}) {
  final int available = flat.length - start;
  if (available < stride) return;
  final int count = available ~/ stride;
  final Paint fill = Paint()
    ..color = color
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  final Paint stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  double widthAt(int index) {
    final int base = start + index * stride;
    final double t = count == 1 ? 0.5 : index / (count - 1);
    return penWidthAt(
      type: type,
      baseWidth: baseWidth,
      pressure: flat[base + 2],
      sensitivity: sensitivity,
      t: t,
      tipSharpness: tipSharpness,
    );
  }

  final double firstX = flat[start];
  final double firstY = flat[start + 1];
  double prevW = widthAt(0);
  if (count == 1) {
    canvas.drawCircle(Offset(firstX, firstY), prevW / 2, fill);
    return;
  }
  double prevX = firstX;
  double prevY = firstY;
  for (int i = 1; i < count; i++) {
    final int base = start + i * stride;
    final double x = flat[base];
    final double y = flat[base + 1];
    final double w = widthAt(i);
    if ((x - prevX).abs() > 1e-6 || (y - prevY).abs() > 1e-6) {
      stroke.strokeWidth = (prevW + w) / 2;
      canvas.drawLine(Offset(prevX, prevY), Offset(x, y), stroke);
      prevX = x;
      prevY = y;
    }
    prevW = w;
  }
}

/// Son iki örnek aralığı tutarlıysa en fazla 6 ms ve 4 sayfa birimi ilerle.
Offset? predictInkTip(List<double> points) {
  final i = points.length - 4;
  if (i < 8) return null;
  final dt = points[i + 3] - points[i - 1];
  final previousDt = points[i - 1] - points[i - 5];
  if (dt <= 0 || dt > 20 || previousDt <= 0 || previousDt > 20) return null;
  final delta = Offset(
    points[i] - points[i - 4],
    points[i + 1] - points[i - 3],
  );
  final prior = Offset(
    points[i - 4] - points[i - 8],
    points[i - 3] - points[i - 7],
  );
  final distance = delta.distance;
  final last = prior.distance;
  if (distance < 0.3 || last < 0.3 || distance / dt < 0.05) return null;
  final alignment =
      (delta.dx * prior.dx + delta.dy * prior.dy) / (distance * last);
  if (alignment < 0.9) return null;
  final speed = math.min(distance / dt, last / previousDt);
  return Offset(points[i], points[i + 1]) +
      delta * (math.min(4.0, speed * 6) / distance);
}

/// Fırçayı eğince temas alanı genişler. Ani basınç değişimlerini hafifçe süz.
double stylusPressure({
  required double pressure,
  required double maxPressure,
  required double tilt,
  required PenType type,
  double? previous,
}) {
  if (!pressure.isFinite || pressure <= 0) return previous ?? 0.5;
  final p =
      (pressure / (maxPressure.isFinite && maxPressure > 0 ? maxPressure : 1.0))
          .clamp(0.0, 1.0);
  final spread = type == PenType.brush && tilt.isFinite
      ? 0.16 * math.sin(tilt.clamp(0.0, math.pi / 2))
      : 0.0;
  final target = p + spread * (1 - p);
  return previous == null ? target : previous * 0.25 + target * 0.75;
}
