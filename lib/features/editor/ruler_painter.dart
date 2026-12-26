import 'package:x_notebook/core/ui_text.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';

/// Cetvelin görünür yarı uzunluğu (uç tutamaçları ekran içinde kalır).
double rulerHalfLength(double width) => math.max(60.0, width / 2 - 8);

/// Cetvelin iki ucundan birinin ekran (yerel) konumu.
Offset rulerEndPoint({
  required Offset center,
  required double halfLength,
  required double angleDegrees,
  bool left = false,
}) {
  final double radians = angleDegrees * math.pi / 180;
  final double sign = left ? -1 : 1;
  return center +
      Offset(math.cos(radians), math.sin(radians)) * (halfLength * sign);
}

class RulerPainter extends CustomPainter {
  const RulerPainter({
    required this.center,
    required this.halfLength,
    required this.angleDegrees,
    required this.unitLabel,
    required this.surface,
    required this.border,
    required this.tick,
    required this.label,
    required this.accent,
    required this.handleFill,
  });

  final Offset center;
  final double halfLength;
  final double angleDegrees;
  final String unitLabel;
  final Color surface;
  final Color border;
  final Color tick;
  final Color label;
  final Color accent;
  final Color handleFill;

  @override
  void paint(Canvas canvas, Size size) {
    final double height = AppLayout.editorRulerHeight;
    final double unitPx = unitLabel == uiText('inç') ? 34 : 28;
    final double minor = unitPx / 5;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleDegrees * math.pi / 180);

    final Rect ruler = Rect.fromLTRB(
      -halfLength,
      -height / 2,
      halfLength,
      height / 2,
    );
    final Paint fill = Paint()..color = surface.withValues(alpha: 0.94);
    final Paint shadow = Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        ruler.shift(const Offset(0, 2)),
        const Radius.circular(3),
      ),
      shadow,
    );
    canvas.drawRect(ruler, fill);
    final Paint borderPaint = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(ruler, borderPaint);

    final Paint tickPaint = Paint()
      ..color = tick
      ..strokeWidth = 1;
    final int count = (halfLength / minor).ceil();
    final TextPainter textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    for (int i = -count; i <= count; i++) {
      final double x = i * minor;
      if (x.abs() > halfLength) continue;
      final bool major = i % 5 == 0;
      final double tickLength = major ? 14 : (i.isEven ? 8 : 5);
      canvas.drawLine(
        Offset(x, -height / 2),
        Offset(x, -height / 2 + tickLength),
        tickPaint,
      );
      canvas.drawLine(
        Offset(x, height / 2),
        Offset(x, height / 2 - tickLength),
        tickPaint,
      );
      if (major) {
        final String text = '${(i / 5).abs()}';
        textPainter.text = TextSpan(
          text: text,
          style: TextStyle(
            color: label,
            fontSize: 10,
            fontWeight: FontWeight.w500,
            height: 1,
            fontFamily: 'Inter',
          ),
        );
        textPainter.layout();
        final double tx = (x - textPainter.width / 2).clamp(
          -halfLength + 4,
          halfLength - textPainter.width - 4,
        );
        textPainter.paint(canvas, Offset(tx, -textPainter.height / 2));
      }
    }
    textPainter.dispose();

    // Uç tutamaçları: serbest döndürme için tutulabilir görsel ipuçları.
    for (final double sign in <double>[-1, 1]) {
      final Offset handle = Offset(sign * halfLength, 0);
      canvas.drawCircle(
        handle,
        13,
        Paint()..color = handleFill.withValues(alpha: 0.96),
      );
      canvas.drawCircle(
        handle,
        13,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final Paint grip = Paint()
        ..color = accent
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (final double dy in <double>[-4, 0, 4]) {
        canvas.drawLine(
          handle + Offset(-3.5, dy),
          handle + Offset(3.5, dy),
          grip,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant RulerPainter oldDelegate) {
    return oldDelegate.center != center ||
        oldDelegate.halfLength != halfLength ||
        oldDelegate.angleDegrees != angleDegrees ||
        oldDelegate.unitLabel != unitLabel ||
        oldDelegate.surface != surface ||
        oldDelegate.border != border ||
        oldDelegate.tick != tick ||
        oldDelegate.label != label ||
        oldDelegate.accent != accent ||
        oldDelegate.handleFill != handleFill;
  }
}
