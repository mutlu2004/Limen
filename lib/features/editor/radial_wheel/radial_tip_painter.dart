import 'package:flutter/material.dart';

/// Merkez dairede çizilen temiz uç türleri.
enum RadialTipKind { fountain, ballpoint, brush, pencil, highlighter }

/// Merkez dairedeki uç ve kısa örnek çizgi çizicisi.
class RadialTipPreviewPainter extends CustomPainter {
  const RadialTipPreviewPainter({
    required this.kind,
    required this.color,
    required this.width,
    required this.outline,
  });

  final RadialTipKind kind;
  final Color color;
  final double width;

  /// Açık zeminlerde beyaz mürekkebi görünür kılmak için kontur rengi.
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height * 0.40);
    final bool pale = color.computeLuminance() > 0.72;
    final Color ink = pale ? outline : color;
    final Paint stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint soft = Paint()
      ..color = color.withValues(alpha: pale ? 0.10 : 0.20)
      ..style = PaintingStyle.fill;
    final Paint solid = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (kind) {
      case RadialTipKind.fountain:
        _paintFountain(canvas, c, stroke, soft, solid, ink);
      case RadialTipKind.ballpoint:
        _paintBallpoint(canvas, c, stroke, soft, solid);
      case RadialTipKind.brush:
        _paintBrush(canvas, c, stroke, soft, solid);
      case RadialTipKind.pencil:
        _paintPencil(canvas, c, stroke, soft, ink);
      case RadialTipKind.highlighter:
        _paintHighlighter(canvas, c, stroke, soft);
    }
    _paintSwash(canvas, size, ink);
  }

  void _paintSwash(Canvas canvas, Size size, Color ink) {
    final double sw = (width * 0.45).clamp(1.6, 5.0);
    final Paint paint = Paint()
      ..color = ink.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round;
    final Path path = Path()
      ..moveTo(size.width * 0.15, size.height * 0.82)
      ..cubicTo(
        size.width * 0.36,
        size.height * 0.68,
        size.width * 0.56,
        size.height * 0.98,
        size.width * 0.85,
        size.height * 0.80,
      );
    canvas.drawPath(path, paint);
  }

  void _paintFountain(
    Canvas canvas,
    Offset c,
    Paint stroke,
    Paint soft,
    Paint solid,
    Color ink,
  ) {
    final RRect collar = RRect.fromRectAndRadius(
      Rect.fromLTWH(c.dx - 7.5, c.dy - 25, 15, 14),
      const Radius.circular(3),
    );
    canvas.drawRRect(collar, soft);
    canvas.drawRRect(collar, stroke);
    final Path nib = Path()
      ..moveTo(c.dx - 8, c.dy - 11)
      ..lineTo(c.dx + 8, c.dy - 11)
      ..lineTo(c.dx + 6, c.dy + 2)
      ..lineTo(c.dx, c.dy + 12)
      ..lineTo(c.dx - 6, c.dy + 2)
      ..close();
    canvas.drawPath(nib, soft);
    canvas.drawPath(nib, stroke);
    canvas.drawLine(
      Offset(c.dx, c.dy - 2),
      Offset(c.dx, c.dy + 11),
      stroke..strokeWidth = 1.4,
    );
    canvas.drawCircle(Offset(c.dx, c.dy - 4.5), 1.9, Paint()..color = ink);
    canvas.drawLine(
      Offset(c.dx - 8, c.dy - 9),
      Offset(c.dx + 8, c.dy - 9),
      stroke..strokeWidth = 1.6,
    );
  }

  void _paintBallpoint(
    Canvas canvas,
    Offset c,
    Paint stroke,
    Paint soft,
    Paint solid,
  ) {
    final RRect shaft = RRect.fromRectAndRadius(
      Rect.fromLTWH(c.dx - 6, c.dy - 25, 12, 15),
      const Radius.circular(3),
    );
    canvas.drawRRect(shaft, soft);
    canvas.drawRRect(shaft, stroke);
    final Path cone = Path()
      ..moveTo(c.dx - 5.5, c.dy - 10)
      ..lineTo(c.dx + 5.5, c.dy - 10)
      ..lineTo(c.dx + 2.2, c.dy + 6)
      ..lineTo(c.dx - 2.2, c.dy + 6)
      ..close();
    canvas.drawPath(cone, soft);
    canvas.drawPath(cone, stroke);
    canvas.drawCircle(Offset(c.dx, c.dy + 8.5), 3.2, solid);
    canvas.drawCircle(Offset(c.dx, c.dy + 8.5), 3.2, stroke..strokeWidth = 1.4);
  }

  void _paintBrush(
    Canvas canvas,
    Offset c,
    Paint stroke,
    Paint soft,
    Paint solid,
  ) {
    final Paint handle = Paint()
      ..color = stroke.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(c.dx, c.dy - 26), Offset(c.dx, c.dy - 13), handle);
    final RRect ferrule = RRect.fromRectAndRadius(
      Rect.fromLTWH(c.dx - 7, c.dy - 14, 14, 9),
      const Radius.circular(2),
    );
    canvas.drawRRect(ferrule, soft);
    canvas.drawRRect(ferrule, stroke);
    final Path bristle = Path()
      ..moveTo(c.dx - 6.5, c.dy - 5)
      ..quadraticBezierTo(c.dx - 6, c.dy + 6, c.dx, c.dy + 14)
      ..quadraticBezierTo(c.dx + 6, c.dy + 6, c.dx + 6.5, c.dy - 5)
      ..close();
    canvas.drawPath(bristle, Paint()..color = color.withValues(alpha: 0.55));
    canvas.drawPath(bristle, stroke);
    final Paint hair = Paint()
      ..color = stroke.color.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(c.dx, c.dy - 2), Offset(c.dx, c.dy + 9), hair);
    canvas.drawLine(
      Offset(c.dx - 3, c.dy - 2),
      Offset(c.dx - 1.5, c.dy + 6),
      hair,
    );
    canvas.drawLine(
      Offset(c.dx + 3, c.dy - 2),
      Offset(c.dx + 1.5, c.dy + 6),
      hair,
    );
    canvas.drawCircle(Offset(c.dx, c.dy + 14), 2.2, solid);
  }

  void _paintPencil(
    Canvas canvas,
    Offset c,
    Paint stroke,
    Paint soft,
    Color ink,
  ) {
    final RRect body = RRect.fromRectAndRadius(
      Rect.fromLTWH(c.dx - 5.5, c.dy - 26, 11, 22),
      const Radius.circular(2),
    );
    canvas.drawRRect(body, soft);
    canvas.drawRRect(body, stroke);
    final Paint grain = Paint()
      ..color = stroke.color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(c.dx - 2, c.dy - 23),
      Offset(c.dx - 2, c.dy - 6),
      grain,
    );
    canvas.drawLine(
      Offset(c.dx + 2, c.dy - 23),
      Offset(c.dx + 2, c.dy - 6),
      grain,
    );
    final Path wood = Path()
      ..moveTo(c.dx - 5.5, c.dy - 4)
      ..lineTo(c.dx + 5.5, c.dy - 4)
      ..lineTo(c.dx, c.dy + 12)
      ..close();
    canvas.drawPath(wood, soft);
    canvas.drawPath(wood, stroke);
    final Path graphite = Path()
      ..moveTo(c.dx - 2.3, c.dy + 5.4)
      ..lineTo(c.dx + 2.3, c.dy + 5.4)
      ..lineTo(c.dx, c.dy + 12)
      ..close();
    canvas.drawPath(graphite, Paint()..color = ink);
  }

  void _paintHighlighter(Canvas canvas, Offset c, Paint stroke, Paint soft) {
    final RRect body = RRect.fromRectAndRadius(
      Rect.fromLTWH(c.dx - 7, c.dy - 26, 14, 19),
      const Radius.circular(3),
    );
    canvas.drawRRect(body, soft);
    canvas.drawRRect(body, stroke);
    final Path chisel = Path()
      ..moveTo(c.dx - 6.5, c.dy - 7)
      ..lineTo(c.dx + 6.5, c.dy - 7)
      ..lineTo(c.dx + 8.5, c.dy + 4)
      ..lineTo(c.dx - 1, c.dy + 10)
      ..lineTo(c.dx - 6.5, c.dy + 2)
      ..close();
    canvas.drawPath(chisel, Paint()..color = color.withValues(alpha: 0.60));
    canvas.drawPath(chisel, stroke);
    canvas.drawLine(
      Offset(c.dx - 6.5, c.dy - 1),
      Offset(c.dx + 7, c.dy - 1),
      Paint()
        ..color = stroke.color.withValues(alpha: 0.5)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant RadialTipPreviewPainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.color != color ||
        oldDelegate.width != width ||
        oldDelegate.outline != outline;
  }
}

/// Kalın bant / vurgulayıcı önizlemelerindeki örnek çizgi.
class RadialSwashPainter extends CustomPainter {
  const RadialSwashPainter({required this.color, required this.width});

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color.withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final Path path = Path()
      ..moveTo(size.width * 0.10, size.height * 0.76)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.48,
        size.width * 0.62,
        size.height * 0.96,
        size.width * 0.90,
        size.height * 0.64,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant RadialSwashPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.width != width;
  }
}
