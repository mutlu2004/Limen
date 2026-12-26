import 'package:flutter/material.dart';

import 'app_tokens.dart';

Duration motionDuration(BuildContext context, Duration duration) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

/// Dokunulan öğeye kısa bir "içeri göçme" geri bildirimi verir.
///
/// Ham [Listener] kullanır; InkWell'in jest yarışına girmez ve çizim
/// gecikmesine dokunmaz. Basılıyken [pressedScale] değerine [AppMotion.press]
/// süresinde iner, parmak kalkınca aynı hızla geri döner.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.92,
    this.duration = AppMotion.press,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;
  final Duration duration;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      reverseDuration: widget.duration,
    );
    _scale = Tween<double>(begin: 1.0, end: widget.pressedScale).animate(
      CurvedAnimation(
        parent: _controller,
        curve: AppMotion.easeOutCubic,
        reverseCurve: AppMotion.easeOutCubic,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant PressScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
      _controller.reverseDuration = widget.duration;
    }
    if (!widget.enabled && _controller.value != 0) {
      _controller.value = 0;
    }
  }

  bool get _active =>
      widget.enabled && !MediaQuery.disableAnimationsOf(context);

  void _down(PointerDownEvent event) {
    if (_active) _controller.forward();
  }

  void _up(PointerEvent event) {
    if (_controller.value != 0) _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _down,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: ScaleTransition(
        key: const ValueKey<String>('press-scale'),
        scale: _scale,
        child: widget.child,
      ),
    );
  }
}

/// [listenable] her tetiklendiğinde çocuğu kısa bir ölçek nabzıyla (pulse)
/// oynatır. Geri Al ikonlarının çimdikle geri alma geri bildirimi için kullanılır.
class PulseOnNotify extends StatefulWidget {
  const PulseOnNotify({
    super.key,
    required this.listenable,
    required this.child,
    this.peakScale = 1.18,
    this.duration = AppMotion.pulse,
  });

  final Listenable? listenable;
  final Widget child;
  final double peakScale;
  final Duration duration;

  @override
  State<PulseOnNotify> createState() => _PulseOnNotifyState();
}

class _PulseOnNotifyState extends State<PulseOnNotify>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _scale = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 1.0,
          end: widget.peakScale,
        ).chain(CurveTween(curve: AppMotion.easeOutCubic)),
        weight: 42,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: widget.peakScale,
          end: 1.0,
        ).chain(CurveTween(curve: AppMotion.easeOutCubic)),
        weight: 58,
      ),
    ]).animate(_controller);
    widget.listenable?.addListener(_onSignal);
  }

  @override
  void didUpdateWidget(covariant PulseOnNotify oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable?.removeListener(_onSignal);
      widget.listenable?.addListener(_onSignal);
    }
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
  }

  void _onSignal() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    widget.listenable?.removeListener(_onSignal);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}
