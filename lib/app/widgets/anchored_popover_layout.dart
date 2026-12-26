import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import 'app_popover_arrow.dart';

/// Ölçek + solma animasyonunu yöneten ve kapanışta tersini oynatan sarmalayıcı.
class PopoverAnimator extends StatefulWidget {
  const PopoverAnimator({
    super.key,
    required this.duration,
    required this.curve,
    required this.builder,
  });

  final Duration duration;
  final Curve curve;
  final Widget Function(BuildContext context, Animation<double> animation)
  builder;

  @override
  State<PopoverAnimator> createState() => PopoverAnimatorState();
}

class PopoverAnimatorState extends State<PopoverAnimator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curved = CurvedAnimation(parent: _controller, curve: widget.curve);
    _controller.forward();
  }

  Future<void> close() async {
    try {
      await _controller.reverse();
    } catch (_) {
      // Overlay kapanırken ticker iptal edilirse sessizce yut.
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _curved);
  }
}

/// Bağlantı noktasının altına (üst ortadan ölçeklenerek) veya soluna
/// (sağ ortadan ölçeklenerek) yerleşen, isteğe bağlı ok uçlu popover içeriği.
class AnchoredPopoverLayout extends StatelessWidget {
  const AnchoredPopoverLayout({
    super.key,
    required this.below,
    required this.anchorRect,
    required this.screenH,
    required this.maxWidth,
    required this.gap,
    required this.arrowSize,
    required this.showArrow,
    required this.animation,
    required this.arrowColor,
    required this.arrowBorderColor,
    required this.content,
  });

  final bool below;
  final Rect anchorRect;
  final double screenH;
  final double maxWidth;
  final double gap;
  final Size arrowSize;
  final bool showArrow;
  final Animation<double> animation;
  final Color arrowColor;
  final Color arrowBorderColor;
  final Widget content;

  @override
  Widget build(BuildContext context) {
    final double spaceBelow = screenH - anchorRect.bottom - gap - AppSpacing.xs;
    final double spaceAbove = anchorRect.top - gap - AppSpacing.xs;
    final bool above = below && spaceBelow < 120 && spaceAbove > spaceBelow;
    final delegate = _AnchoredPopoverDelegate(
      anchor: anchorRect,
      above: above,
      vertical: below,
      maxWidth: maxWidth,
      gap: gap,
      arrowSize: arrowSize,
    );
    final Animation<double> scale = Tween<double>(
      begin: 0.94,
      end: 1.0,
    ).animate(animation);
    return CustomMultiChildLayout(
      delegate: delegate,
      children: <Widget>[
        LayoutId(
          id: _AnchoredPopoverDelegate.contentId,
          child: FadeTransition(
            key: const ValueKey<String>('popover-fade'),
            opacity: animation,
            child: ScaleTransition(
              key: const ValueKey<String>('popover-scale'),
              scale: scale,
              alignment: above
                  ? Alignment.bottomCenter
                  : below
                  ? Alignment.topCenter
                  : Alignment.centerRight,
              child: content,
            ),
          ),
        ),
        if (showArrow)
          LayoutId(
            id: _AnchoredPopoverDelegate.arrowId,
            child: FadeTransition(
              opacity: animation,
              child: RotatedBox(
                quarterTurns: above ? 2 : 0,
                child: AppPopoverArrow(
                  direction: below
                      ? AppPopoverArrowDirection.up
                      : AppPopoverArrowDirection.right,
                  size: arrowSize,
                  color: arrowColor,
                  borderColor: arrowBorderColor,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AnchoredPopoverDelegate extends MultiChildLayoutDelegate {
  _AnchoredPopoverDelegate({
    required this.anchor,
    required this.above,
    required this.vertical,
    required this.maxWidth,
    required this.gap,
    required this.arrowSize,
  });

  static const Object contentId = 'popover-content';
  static const Object arrowId = 'popover-arrow';
  final Rect anchor;
  final bool above;
  final bool vertical;
  final double maxWidth;
  final double gap;
  final Size arrowSize;

  @override
  void performLayout(Size size) {
    const double inset = AppSpacing.xs;
    final double edge = above ? anchor.top - gap : anchor.bottom + gap;
    final double availableHeight = vertical
        ? (above ? edge - inset : size.height - edge - inset)
        : size.height - inset * 2;
    final Size card = layoutChild(
      contentId,
      BoxConstraints(
        maxWidth: maxWidth,
        maxHeight: math.max(0, availableHeight),
      ),
    );
    final double x =
        (vertical
                ? anchor.center.dx - card.width / 2
                : anchor.left - gap - card.width)
            .clamp(inset, math.max(inset, size.width - card.width - inset));
    final double y = vertical
        ? (above ? edge - card.height : edge)
        : (anchor.center.dy - card.height / 2).clamp(
            inset,
            math.max(inset, size.height - card.height - inset),
          );
    positionChild(contentId, Offset(x, y));
    if (!hasChild(arrowId)) return;
    layoutChild(arrowId, BoxConstraints.tight(arrowSize));
    final double length = vertical ? card.width : card.height;
    final double half = (vertical ? arrowSize.width : arrowSize.height) / 2;
    final double margin = math.min(length / 2, AppRadii.xl);
    final double target = vertical
        ? anchor.center.dx - x
        : anchor.center.dy - y;
    final double start = target.clamp(margin, length - margin) - half;
    positionChild(
      arrowId,
      vertical
          ? Offset(x + start, above ? edge - 1 : edge - arrowSize.height + 1)
          : Offset(x + card.width - 1, y + start),
    );
  }

  @override
  bool shouldRelayout(_AnchoredPopoverDelegate oldDelegate) =>
      anchor != oldDelegate.anchor ||
      above != oldDelegate.above ||
      vertical != oldDelegate.vertical ||
      maxWidth != oldDelegate.maxWidth ||
      gap != oldDelegate.gap ||
      arrowSize != oldDelegate.arrowSize;
}
