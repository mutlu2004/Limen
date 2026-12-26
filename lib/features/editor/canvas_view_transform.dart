import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import 'package:flutter/widgets.dart' show Matrix4;

/// Tuvalin görünüm dönüşümü: yakınlaştırma, iki parmak kaydırma ve serbest
/// döndürmeyi tek bir 2B benzerlik matrisinde (`Matrix4`) tutar.
///
/// Matris, görünüm alanı (viewport) koordinatlarını tuvalin düzen (layout)
/// koordinatlarına eşler. Kalem girişlerinde ters dönüşüm için
/// [Matrix4.inverted] kullanılır.
class CanvasViewTransform {
  CanvasViewTransform({this.viewportSize = Size.zero});

  static const double minScale = 0.5;

  /// 1:1 A4 görünümü küçük ekranlarda 3'ün üzerinde yakınlaştırma gerektirebilir.
  static const double maxScale = 32.0;
  static const double rotationSnapTolerance = 3 * math.pi / 180;

  Matrix4 _matrix = Matrix4.identity();

  /// Görünüm alanı boyutu (yakınlaştırma düğmelerinin merkez pivotu için).
  Size viewportSize;

  /// Kopyasını döndürür; çağıran tarafın matrisi yanlışlıkla değiştirmesini
  /// engeller.
  Matrix4 get matrix => _matrix.clone();

  /// Ters dönüşüm matrisi (görünüm alanı -> tuval düzeni).
  Matrix4 get inverseMatrix => Matrix4.inverted(_matrix);

  /// Görünüm alanında bir noktayı tuvalin döndürülmemiş/ölçeklenmemiş
  /// koordinatına çevirir (kalem girişi hizalama yardımcısı).
  Offset viewportToContent(Offset viewportPoint) {
    final Matrix4 inv = Matrix4.inverted(_matrix);
    final double x =
        inv.entry(0, 0) * viewportPoint.dx +
        inv.entry(0, 1) * viewportPoint.dy +
        inv.entry(0, 3);
    final double y =
        inv.entry(1, 0) * viewportPoint.dx +
        inv.entry(1, 1) * viewportPoint.dy +
        inv.entry(1, 3);
    return Offset(x, y);
  }

  /// Tuval düzen koordinatını görünüm alanına eşler.
  Offset contentToViewport(Offset contentPoint) {
    final double x =
        _matrix.entry(0, 0) * contentPoint.dx +
        _matrix.entry(0, 1) * contentPoint.dy +
        _matrix.entry(0, 3);
    final double y =
        _matrix.entry(1, 0) * contentPoint.dx +
        _matrix.entry(1, 1) * contentPoint.dy +
        _matrix.entry(1, 3);
    return Offset(x, y);
  }

  double get scale {
    final double a = _matrix.entry(0, 0);
    final double b = _matrix.entry(1, 0);
    return math.sqrt(a * a + b * b);
  }

  /// Saat yönünde radyan cinsinden toplam dönüş açısı.
  double get rotation => math.atan2(_matrix.entry(1, 0), _matrix.entry(0, 0));

  /// Görünüm alanı kaydırması (dönüşümün orijini nereye taşıdığı).
  Offset get translation => Offset(_matrix.entry(0, 3), _matrix.entry(1, 3));

  bool get isIdentity => _matrix == Matrix4.identity();

  void reset() {
    _matrix = Matrix4.identity();
  }

  /// Mutlak görünüm matrisini (ör. 1:1 A4 animasyonu) doğrudan uygular.
  void setMatrix(Matrix4 matrix) {
    _matrix = matrix.clone();
  }

  /// Görünüm alanının ortası etrafında [factor] kadar yakınlaştırır.
  void zoomBy(double factor) {
    if (!factor.isFinite || factor <= 0) return;
    final double current = scale;
    if (current <= 0) return;
    final double target = (current * factor).clamp(minScale, maxScale);
    if ((target - current).abs() < 1e-9) return;
    final double applied = target / current;
    final Offset center = Offset(
      viewportSize.width / 2,
      viewportSize.height / 2,
    );
    final Matrix4 step = _around(
      center,
      Matrix4.diagonal3Values(applied, applied, 1.0),
    );
    _matrix = step.multiplied(_matrix);
  }

  /// İki parmak hareketini başlangıç anındaki [startMatrix] üzerine uygular.
  ///
  /// Parmakların orta noktası kaydırma (pan), aralarındaki mesafe oranı
  /// yakınlaştırma, iki parmağı birleştiren doğrunun açı farkı serbest
  /// döndürmedir. Sonuç açı 0/90/180/270° yakınında (±3°) ise hafifçe
  /// kilitlenir.
  Matrix4 applyGesture({
    required Matrix4 startMatrix,
    required Offset startFocal,
    required Offset currentFocal,
    required double startDistance,
    required double currentDistance,
    required double startAngle,
    required double currentAngle,
  }) {
    final double startScale = _scaleOf(startMatrix);
    final double safeStartScale = startScale <= 0 ? 1.0 : startScale;
    final double rawFactor = currentDistance <= 0 || startDistance <= 0
        ? 1.0
        : currentDistance / startDistance;
    final double clampedScale = (safeStartScale * rawFactor).clamp(
      minScale,
      maxScale,
    );
    final double factor = clampedScale / safeStartScale;
    final double deltaAngle = currentAngle - startAngle;

    final Matrix4 rotationScale = Matrix4.identity()
      ..rotateZ(deltaAngle)
      ..multiply(Matrix4.diagonal3Values(factor, factor, 1.0));
    final Matrix4 gesture = Matrix4.identity()
      ..translateByDouble(currentFocal.dx, currentFocal.dy, 0, 1)
      ..multiply(rotationScale)
      ..translateByDouble(-startFocal.dx, -startFocal.dy, 0, 1);
    Matrix4 candidate = gesture.multiplied(startMatrix);

    final double totalAngle = _angleOf(candidate);
    final double? snapped = nearestCardinalAngle(totalAngle);
    if (snapped != null) {
      final double adjust = snapped - totalAngle;
      final Matrix4 correction = _around(
        currentFocal,
        Matrix4.identity()..rotateZ(adjust),
      );
      candidate = correction.multiplied(candidate);
    }
    _matrix = candidate;
    return candidate.clone();
  }

  /// Serbest bırakma anında açıyı yakındaki dik açıya oturtur.
  void snapRotation({Offset? pivot}) {
    final double angle = rotation;
    final double? snapped = nearestCardinalAngle(angle);
    if (snapped == null) return;
    final double adjust = snapped - angle;
    final Offset resolvedPivot =
        pivot ?? Offset(viewportSize.width / 2, viewportSize.height / 2);
    final Matrix4 correction = _around(
      resolvedPivot,
      Matrix4.identity()..rotateZ(adjust),
    );
    _matrix = correction.multiplied(_matrix);
  }

  /// Açı 0, 90, 180 veya 270 dereceye [rotationSnapTolerance] içindeyse
  /// hedef açıyı, değilse null döndürür.
  static double? nearestCardinalAngle(double radians) {
    const List<double> cardinals = <double>[
      0,
      math.pi / 2,
      math.pi,
      -math.pi / 2,
      -math.pi,
    ];
    double? best;
    double bestDelta = double.infinity;
    for (final double cardinal in cardinals) {
      final double delta = _shortestAngleDelta(radians, cardinal);
      if (delta.abs() < bestDelta) {
        bestDelta = delta.abs();
        best = cardinal;
      }
    }
    if (best == null || bestDelta > rotationSnapTolerance) return null;
    return best;
  }

  static double _shortestAngleDelta(double from, double to) {
    double delta = (to - from) % (2 * math.pi);
    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;
    return delta;
  }

  static double _scaleOf(Matrix4 m) {
    final double a = m.entry(0, 0);
    final double b = m.entry(1, 0);
    return math.sqrt(a * a + b * b);
  }

  static double _angleOf(Matrix4 m) => math.atan2(m.entry(1, 0), m.entry(0, 0));

  static Matrix4 _around(Offset pivot, Matrix4 inner) {
    final Matrix4 result = Matrix4.identity()
      ..translateByDouble(pivot.dx, pivot.dy, 0, 1)
      ..multiply(inner)
      ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1);
    return result;
  }
}
