import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../design_system/app_tokens.dart';
import '../editor_controller.dart';
import '../editor_state.dart';
import 'radial_tip_preview.dart';
import 'radial_wheel.dart';
import 'radial_wheel_binding.dart';
import 'radial_wheel_geometry.dart';
import 'radial_wheel_models.dart';
import 'radial_wheel_panel_host.dart';
import 'radial_wheel_trigger.dart';

/// Editör tuvalinin üzerine yerleşen bağımsız hızlı araç tekeri katmanı.
///
/// Kapalıyken yalnızca kalem düğmesini çizer; böylece tuval
/// etkileşimleri engellenmez. Açıkken boş alana dokunmak, tetikleyiciye
/// yeniden basmak veya tekeri sürüklemek kapatır/taşır.
class RadialQuickWheelLayer extends ConsumerStatefulWidget {
  const RadialQuickWheelLayer({
    super.key,
    required this.state,
    required this.controller,
    this.undoPulse,
  });

  final EditorState state;
  final EditorController controller;

  /// Çimdikle geri alma sinyali; tekerdeki Geri Al ikonunu nabızlatır.
  final Listenable? undoPulse;

  @override
  ConsumerState<RadialQuickWheelLayer> createState() =>
      _RadialQuickWheelLayerState();
}

class _RadialQuickWheelLayerState extends ConsumerState<RadialQuickWheelLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: AppMotion.wheelSpring,
  );
  bool _open = false;
  bool _reduceMotion = false;
  Offset? _dragFraction;
  Offset? _wheelCenter;
  RadialWheelPanel _panel = RadialWheelPanel.none;
  Size _canvasSize = Size.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion && _open) _anim.value = 1;
  }

  @override
  void didUpdateWidget(covariant RadialQuickWheelLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.readOnly) _closeNow();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  static const _pad = RadialWheelMetrics.triggerSize / 2 + 8;
  Offset _position(Size size, Offset? fraction) {
    final limit = Offset(size.width - 2 * _pad, size.height - 2 * _pad);
    if (limit.dx <= 0 || limit.dy <= 0) return size.center(Offset.zero);
    final f = fraction ?? Offset(1, (defaultTriggerTop(size) - 8) / limit.dy);
    return Offset(
      _pad + limit.dx * f.dx.clamp(0, 1),
      _pad + limit.dy * f.dy.clamp(0, 1),
    );
  }

  Offset _wheelCenterFor(Size canvas, Offset trigger) => clampRadialWheelCenter(
    _wheelCenter ?? trigger,
    canvas,
    radialWheelExtent(canvas),
  );

  void _moveTo(Offset point) {
    if (_canvasSize.shortestSide <= 2 * _pad) return;
    _dragFraction = Offset(
      ((point.dx - _pad) / (_canvasSize.width - 2 * _pad)).clamp(0, 1),
      ((point.dy - _pad) / (_canvasSize.height - 2 * _pad)).clamp(0, 1),
    );
  }

  Future<void> _drop() async {
    final f = _dragFraction;
    if (f == null) return;
    await ref.read(settingsRepositoryProvider).saveToolStyle('wheelPosition', {
      'x': f.dx,
      'y': f.dy,
    });
  }

  void _setOpen(bool open) {
    if (_open == open) return;
    setState(() {
      _open = open;
      _panel = RadialWheelPanel.none;
    });
    if (open) {
      if (_reduceMotion) {
        _anim.value = 1;
      } else {
        _anim.forward(from: 0);
      }
    } else if (_reduceMotion) {
      _anim.value = 0;
    } else {
      _anim.reverse();
    }
  }

  /// Boş alana / arka plana dokununca tekeri animasyonla kapatır.
  void _dismiss() {
    if (!_open && _anim.value == 0) return;
    setState(() {
      _open = false;
      _panel = RadialWheelPanel.none;
    });
    if (_reduceMotion) {
      _anim.value = 0;
    } else {
      _anim.reverse();
    }
  }

  void _closeNow() {
    if (_anim.isAnimating) _anim.stop();
    if (_anim.value != 0) _anim.value = 0;
    if (_open || _panel != RadialWheelPanel.none) {
      setState(() {
        _open = false;
        _panel = RadialWheelPanel.none;
      });
    }
  }

  void _togglePanel(RadialWheelPanel panel) {
    setState(() => _panel = _panel == panel ? RadialWheelPanel.none : panel);
  }

  void _closePanel() {
    if (!mounted || _panel == RadialWheelPanel.none) return;
    setState(() => _panel = RadialWheelPanel.none);
  }

  void _dragTrigger(Offset delta) {
    final current = _position(
      _canvasSize,
      _dragFraction ?? ref.read(wheelPositionProvider),
    );
    setState(() {
      _wheelCenter = null;
      _moveTo(current + delta);
    });
  }

  void _dragWheel(Offset delta) {
    final current = _wheelCenterFor(
      _canvasSize,
      _position(_canvasSize, _dragFraction ?? ref.read(wheelPositionProvider)),
    );
    setState(() {
      _wheelCenter = clampRadialWheelCenter(
        current + delta,
        _canvasSize,
        radialWheelExtent(_canvasSize),
      );
      _moveTo(_wheelCenter!);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool visible =
        ref.watch(radialWheelVisibleProvider) && !widget.state.readOnly;
    ref.listen<bool>(radialWheelVisibleProvider, (bool? previous, bool next) {
      if (!next) _closeNow();
    });
    if (!visible) return const IgnorePointer(child: SizedBox.expand());

    final saved = ref.watch(wheelPositionProvider);
    final pens = ref.watch(quickPenPresetsProvider);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size canvas = constraints.biggest;
        _canvasSize = canvas;
        if (canvas.isEmpty) return const SizedBox.shrink();
        final AppPalette p = context.palette;
        final triggerCenter = _position(canvas, _dragFraction ?? saved);
        final double extent = radialWheelExtent(canvas);
        final Offset center = _wheelCenterFor(canvas, triggerCenter);
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: <Widget>[
            if (_open)
              Positioned.fill(
                child: GestureDetector(
                  key: const ValueKey<String>('quick-wheel-barrier'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _dismiss,
                  child: ColoredBox(
                    color: p.scrim.withValues(
                      alpha: context.isDark ? 0.22 : 0.06,
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_open,
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (BuildContext context, Widget? _) {
                    if (_anim.value <= 0) return const SizedBox.shrink();
                    return Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Positioned(
                          left: center.dx - extent,
                          top: center.dy - extent,
                          width: extent * 2,
                          height: extent * 2,
                          child: RadialWheel(
                            state: widget.state,
                            controller: widget.controller,
                            animation: _anim,
                            activePanel: _panel,
                            onTogglePanel: _togglePanel,
                            onDrag: _dragWheel,
                            onDrop: _drop,
                            presets: pens,
                            onPick: (pen) {
                              applyQuickPreset(widget.controller, pen);
                              _dismiss();
                            },
                            onBackgroundTap: _dismiss,
                            undoPulse: widget.undoPulse,
                          ),
                        ),
                        RadialWheelPanelHost(
                          state: widget.state,
                          controller: widget.controller,
                          panel: _panel,
                          canvas: canvas,
                          wheelCenter: center,
                          reduceMotion: _reduceMotion,
                          onClosePanel: _closePanel,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            if (!_open)
              Positioned(
                left: triggerCenter.dx - RadialWheelMetrics.triggerSize / 2,
                top: triggerCenter.dy - RadialWheelMetrics.triggerSize / 2,
                width: RadialWheelMetrics.triggerSize,
                height: RadialWheelMetrics.triggerSize,
                child: RadialWheelTrigger(
                  key: const ValueKey<String>('quick-wheel-trigger'),
                  icon: radialToolAppIcon(widget.state.tool),
                  inkColor: radialActiveColor(widget.state),
                  open: _open,
                  onTap: () => _setOpen(!_open),
                  onDrag: _dragTrigger,
                  onDrop: _drop,
                ),
              ),
          ],
        );
      },
    );
  }
}
