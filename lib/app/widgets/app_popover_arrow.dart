import 'package:flutter/material.dart';

/// Popover'un bağlandığı öğeye bakan küçük ok ucu.
enum AppPopoverArrowDirection { up, right }

class AppPopoverArrow extends StatelessWidget {
  const AppPopoverArrow({
    super.key,
    required this.direction,
    required this.color,
    this.borderColor,
    this.size,
  });

  final AppPopoverArrowDirection direction;
  final Color color;
  final Color? borderColor;
  final Size? size;

  @override
  Widget build(BuildContext context) {
    final Size fallback = direction == AppPopoverArrowDirection.up
        ? const Size(16, 8)
        : const Size(8, 16);
    return CustomPaint(
      size: size ?? fallback,
      painter: _ArrowPainter(
        direction: direction,
        color: color,
        borderColor: borderColor,
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({
    required this.direction,
    required this.color,
    this.borderColor,
  });

  final AppPopoverArrowDirection direction;
  final Color color;
  final Color? borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path();
    Offset edgeA;
    Offset edgeB;
    if (direction == AppPopoverArrowDirection.up) {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..close();
      edgeA = Offset(0, size.height);
      edgeB = Offset(size.width, size.height);
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, size.height / 2)
        ..lineTo(0, size.height)
        ..close();
      edgeA = Offset(0, 0);
      edgeB = Offset(0, size.height);
    }
    canvas.drawPath(path, Paint()..color = color);
    final Color? border = borderColor;
    if (border != null) {
      final Paint stroke = Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      final Offset tip = direction == AppPopoverArrowDirection.up
          ? Offset(size.width / 2, 0.5)
          : Offset(size.width - 0.5, size.height / 2);
      canvas.drawLine(edgeA, tip, stroke);
      canvas.drawLine(tip, edgeB, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter oldDelegate) {
    return oldDelegate.direction != direction ||
        oldDelegate.color != color ||
        oldDelegate.borderColor != borderColor;
  }
}
