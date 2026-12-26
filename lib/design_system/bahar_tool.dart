import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Bahar toolbar artwork. Each strip contains 36 equal cells, including the
/// resting pose. Only the selected tool advances its strip.
class BaharTool extends StatefulWidget {
  const BaharTool({super.key, required this.name, required this.selected});
  final String name;
  final bool selected;
  @override
  State<BaharTool> createState() => _BaharToolState();
}

class _BaharToolState extends State<BaharTool>
    with SingleTickerProviderStateMixin {
  static const strips = {
    'lasso',
    'pen',
    'eraser',
    'highlighter',
    'text',
    'image',
    'shapes',
  };
  late final AnimationController motion = AnimationController(
    vsync: this,
    value: widget.selected ? 1 : 0,
    duration: const Duration(milliseconds: 875),
  );
  @override
  void didUpdateWidget(BaharTool oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected ||
        oldWidget.name != widget.name) {
      if (widget.selected) {
        motion.forward(from: 0);
      } else {
        motion.value = math.min(.25, motion.value);
        motion.reverse();
      }
    }
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final strip = strips.contains(widget.name);
    final image = Image.asset(
      'assets/bahar/${widget.name}${strip ? "Motion.webp" : ".png"}',
      fit: BoxFit.fill,
      excludeFromSemantics: true,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
    );
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: 36,
        child: AnimatedBuilder(
          animation: motion,
          child: image,
          builder: (context, art) {
            final t = reduced ? (widget.selected ? 1.0 : 0.0) : motion.value;
            if (strip) {
              final frame = (35 * t).round();
              final scale = widget.name == 'pen' ? 0.62 : 0.77;
              final lift = (frame / 9).clamp(0.0, 1.0);
              final w = 72 * scale;
              return Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned(
                    left: 18 - w / 2 - w * frame,
                    top: 18 - (58 - 10 * lift) * scale,
                    width: w * 36,
                    height: 104 * scale,
                    child: art!,
                  ),
                ],
              );
            }
            final lift = Curves.easeOut.transform((t * 4).clamp(0.0, 1.0));
            final wave = math.sin(math.pi * t);
            final turn = switch (widget.name) {
              'ruler' => -.51,
              'tape' => .52,
              'laser' => .27,
              'stickyNote' => -.20,
              'pencil' => -.16,
              _ => .18,
            };
            return Center(
              child: Transform.translate(
                offset: Offset(
                  widget.name == 'pencil'
                      ? 4 * wave * math.sin(4 * math.pi * t)
                      : 0,
                  -2 * lift,
                ),
                child: Transform.rotate(
                  angle: turn * wave * math.sin(2 * math.pi * t),
                  child: SizedBox.square(dimension: 28 + 6 * lift, child: art),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
