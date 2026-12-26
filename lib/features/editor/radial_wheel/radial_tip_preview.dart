import 'package:flutter/material.dart';

import '../../../core/ink/pen_engine.dart';
import '../../../design_system/app_tokens.dart';
import '../../../design_system/icons/app_icons.dart';
import '../editor_state.dart';
import 'radial_tip_painter.dart';
import 'radial_wheel_binding.dart';

/// Aktif araca karşılık gelen Kore ince ikonu.
AppIconId radialToolAppIcon(EditorTool tool) => switch (tool) {
  EditorTool.pen => AppIconId.pen,
  EditorTool.pencil => AppIconId.pencil,
  EditorTool.highlighter => AppIconId.highlighter,
  EditorTool.tape => AppIconId.tape,
  EditorTool.eraser => AppIconId.eraser,
  EditorTool.shape => AppIconId.shapes,
  EditorTool.lasso => AppIconId.lasso,
  EditorTool.laser => AppIconId.laser,
  EditorTool.ruler => AppIconId.ruler,
  EditorTool.text => AppIconId.text,
  EditorTool.sticky => AppIconId.stickyNote,
};

Color _legibleInk(Color color, AppPalette p) {
  final bool pale = color.computeLuminance() > 0.72;
  final bool lightSurface = p.surfaceRaised.computeLuminance() > 0.6;
  return pale && lightSurface ? p.text.withValues(alpha: 0.78) : color;
}

/// Merkez daire: aktif aracın uç türü ve rengine göre canlı vektör önizleme.
class RadialTipPreview extends StatelessWidget {
  const RadialTipPreview({super.key, required this.state});

  final EditorState state;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    switch (state.tool) {
      case EditorTool.pen:
        return _TipCanvas(
          kind: switch (state.penType) {
            PenType.fountain => RadialTipKind.fountain,
            PenType.ballpoint => RadialTipKind.ballpoint,
            PenType.brush => RadialTipKind.brush,
          },
          color: Color(state.penColor),
          width: state.penWidth,
          outline: p.textMuted,
        );
      case EditorTool.pencil:
        return _TipCanvas(
          kind: RadialTipKind.pencil,
          color: Color(state.penColor),
          width: state.penWidth,
          outline: p.textMuted,
        );
      case EditorTool.highlighter:
        return _TipCanvas(
          kind: RadialTipKind.highlighter,
          color: Color(state.highlighterColor),
          width: state.highlighterWidth,
          outline: p.textMuted,
        );
      case EditorTool.tape:
        final Color color = Color(state.tapeColor);
        return _GlyphPreview(
          appIcon: AppIconId.tape,
          swashColor: color,
          swashWidth: (state.tapeWidth * 0.26).clamp(3.0, 8.0),
          iconColor: _legibleInk(color, p),
        );
      case EditorTool.eraser:
        return _GlyphPreview(appIcon: AppIconId.eraser, iconColor: p.text);
      case EditorTool.shape:
        final Color color = Color(state.shapeColor);
        return _GlyphPreview(
          appIcon: AppIconId.shapes,
          iconColor: _legibleInk(color, p),
        );
      case EditorTool.text:
        final Color color = Color(state.textColor);
        return _GlyphPreview(
          appIcon: AppIconId.text,
          iconColor: _legibleInk(color, p),
        );
      case EditorTool.sticky:
        final Color color = Color(radialActiveColor(state));
        return _GlyphPreview(
          appIcon: AppIconId.stickyNote,
          iconColor: _legibleInk(color, p),
        );
      default:
        return _GlyphPreview(
          appIcon: radialToolAppIcon(state.tool),
          iconColor: p.text,
        );
    }
  }
}

class _TipCanvas extends StatelessWidget {
  const _TipCanvas({
    required this.kind,
    required this.color,
    required this.width,
    required this.outline,
  });

  final RadialTipKind kind;
  final Color color;
  final double width;
  final Color outline;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58,
      height: 58,
      child: CustomPaint(
        key: const ValueKey<String>('radial-tip-paint'),
        painter: RadialTipPreviewPainter(
          kind: kind,
          color: color,
          width: width,
          outline: outline,
        ),
      ),
    );
  }
}

class _GlyphPreview extends StatelessWidget {
  const _GlyphPreview({
    required this.appIcon,
    required this.iconColor,
    this.swashColor,
    this.swashWidth,
  });

  final AppIconId appIcon;
  final Color iconColor;
  final Color? swashColor;
  final double? swashWidth;

  @override
  Widget build(BuildContext context) {
    final Color? swash = swashColor;
    final double? band = swashWidth;
    return SizedBox(
      key: const ValueKey<String>('radial-tip-glyph'),
      width: 54,
      height: 54,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (swash != null && band != null)
            Positioned.fill(
              child: CustomPaint(
                key: const ValueKey<String>('radial-tip-paint'),
                painter: RadialSwashPainter(color: swash, width: band),
              ),
            ),
          AppIcon(appIcon, size: 32, color: iconColor),
        ],
      ),
    );
  }
}
