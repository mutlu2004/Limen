import 'package:flutter/material.dart';

/// Kalınlık düğmesindeki üç çizgili glyph: ortadaki çizgi seçili kalınlığı
/// yansıtır, üst/alt çizgiler ince kalır.
class StrokeWidthGlyph extends StatelessWidget {
  const StrokeWidthGlyph({
    super.key,
    required this.thickness,
    required this.color,
    this.size = 22,
  });

  final double thickness;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StrokeWidthGlyphPainter(thickness: thickness, color: color),
      ),
    );
  }
}

class _StrokeWidthGlyphPainter extends CustomPainter {
  const _StrokeWidthGlyphPainter({
    required this.thickness,
    required this.color,
  });

  final double thickness;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double left = size.width * 0.14;
    final double right = size.width * 0.86;
    final double midY = size.height * 0.5;
    final Paint soft = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(left, midY - 6.5), Offset(right, midY - 6.5), soft);
    canvas.drawLine(Offset(left, midY + 6.5), Offset(right, midY + 6.5), soft);
    final Paint main = Paint()
      ..color = color
      ..strokeWidth = thickness.clamp(1.6, 7.0)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(left, midY), Offset(right, midY), main);
  }

  @override
  bool shouldRepaint(covariant _StrokeWidthGlyphPainter oldDelegate) {
    return oldDelegate.thickness != thickness || oldDelegate.color != color;
  }
}

/// Teker üzerindeki renk dairesi: içi aktif renkle dolu, halkası seçim
/// durumunu gösterir. Açık renkler (beyaz) konturla ayırt edilir.
class ColorDotGlyph extends StatelessWidget {
  const ColorDotGlyph({
    super.key,
    required this.argb,
    required this.ringColor,
    required this.borderColor,
    this.selected = false,
    this.size = 22,
  });

  final int argb;
  final Color ringColor;
  final Color borderColor;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color(argb),
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? ringColor : borderColor.withValues(alpha: 0.75),
          width: selected ? 2.4 : 1.3,
        ),
      ),
    );
  }
}
