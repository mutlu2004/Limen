import 'package:flutter/material.dart';

import '../../app/widgets/app_popover_arrow.dart';
import '../../design_system/app_tokens.dart';
import 'editor_rail_common.dart';

/// Sağ dikey çubuktan sola açılan kartı sağ kenarından 0.90 -> 1.0 ölçek ve
/// solma ile ~170 ms'de açar; kapanırken tersini oynatıp ağaçtan kaldırır.
/// Kartın sağ kenarında çubuğa bakan küçük bir ok ucu bulunur.
class RailCardTransition extends StatefulWidget {
  const RailCardTransition({
    super.key,
    required this.cardId,
    required this.width,
    required this.height,
    required this.anchorOffset,
    required this.child,
    this.duration = AppMotion.railCard,
    this.curve = AppMotion.easeOutCubic,
  });

  final String? cardId;
  final double width;
  final double height;
  final double anchorOffset;
  final Widget? child;
  final Duration duration;
  final Curve curve;

  @override
  State<RailCardTransition> createState() => _RailCardTransitionState();
}

class _RailCardTransitionState extends State<RailCardTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  late final Animation<double> _scale;
  Widget? _displayed;
  String? _activeId;
  bool _reduceMotion = false;

  static String _family(String id) => id.startsWith('pen') ? 'pen' : 'eraser';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curved = CurvedAnimation(parent: _controller, curve: widget.curve);
    _scale = Tween<double>(begin: 0.90, end: 1.0).animate(_curved);
    _controller.addStatusListener(_onStatus);
    if (widget.cardId != null && widget.child != null) {
      _activeId = widget.cardId;
      _displayed = widget.child;
      _controller.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _controller.value = widget.cardId == null ? 0 : 1;
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        mounted &&
        widget.cardId == null &&
        _displayed != null) {
      setState(() {
        _displayed = null;
        _activeId = null;
      });
    }
  }

  @override
  void didUpdateWidget(covariant RailCardTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    final String? nextId = widget.cardId;
    if (_reduceMotion) {
      _activeId = nextId;
      _displayed = nextId == null ? null : widget.child;
      _controller.value = _displayed == null ? 0 : 1;
      return;
    }
    if (nextId != null && widget.child != null) {
      final bool opening = _displayed == null;
      final bool familyChanged =
          _activeId != null && _family(_activeId!) != _family(nextId);
      _activeId = nextId;
      _displayed = widget.child;
      if (opening || familyChanged) {
        _controller.forward(from: 0);
      } else if (_controller.status == AnimationStatus.reverse) {
        _controller.forward();
      }
    } else if (_displayed != null &&
        _controller.status != AnimationStatus.reverse &&
        _controller.status != AnimationStatus.dismissed) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatus);
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget? displayed = _displayed;
    if (displayed == null) return const SizedBox.shrink();
    final AppPalette p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(right: RailMetrics.cardGap),
      child: FadeTransition(
        key: const ValueKey<String>('rail-card-fade'),
        opacity: _curved,
        child: ScaleTransition(
          key: const ValueKey<String>('rail-card-scale'),
          scale: _scale,
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: widget.width,
            height: widget.height,
            child: CustomMultiChildLayout(
              delegate: _CardLayout(widget.anchorOffset),
              children: <Widget>[
                LayoutId(id: 'card', child: displayed),
                LayoutId(
                  id: 'arrow',
                  child: AppPopoverArrow(
                    direction: AppPopoverArrowDirection.right,
                    color: p.surface,
                    borderColor: p.border,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardLayout extends MultiChildLayoutDelegate {
  _CardLayout(this.offset);

  final double offset;

  @override
  void performLayout(Size size) {
    final card = layoutChild('card', BoxConstraints.loose(size));
    final arrow = layoutChild('arrow', const BoxConstraints.tightFor(width: 9));
    final anchor = size.height / 2 + offset;
    final top = (anchor - card.height / 2).clamp(
      0.0,
      size.height - card.height,
    );
    positionChild('card', Offset(0, top));
    // Kart kenara dayandığında ok düğmeyi göstermeye devam etsin.
    final y = anchor.clamp(top + 20, top + card.height - 20);
    positionChild('arrow', Offset(card.width - 1, y - arrow.height / 2));
  }

  @override
  bool shouldRelayout(_CardLayout oldDelegate) => oldDelegate.offset != offset;
}
