import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/micro_motion.dart';

/// Geniş ekranda sol sayfa gezginini tuvalin önüne binmeden sağa iterek açar.
/// Panel genişliği 240 ms easeOutCubic ile 0 <-> hedef genişlik arasında
/// `AnimatedContainer` ile değişir; içerik sabit genişlikte ortalanmadan
/// soldan açığa çıkar. Kapanış animasyonu bitene kadar içerik ağaçta tutulur.
class SidebarPushPanel extends StatefulWidget {
  const SidebarPushPanel({
    super.key,
    required this.open,
    required this.width,
    required this.dividerColor,
    required this.builder,
    this.duration = AppMotion.sidebarPush,
    this.curve = AppMotion.easeOutCubic,
  });

  final bool open;
  final double width;
  final Color dividerColor;
  final WidgetBuilder builder;
  final Duration duration;
  final Curve curve;

  @override
  State<SidebarPushPanel> createState() => _SidebarPushPanelState();
}

class _SidebarPushPanelState extends State<SidebarPushPanel> {
  bool _keepChild = false;

  @override
  void initState() {
    super.initState();
    _keepChild = widget.open;
  }

  @override
  void didUpdateWidget(covariant SidebarPushPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open && !_keepChild) _keepChild = true;
  }

  void _handleEnd() {
    if (!widget.open && _keepChild && mounted) {
      setState(() => _keepChild = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double totalWidth = widget.width + 1;
    final duration = motionDuration(context, widget.duration);
    if (duration == Duration.zero) _keepChild = widget.open;
    return AnimatedContainer(
      duration: duration,
      curve: widget.curve,
      width: widget.open ? totalWidth : 0,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(),
      onEnd: duration == Duration.zero ? null : _handleEnd,
      child: _keepChild
          ? OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: totalWidth,
              maxWidth: totalWidth,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  SizedBox(width: widget.width, child: widget.builder(context)),
                  SizedBox(
                    width: 1,
                    child: ColoredBox(color: widget.dividerColor),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}
