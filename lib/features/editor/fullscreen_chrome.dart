import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';

/// Tam ekran (odak) modunda üstteki tam genişlikteki çubukları (araç çubuğu,
/// sekme çubuğu) yukarı doğru kaydırıp soldurarak kapatır.
///
/// Görünürlük kapanırken yükseklik de yumuşakça sıfıra iner; böylece tuval
/// boşluğu doldurur. Animasyon bittiğinde içerik ağaçtan kaldırılır; açılışta
/// yeniden eklenip aşağı doğru kayarak belirir.
class FullscreenTopBarSlot extends StatefulWidget {
  const FullscreenTopBarSlot({
    super.key,
    required this.visible,
    required this.child,
    this.duration = AppMotion.base,
    this.curve = AppMotion.easeOutCubic,
  });

  final bool visible;
  final Widget child;
  final Duration duration;
  final Curve curve;

  @override
  State<FullscreenTopBarSlot> createState() => _FullscreenTopBarSlotState();
}

class _FullscreenTopBarSlotState extends State<FullscreenTopBarSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.visible ? 1 : 0,
    )..addStatusListener(_onStatus);
    _curved = CurvedAnimation(parent: _controller, curve: widget.curve);
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.55),
      end: Offset.zero,
    ).animate(_curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : widget.duration;
  }

  @override
  void didUpdateWidget(covariant FullscreenTopBarSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) return;
    if (widget.visible) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.dismissed && !widget.visible) {
      setState(() {});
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
    if (!widget.visible &&
        _controller.status == AnimationStatus.dismissed &&
        _controller.value == 0) {
      return const SizedBox.shrink();
    }
    return SizeTransition(
      alignment: Alignment.topCenter,
      sizeFactor: _curved,
      child: FadeTransition(
        opacity: _curved,
        child: SlideTransition(position: _slide, child: widget.child),
      ),
    );
  }
}

/// Tam ekran modunda sağ kenardaki dikey araç kapsülünü yana doğru kaydırıp
/// soldurarak ekrandan çıkarır. Animasyon bitince içerik ağaçtan kaldırılır.
class FullscreenSlideFade extends StatefulWidget {
  const FullscreenSlideFade({
    super.key,
    required this.visible,
    required this.child,
    this.hiddenOffset = const Offset(1.25, 0),
    this.duration = AppMotion.base,
    this.curve = AppMotion.easeOutCubic,
  });

  final bool visible;
  final Widget child;

  /// Gizliyken çocuğun kendi boyutuna göre kaydırılacağı öteleme.
  final Offset hiddenOffset;
  final Duration duration;
  final Curve curve;

  @override
  State<FullscreenSlideFade> createState() => _FullscreenSlideFadeState();
}

class _FullscreenSlideFadeState extends State<FullscreenSlideFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.visible ? 1 : 0,
    )..addStatusListener(_onStatus);
    _curved = CurvedAnimation(parent: _controller, curve: widget.curve);
    _slide = Tween<Offset>(
      begin: widget.hiddenOffset,
      end: Offset.zero,
    ).animate(_curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : widget.duration;
  }

  @override
  void didUpdateWidget(covariant FullscreenSlideFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) return;
    if (widget.visible) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.dismissed && !widget.visible) {
      setState(() {});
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
    if (!widget.visible &&
        _controller.status == AnimationStatus.dismissed &&
        _controller.value == 0) {
      return const SizedBox.shrink();
    }
    return FadeTransition(
      opacity: _curved,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
