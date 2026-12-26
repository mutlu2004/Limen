/// Mürekkep noktaları için ikili kodlama.
///
/// `page_objects.ink` sütunu little-endian float32 dörtlüleri
/// `[x, y, pressure, t_ms]` olarak saklar. Koordinatlar sayfa mantıksal
/// birimindedir (pt); `t_ms` çizgi başlangıcına göre milisaniyedir.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

/// Kodlanmış mürekkep dörtlüsünün bileşen sayısı.
const int kInkStride = 4;

/// Tek bir çizgi noktası.
class InkPoint {
  const InkPoint({
    required this.x,
    required this.y,
    required this.pressure,
    required this.tMs,
  });

  final double x;
  final double y;
  final double pressure;
  final double tMs;

  Offset get offset => Offset(x, y);
}

/// Nokta listesini `Float32List` dörtlülerine çevirir.
Float32List encodeInkPoints(Iterable<InkPoint> points) {
  final List<InkPoint> list = points.toList(growable: false);
  final Float32List out = Float32List(list.length * kInkStride);
  for (int i = 0; i < list.length; i++) {
    final int base = i * kInkStride;
    final InkPoint p = list[i];
    out[base] = p.x;
    out[base + 1] = p.y;
    out[base + 2] = p.pressure;
    out[base + 3] = p.tMs;
  }
  return out;
}

/// `Float32List` dörtlülerini little-endian BLOB baytlarına çevirir.
Uint8List inkToBytes(Float32List ink) {
  final ByteData data = ByteData(ink.length * 4);
  for (int i = 0; i < ink.length; i++) {
    data.setFloat32(i * 4, ink[i], Endian.little);
  }
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

/// Little-endian BLOB baytlarını `Float32List` dörtlülerine çözer.
Float32List inkFromBytes(Uint8List bytes) {
  final int count = bytes.length ~/ 4;
  final ByteData data = ByteData.sublistView(bytes);
  final Float32List out = Float32List(count);
  for (int i = 0; i < count; i++) {
    out[i] = data.getFloat32(i * 4, Endian.little);
  }
  return out;
}

/// Dörtlüleri nokta listesine açar.
List<InkPoint> decodeInkPoints(Float32List ink) {
  final int count = ink.length ~/ kInkStride;
  return List<InkPoint>.generate(count, (int i) {
    final int base = i * kInkStride;
    return InkPoint(
      x: ink[base].toDouble(),
      y: ink[base + 1].toDouble(),
      pressure: ink[base + 2].toDouble(),
      tMs: ink[base + 3].toDouble(),
    );
  }, growable: false);
}

/// Mürekkebin sayfa koordinatlarındaki sınır kutusu. Boşsa sıfır dikdörtgen.
Rect inkBounds(Float32List ink) {
  final int count = ink.length ~/ kInkStride;
  if (count == 0) return Rect.zero;
  double minX = double.infinity;
  double minY = double.infinity;
  double maxX = double.negativeInfinity;
  double maxY = double.negativeInfinity;
  for (int i = 0; i < count; i++) {
    final double x = ink[i * kInkStride];
    final double y = ink[i * kInkStride + 1];
    minX = math.min(minX, x);
    minY = math.min(minY, y);
    maxX = math.max(maxX, x);
    maxY = math.max(maxY, y);
  }
  return Rect.fromLTRB(minX, minY, maxX, maxY);
}
