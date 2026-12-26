import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/ink/pen_engine.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/icons/app_icons.dart';

/// Kalem kartındaki canlı kalınlık önizleme eğrisi. Seçili uç türü, kalınlık
/// ve basınç duyarlılığı değiştikçe yeniden çizilir.
class PenPreviewPainter extends CustomPainter {
  const PenPreviewPainter({
    required this.penType,
    required this.baseWidth,
    required this.sensitivity,
    required this.color,
    this.dashed = false,
    this.sharpness = kDefaultTipSharpness,
  });

  final PenType penType;
  final double baseWidth;
  final double sensitivity;
  final Color color;
  final bool dashed;
  final double sharpness;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 8 || size.height <= 8) return;
    const int samples = 52;
    final double pad = size.width * 0.06;
    final double span = size.width - pad * 2;
    final double base = math.min(
      size.height * 0.46,
      5.2 * math.pow(baseWidth.clamp(0.1, 14.0), 0.84).toDouble(),
    );
    final List<double> flat = <double>[];
    for (int i = 0; i < samples; i++) {
      final double t = i / (samples - 1);
      final double x = pad + span * t;
      // Referanstaki S eğrisi: hafif çukur → tepe → iniş.
      final double wave =
          -math.sin(t * math.pi * 2) * 0.5 - math.cos(t * math.pi) * 0.5;
      final double y = size.height * 0.52 - wave * size.height * 0.26;
      // Basınç profili: ortada artar, uçlarda azalır.
      final double pressure =
          0.18 + 0.82 * math.pow(math.sin(t * math.pi), 0.8);
      flat.addAll(<double>[x, y, pressure.clamp(0.0, 1.0), i * 16.0]);
    }
    if (dashed) {
      final Paint dash = Paint()
        ..color = color
        ..strokeWidth = base * (0.75 + sensitivity * 0.35)
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      for (int i = 0; i < samples - 1; i += 4) {
        canvas.drawLine(
          Offset(flat[i * 4], flat[i * 4 + 1]),
          Offset(flat[(i + 2) * 4], flat[(i + 2) * 4 + 1]),
          dash,
        );
      }
      return;
    }
    paintPressureStroke(
      canvas,
      flat,
      type: penType,
      baseWidth: base,
      sensitivity: sensitivity,
      tipSharpness: sharpness,
      color: color,
    );
  }

  @override
  bool shouldRepaint(covariant PenPreviewPainter oldDelegate) {
    return oldDelegate.penType != penType ||
        oldDelegate.baseWidth != baseWidth ||
        oldDelegate.sensitivity != sensitivity ||
        oldDelegate.color != color ||
        oldDelegate.dashed != dashed ||
        oldDelegate.sharpness != sharpness;
  }
}

/// Silgi boyutu düğmelerindeki dama desenli daire.
class EraserSizePreview extends StatelessWidget {
  const EraserSizePreview({
    super.key,
    required this.diameter,
    required this.selected,
    required this.ringColor,
  });

  final double diameter;
  final bool selected;
  final Color ringColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(diameter),
      painter: _EraserCirclePainter(selected: selected, ringColor: ringColor),
    );
  }
}

class _EraserCirclePainter extends CustomPainter {
  const _EraserCirclePainter({required this.selected, required this.ringColor});

  final bool selected;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double radius = size.shortestSide / 2;
    final Path circle = Path()
      ..addOval(Rect.fromCircle(center: c, radius: radius));
    canvas.save();
    canvas.clipPath(circle);
    const double cell = 5;
    final Paint light = Paint()..color = Colors.white;
    final Paint dark = Paint()..color = const Color(0xFFE3E3E3);
    canvas.drawRect(Rect.fromCircle(center: c, radius: radius), light);
    for (double y = c.dy - radius; y < c.dy + radius; y += cell) {
      for (double x = c.dx - radius; x < c.dx + radius; x += cell) {
        final int ix = ((x - (c.dx - radius)) / cell).floor();
        final int iy = ((y - (c.dy - radius)) / cell).floor();
        if ((ix + iy).isEven) {
          canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), dark);
        }
      }
    }
    canvas.restore();
    canvas.drawCircle(
      c,
      radius - (selected ? 2.5 : 2.0),
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 3.2 : 2.6,
    );
  }

  @override
  bool shouldRepaint(covariant _EraserCirclePainter oldDelegate) {
    return oldDelegate.selected != selected ||
        oldDelegate.ringColor != ringColor;
  }
}

/// Özel renk düğmesindeki kesikli çember + artı.
class DashedAddCircle extends StatelessWidget {
  const DashedAddCircle({super.key, required this.color, this.size = 24});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _DashedAddPainter(color: color),
    );
  }
}

class _DashedAddPainter extends CustomPainter {
  const _DashedAddPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.shortestSide / 2 - 1.5;
    final Paint dash = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    const int dashes = 10;
    for (int i = 0; i < dashes; i++) {
      final double start = i * 2 * math.pi / dashes;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        start,
        (2 * math.pi / dashes) * 0.58,
        false,
        dash,
      );
    }
    // Sağ üstte küçük artı rozeti.
    final Offset badge = Offset(c.dx + r * 0.68, c.dy - r * 0.68);
    canvas.drawCircle(badge, 5.2, Paint()..color = color);
    final Paint plus = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      badge - const Offset(2.4, 0),
      badge + const Offset(2.4, 0),
      plus,
    );
    canvas.drawLine(
      badge - const Offset(0, 2.4),
      badge + const Offset(0, 2.4),
      plus,
    );
  }

  @override
  bool shouldRepaint(covariant _DashedAddPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Kalem ucu türü için küçük ikon (karttaki üç seçenek).
class PenTypeGlyph extends StatelessWidget {
  const PenTypeGlyph({super.key, required this.type, this.size = 20});

  final PenType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color color = context.palette.text;
    final AppIconId icon = switch (type) {
      PenType.fountain => AppIconId.fountainPen,
      PenType.ballpoint => AppIconId.ballpointPen,
      PenType.brush => AppIconId.brushPen,
    };
    return AppIcon(icon, size: size, color: color);
  }
}
