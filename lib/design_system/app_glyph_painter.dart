import 'dart:math' as math;

import 'package:flutter/material.dart';

/// `phosphor_flutter` içinde birebir karşılığı olmayan kırtasiye ikonları.
enum AppGlyph { tape, lasso, dabEraser }

/// 24 px tuvalde 1.6 px, yuvarlak uç ve birleşimli ince çizgi ikonlar.
///
/// Phosphor Light ikonlarıyla aynı optik ağırlığı korumak için çizim 24'lük
/// tasarım ızgarasında yapılır ve hedef boyuta orantılı ölçeklenir.
class AppGlyphPainter extends CustomPainter {
  const AppGlyphPainter({required this.glyph, required this.color});

  final AppGlyph glyph;
  final Color color;

  static const double designSize = 24;
  static const double strokeWidth = 1.6;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = size.shortestSide;
    if (side <= 0) return;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side / designSize);
    final Paint line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    switch (glyph) {
      case AppGlyph.tape:
        _paintTape(canvas, line);
      case AppGlyph.lasso:
        _paintLasso(canvas, line);
      case AppGlyph.dabEraser:
        _paintDabEraser(canvas, line);
    }
    canvas.restore();
  }

  /// Bant rulosu: dış/ iç halka ve sol alta uzanan yapışkan şerit.
  void _paintTape(Canvas canvas, Paint line) {
    const Offset center = Offset(13.6, 10.0);
    canvas.drawCircle(center, 5.6, line);
    canvas.drawCircle(center, 2.1, line);
    final Path strip = Path()
      ..moveTo(9.05, 13.26)
      ..lineTo(4.2, 18.15)
      ..lineTo(6.55, 20.1)
      ..lineTo(11.5, 15.15);
    canvas.drawPath(strip, line);
  }

  /// Kement: hafif basık ilmek, düğüm ve aşağı sarkan ip ucu.
  void _paintLasso(Canvas canvas, Paint line) {
    final Path loop = Path()
      ..moveTo(12.1, 4.6)
      ..cubicTo(7.4, 4.6, 4.3, 7.6, 4.3, 11.0)
      ..cubicTo(4.3, 14.3, 7.5, 16.7, 12.0, 16.7)
      ..cubicTo(16.6, 16.7, 19.8, 14.3, 19.8, 10.9)
      ..cubicTo(19.8, 7.5, 16.7, 4.6, 12.1, 4.6)
      ..close();
    canvas.drawPath(loop, line);
    canvas.drawCircle(const Offset(7.35, 16.25), 1.45, line);
    final Path tail = Path()
      ..moveTo(6.35, 17.3)
      ..cubicTo(5.5, 18.4, 4.5, 19.4, 3.3, 20.2);
    canvas.drawPath(tail, line);
  }

  /// Darbe silgisi: eğik silgi gövdesi, yüzey çizgisi ve temas izleri.
  void _paintDabEraser(Canvas canvas, Paint line) {
    canvas.save();
    canvas.translate(11.2, 9.8);
    canvas.rotate(-0.62);
    final RRect body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 12.6, height: 6.4),
      const Radius.circular(1.7),
    );
    canvas.drawRRect(body, line);
    canvas.drawLine(
      const Offset(2.4, -3.2),
      const Offset(2.4, 3.2),
      line,
    );
    canvas.restore();
    canvas.drawLine(const Offset(4.6, 20.1), const Offset(19.0, 20.1), line);
    final double tick = math.pi / 2;
    canvas.drawLine(
      Offset(13.7, 15.0),
      Offset(13.7 + 1.6 * math.cos(tick - 0.25), 15.0 + 1.6 * math.sin(tick - 0.25)),
      line,
    );
    canvas.drawLine(
      Offset(16.6, 14.3),
      Offset(16.6 + 1.6 * math.cos(tick + 0.2), 14.3 + 1.6 * math.sin(tick + 0.2)),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant AppGlyphPainter oldDelegate) {
    return oldDelegate.glyph != glyph || oldDelegate.color != color;
  }
}
