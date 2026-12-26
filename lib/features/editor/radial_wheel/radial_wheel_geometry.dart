import 'dart:math' as math;

import 'package:flutter/animation.dart';

import 'radial_wheel_models.dart';

/// Hızlı araç tekeri ölçüleri.
abstract final class RadialWheelMetrics {
  /// Taşınabilir kalem düğmesi.
  static const double triggerSize = 54;
  static const double triggerBottomInset = 14;

  /// Tuval kenarlarına bırakılan güvenli boşluk.
  static const double canvasMargin = 8;

  /// Teker üzerindeki yuvarlak düğme ve merkez daire.
  static const double buttonSize = 46;
  static const double hubSize = 88;

  /// Merkez ile düğme merkezleri arasındaki mesafe.
  static const double minRadius = 88;
  static const double maxRadius = 120;
  static const double wheelPadding = 10;

  /// Teker ile yardımcı panel arasındaki boşluk.
  static const double panelGap = 12;
}

/// Teker yörünge yarıçapı: tuvalin en kısa kenarına göre uyarlanır.
double radialWheelRadius(Size canvas) {
  final double bySpace =
      canvas.shortestSide / 2 -
      RadialWheelMetrics.buttonSize / 2 -
      RadialWheelMetrics.wheelPadding -
      RadialWheelMetrics.canvasMargin;
  return bySpace.clamp(
    RadialWheelMetrics.minRadius,
    RadialWheelMetrics.maxRadius,
  );
}

/// Teker zemin dairesinin yarıçapı (düğmeler + kenar payı).
double radialWheelExtent(Size canvas) =>
    radialWheelRadius(canvas) +
    RadialWheelMetrics.buttonSize / 2 +
    RadialWheelMetrics.wheelPadding;

/// Tetikleyicinin varsayılan dikey konumu: tuvalin sağ altı.
double defaultTriggerTop(Size canvas) => math.max(
  RadialWheelMetrics.canvasMargin,
  canvas.height -
      RadialWheelMetrics.triggerSize -
      RadialWheelMetrics.triggerBottomInset,
);

/// Tetikleyiciyi tuvalin dikey sınırları içinde tutar.
double clampTriggerTop(double top, Size canvas) => top.clamp(
  RadialWheelMetrics.canvasMargin,
  math.max(
    RadialWheelMetrics.canvasMargin,
    canvas.height -
        RadialWheelMetrics.triggerSize -
        RadialWheelMetrics.canvasMargin,
  ),
);

/// Sağ kenara yaslı tetikleyicinin merkezi.
Offset radialTriggerCenter(Size canvas, double top) => Offset(
  canvas.width - RadialWheelMetrics.triggerSize / 2,
  top + RadialWheelMetrics.triggerSize / 2,
);

/// Teker merkezini tüm düğmeleriyle birlikte tuvalin içinde tutar.
Offset clampRadialWheelCenter(Offset center, Size canvas, double extent) {
  const double margin = RadialWheelMetrics.canvasMargin;
  final double minX = extent + margin;
  final double maxX = canvas.width - extent - margin;
  final double minY = extent + margin;
  final double maxY = canvas.height - extent - margin;
  final double x = maxX >= minX
      ? center.dx.clamp(minX, maxX)
      : canvas.width / 2;
  final double y = maxY >= minY
      ? center.dy.clamp(minY, maxY)
      : canvas.height / 2;
  return Offset(x, y);
}

/// Teker ilk açıldığında tetikleyicinin solunda, tuval içinde konumlanır.
Offset defaultRadialWheelCenter({
  required Size canvas,
  required Offset triggerCenter,
}) {
  final double extent = radialWheelExtent(canvas);
  final Offset anchored = Offset(
    triggerCenter.dx - extent - RadialWheelMetrics.panelGap,
    triggerCenter.dy,
  );
  return clampRadialWheelCenter(anchored, canvas, extent);
}

/// Düğmenin merkezden bakılan açısı (radyan, ekran koordinatı: 0 sağ, +aşağı).
double radialSlotAngle(RadialWheelSlot slot) => switch (slot) {
  RadialWheelSlot.undo => -3 * math.pi / 4,
  RadialWheelSlot.redo => -math.pi / 4,
  RadialWheelSlot.width => math.pi,
  RadialWheelSlot.color => 0,
  RadialWheelSlot.presets => 3 * math.pi / 4,
  RadialWheelSlot.penEraser => math.pi / 4,
};

/// Açılış animasyonunda tek bir düğmenin anlık hareketi.
class RadialSlotMotion {
  const RadialSlotMotion({
    required this.distance,
    required this.opacity,
    required this.scale,
  });

  /// 0 (merkezde) -> 1 (yörüngede); yaylanma için hafifçe 1'i aşabilir.
  final double distance;
  final double opacity;
  final double scale;
}

/// Kademeli yaylanma: düğmeler merkezden dışarı doğru sırayla fırlar.
RadialSlotMotion radialSlotMotion(double t, int index) {
  final double start = 0.06 + index * 0.05;
  const double span = 0.58;
  final double raw = ((t - start) / span).clamp(0.0, 1.0);
  final double eased = Curves.easeOutBack.transform(raw);
  return RadialSlotMotion(
    distance: eased,
    opacity: Curves.easeOut.transform(raw),
    scale: 0.6 + 0.4 * eased,
  );
}

/// Yardımcı paneli tekerin altına, sığmazsa üstüne; her durumda tuval içine
/// yerleştirir.
Rect radialPanelRect({
  required Size canvas,
  required Offset wheelCenter,
  required Size panelSize,
}) {
  final double radius = radialWheelRadius(canvas);
  const double half = RadialWheelMetrics.buttonSize / 2;
  const double gap = RadialWheelMetrics.panelGap;
  const double margin = RadialWheelMetrics.canvasMargin;
  final side = radius + half + gap;
  final right = wheelCenter.dx + side;
  final leftSide = wheelCenter.dx - side - panelSize.width;
  if (right + panelSize.width <= canvas.width - margin || leftSide >= margin) {
    return Rect.fromLTWH(
      right + panelSize.width <= canvas.width - margin ? right : leftSide,
      (wheelCenter.dy - panelSize.height / 2).clamp(
        margin,
        math.max(margin, canvas.height - panelSize.height - margin),
      ),
      panelSize.width,
      panelSize.height,
    );
  }
  final double belowTop = wheelCenter.dy + radius + half + gap;
  final double aboveTop =
      wheelCenter.dy - radius - half - gap - panelSize.height;
  double top;
  if (belowTop + panelSize.height <= canvas.height - margin) {
    top = belowTop;
  } else if (aboveTop >= margin) {
    top = aboveTop;
  } else {
    top = (canvas.height - panelSize.height) / 2;
  }
  top = top.clamp(
    margin,
    math.max(margin, canvas.height - panelSize.height - margin),
  );
  final double left = (wheelCenter.dx - panelSize.width / 2).clamp(
    margin,
    math.max(margin, canvas.width - panelSize.width - margin),
  );
  return Rect.fromLTWH(left, top, panelSize.width, panelSize.height);
}
