import '../bahar_tool.dart';

import 'package:flutter/material.dart';

import 'app_icon_painter_nav.dart';
import 'app_icon_painter_tools.dart';
import 'app_icon_painter_extras.dart';

/// Kore ince geometrik çizgi diliyle tasarlanmış uygulama ikonları.
enum AppIconId {
  // Üst çubuk & gezinme
  home,
  newTab,
  closeTab,
  chevronDown,
  sidebar,
  search,
  undo,
  redo,
  newPage,
  share,
  more,

  // Kalem & çizim araçları
  lasso,
  pen,
  fountainPen,
  ballpointPen,
  brushPen,
  pencil,
  highlighter,
  tape,
  shapes,

  // Silgi & ek araçlar
  eraser,
  strokeEraser,
  eraserSettings,
  text,
  sticker,
  image,
  stickyNote,
  laser,
  ruler,
  mic,
}

/// 24x24 vektör ızgarasında, keskin köşeli (miter) ve ince (varsayılan 1.25px)
/// Kore geometrik estetiğinde çizilen saf Flutter ikon bileşeni.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.id, {
    super.key,
    this.size = 20.0,
    this.color,
    this.strokeWidth = 1.25,
    this.active = false,
    this.toolbar = false,
  });

  final AppIconId id;
  final double size;
  final Color? color;
  final double strokeWidth;
  final bool active;
  final bool toolbar;

  @override
  Widget build(BuildContext context) {
    if (toolbar) return BaharTool(name: id.name, selected: active);
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        'assets/bahar/${id.name}.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stack) => CustomPaint(
          painter: _AppIconDispatcherPainter(
            id: id,
            color: color ?? IconTheme.of(context).color ?? Colors.black,
            strokeWidth: strokeWidth,
            active: active,
          ),
        ),
      ),
    );
  }
}

class _AppIconDispatcherPainter extends CustomPainter {
  const _AppIconDispatcherPainter({
    required this.id,
    required this.color,
    required this.strokeWidth,
    required this.active,
  });

  final AppIconId id;
  final Color color;
  final double strokeWidth;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale, scale);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter
      ..isAntiAlias = true;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final accentFill = Paint()
      ..color = color.withValues(alpha: active ? 0.18 : 0.08)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    if (!paintNavIcon(canvas, id, stroke, fill, accentFill)) {
      if (!paintToolIcon(canvas, id, stroke, fill, accentFill)) {
        paintExtraIcon(canvas, id, stroke, fill, accentFill);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AppIconDispatcherPainter oldDelegate) {
    return oldDelegate.id != id ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.active != active;
  }
}
