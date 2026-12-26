import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/ink/graphite.dart';
import '../../core/ink/ink_path.dart';

/// Kurşun kalem panelindeki dokulu (grenli) çizgi önizlemesi.
class PencilPreviewPainter extends CustomPainter {
  const PencilPreviewPainter({
    required this.color,
    required this.width,
    this.dashed = false,
  });

  final Color color;
  final double width;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 8 || size.height <= 8) return;
    final double pad = size.width * 0.06;
    final double span = size.width - pad * 2;
    final double base = size.height * 0.52;
    final double amp = size.height * 0.24;
    final strokeWidth = (width * 2.8 + 1.2).clamp(2.0, size.height * .48);
    final Path ghost = Path();
    final Paint core = Paint()
      ..color = color.withValues(alpha: .86)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    applyGraphite(core);
    double yAt(double t) {
      final double wave =
          -math.sin(t * math.pi * 2) * 0.5 - math.cos(t * math.pi) * 0.5;
      return base - wave * amp;
    }

    ghost.moveTo(pad, yAt(0));
    for (int i = 1; i <= 64; i++) {
      final double t = i / 64;
      ghost.lineTo(pad + span * t, yAt(t));
    }
    if (dashed) {
      drawDashedPath(canvas, ghost, core, dashLength: 12, gapLength: 6);
    } else {
      canvas.drawPath(ghost, core);
    }
  }

  @override
  bool shouldRepaint(covariant PencilPreviewPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.width != width ||
        oldDelegate.dashed != dashed;
  }
}

/// Bant panelindeki yarı saydam şerit önizlemesi.
class TapePreviewPainter extends StatelessWidget {
  const TapePreviewPainter({
    super.key,
    required this.color,
    required this.width,
    required this.opacity,
    this.straight = false,
  });

  final Color color;
  final double width;
  final double opacity;
  final bool straight;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: TapePreviewPainterDelegate(
        color: color,
        width: width,
        opacity: opacity,
        straight: straight,
      ),
    );
  }
}

class TapePreviewPainterDelegate extends CustomPainter {
  const TapePreviewPainterDelegate({
    required this.color,
    required this.width,
    required this.opacity,
    this.straight = false,
  });

  final Color color;
  final double width;
  final double opacity;
  final bool straight;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 8 || size.height <= 8) return;
    final double pad = size.width * 0.06;
    final double span = size.width - pad * 2;
    final double band = (size.height * 0.16 + width.clamp(8.0, 40.0) * 0.9)
        .clamp(16.0, size.height * 0.62);
    final double base = size.height * 0.52;
    final double amp = straight ? 0 : size.height * 0.14;
    final Path path = Path();
    for (int i = 0; i <= 48; i++) {
      final double t = i / 48;
      final double x = pad + span * t;
      final double wave = -math.sin(t * math.pi * 2) * amp;
      if (i == 0) {
        path.moveTo(x, base + wave);
      } else {
        path.lineTo(x, base + wave);
      }
    }
    canvas.save();
    canvas.clipPath(
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(pad, base - band / 2 - amp, span, band + amp * 2),
          const Radius.circular(4),
        ),
      ),
    );
    final Paint bandPaint = Paint()
      ..color = color.withValues(alpha: opacity.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = band
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, bandPaint);
    final Paint edge = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawPath(path, edge);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TapePreviewPainterDelegate oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.width != width ||
        oldDelegate.opacity != opacity ||
        oldDelegate.straight != straight;
  }
}
