import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';

/// Doygunluk (yatay) x değer (dikey) HSV renk alanı.
class HsvColorField extends StatelessWidget {
  const HsvColorField({
    super.key,
    required this.color,
    required this.onChanged,
    this.height = 104,
  });

  final HSVColor color;
  final ValueChanged<HSVColor> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox(
      key: const ValueKey<String>('color-hsv-area'),
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size size = Size(constraints.maxWidth, constraints.maxHeight);
          void update(Offset local) {
            final double saturation = (local.dx / size.width).clamp(0.0, 1.0);
            final double value = (1 - local.dy / size.height).clamp(0.0, 1.0);
            onChanged(color.withSaturation(saturation).withValue(value));
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (TapDownDetails d) => update(d.localPosition),
            onPanDown: (DragDownDetails d) => update(d.localPosition),
            onPanUpdate: (DragUpdateDetails d) => update(d.localPosition),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CustomPaint(
                painter: _HsvFieldPainter(color: color),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HsvFieldPainter extends CustomPainter {
  const _HsvFieldPainter({required this.color});

  final HSVColor color;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Color pure = HSVColor.fromAHSV(1, color.hue, 1, 1).toColor();
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: <Color>[Colors.white, pure],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Colors.transparent, Colors.black],
        ).createShader(rect),
    );
    final Offset marker = Offset(
      color.saturation * size.width,
      (1 - color.value) * size.height,
    );
    canvas.drawCircle(
      marker,
      8.5,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawCircle(
      marker,
      7,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _HsvFieldPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Gökkuşağı ton (hue) kaydırıcısı; 0..360 arası değer üretir.
class HueSlider extends StatelessWidget {
  const HueSlider({
    super.key,
    required this.hue,
    required this.onChanged,
    this.height = 24,
  });

  final double hue;
  final ValueChanged<double> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey<String>('color-hue-slider'),
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth;
          void update(Offset local) {
            final double t = (local.dx / width).clamp(0.0, 1.0);
            onChanged(t * 359.999);
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (TapDownDetails d) => update(d.localPosition),
            onPanDown: (DragDownDetails d) => update(d.localPosition),
            onPanUpdate: (DragUpdateDetails d) => update(d.localPosition),
            child: CustomPaint(painter: _HuePainter(hue: hue)),
          );
        },
      ),
    );
  }
}

class _HuePainter extends CustomPainter {
  const _HuePainter({required this.hue});

  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect track = Rect.fromLTWH(4, size.height / 2 - 6, size.width - 8, 12);
    final RRect rrect = RRect.fromRectAndRadius(track, const Radius.circular(6));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          colors: const <Color>[
            Color(0xFFFF0000),
            Color(0xFFFFFF00),
            Color(0xFF00FF00),
            Color(0xFF00FFFF),
            Color(0xFF0000FF),
            Color(0xFFFF00FF),
            Color(0xFFFF0000),
          ],
        ).createShader(track),
    );
    final double t = (hue / 360).clamp(0.0, 1.0);
    final Offset thumb = Offset(
      track.left + track.width * t,
      size.height / 2,
    );
    canvas.drawCircle(thumb, 9, Paint()..color = Colors.black26);
    canvas.drawCircle(thumb, 8, Paint()..color = Colors.white);
    canvas.drawCircle(
      thumb,
      5.2,
      Paint()..color = HSVColor.fromAHSV(1, hue.clamp(0.0, 359.999), 1, 1).toColor(),
    );
  }

  @override
  bool shouldRepaint(covariant _HuePainter oldDelegate) =>
      oldDelegate.hue != hue;
}
