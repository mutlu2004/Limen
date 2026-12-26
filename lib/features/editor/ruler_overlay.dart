import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import 'ruler_context_bar.dart';
import 'ruler_painter.dart';

enum _RulerGestureMode { none, endDrag, twoFinger }

/// S27 â€” Cetvel katmanÄ±: tam geniÅŸlikte cetvel, iki parmakla veya uÃ§
/// tutamaÃ§larÄ±ndan serbest dÃ¶ndÃ¼rme ve yalnÄ±z cetvele tek dokununca aÃ§Ä±lan
/// siyah baÄŸlam Ã§ubuÄŸu (AÃ§Ä± ayarla / Konum ayarla / Gizle / SeÃ§enekler).
class RulerOverlay extends StatefulWidget {
  const RulerOverlay({
    super.key,
    required this.angleDegrees,
    required this.verticalOffset,
    required this.unitLabel,
    this.barVisible = false,
    this.onToggleBar,
    this.onAngleChanged,
    this.onAngleChangeEnd,
    this.onInteractionStart,
    required this.onRotate,
    required this.onMove,
    required this.onHide,
    required this.onOptions,
  });

  final double angleDegrees;
  final double verticalOffset;
  final String unitLabel;
  final bool barVisible;
  final VoidCallback? onToggleBar;
  final ValueChanged<double>? onAngleChanged;
  final ValueChanged<double>? onAngleChangeEnd;
  final VoidCallback? onInteractionStart;
  final VoidCallback onRotate;
  final VoidCallback onMove;
  final VoidCallback onHide;
  final VoidCallback onOptions;

  @override
  State<RulerOverlay> createState() => _RulerOverlayState();
}

class _RulerOverlayState extends State<RulerOverlay> {
  static const double _interactionHeight = 64;
  static const double _endHitRadius = 54;

  final GlobalKey _surfaceKey = GlobalKey();
  final Map<int, Offset> _pointers = <int, Offset>{};

  Size _size = Size.zero;
  double _centerY = 0;
  double _halfLength = 0;
  _RulerGestureMode _mode = _RulerGestureMode.none;
  int? _activePointer;
  double _startAngle = 0;
  double _accumulatedRadians = 0;
  double _lastPointerAngle = 0;
  double _lastVectorAngle = 0;
  double _liveAngle = 0;
  bool _moved = false;
  bool _twoFingerUsed = false;

  RenderBox? get _surfaceBox {
    final RenderObject? object =
        _surfaceKey.currentContext?.findRenderObject();
    return object is RenderBox ? object : null;
  }

  Offset get _center => Offset(_size.width / 2, _centerY);

  double get _angle => widget.angleDegrees;

  double _normalizeAngle(double degrees) {
    double value = degrees % 360;
    if (value > 180) value -= 360;
    if (value <= -180) value += 360;
    if (value == 0 || value == -0.0) return 0;
    return value;
  }

  double _angleDelta(double delta) {
    double value = delta;
    while (value > math.pi) {
      value -= 2 * math.pi;
    }
    while (value < -math.pi) {
      value += 2 * math.pi;
    }
    return value;
  }

  double _pointerAngle(Offset local) {
    final Offset center = _center;
    return math.atan2(local.dy - center.dy, local.dx - center.dx);
  }

  double _vectorAngle() {
    final List<Offset> pts = _pointers.values.take(2).toList(growable: false);
    if (pts.length < 2) return 0;
    final Offset delta = pts[1] - pts[0];
    return math.atan2(delta.dy, delta.dx);
  }

  bool _nearEnd(Offset local) {
    final Offset center = _center;
    final Offset right = rulerEndPoint(
      center: center,
      halfLength: _halfLength,
      angleDegrees: _angle,
    );
    final Offset left = rulerEndPoint(
      center: center,
      halfLength: _halfLength,
      angleDegrees: _angle,
      left: true,
    );
    return (local - right).distance <= _endHitRadius ||
        (local - left).distance <= _endHitRadius;
  }

  void _emitAngle() {
    final double degrees = _normalizeAngle(
      _startAngle + _accumulatedRadians * 180 / math.pi,
    );
    _liveAngle = degrees;
    widget.onAngleChanged?.call(degrees);
  }

  void _onPointerDown(PointerDownEvent event) {
    widget.onInteractionStart?.call();
    final RenderBox? box = _surfaceBox;
    if (box == null) return;
    final Offset local = box.globalToLocal(event.position);
    _pointers[event.pointer] = local;
    if (_pointers.length == 1) {
      _twoFingerUsed = false;
      _activePointer = event.pointer;
      _startAngle = _angle;
      _accumulatedRadians = 0;
      _liveAngle = _angle;
      _moved = false;
      if (_nearEnd(local)) {
        _mode = _RulerGestureMode.endDrag;
        _lastPointerAngle = _pointerAngle(local);
      } else {
        _mode = _RulerGestureMode.none;
      }
    } else if (_pointers.length == 2) {
      _twoFingerUsed = true;
      _mode = _RulerGestureMode.twoFinger;
      _startAngle = _angle;
      _accumulatedRadians = 0;
      _liveAngle = _angle;
      _lastVectorAngle = _vectorAngle();
      _moved = false;
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    final RenderBox? box = _surfaceBox;
    if (box == null) return;
    final Offset local = box.globalToLocal(event.position);
    _pointers[event.pointer] = local;
    if (_mode == _RulerGestureMode.endDrag &&
        _pointers.length == 1 &&
        event.pointer == _activePointer) {
      final double nextAngle = _pointerAngle(local);
      _accumulatedRadians += _angleDelta(nextAngle - _lastPointerAngle);
      _lastPointerAngle = nextAngle;
      if (_accumulatedRadians.abs() > 0.004) _moved = true;
      _emitAngle();
    } else if (_mode == _RulerGestureMode.twoFinger &&
        _pointers.length >= 2) {
      final double nextAngle = _vectorAngle();
      _accumulatedRadians += _angleDelta(nextAngle - _lastVectorAngle);
      _lastVectorAngle = nextAngle;
      if (_accumulatedRadians.abs() > 0.004) _moved = true;
      _emitAngle();
    }
  }

  void _finishIfEmpty() {
    if (_pointers.isNotEmpty) return;
    if (_mode != _RulerGestureMode.none && _moved) {
      widget.onAngleChangeEnd?.call(_liveAngle);
    }
    _mode = _RulerGestureMode.none;
    _activePointer = null;
    _accumulatedRadians = 0;
    _moved = false;
  }

  void _onPointerUp(PointerUpEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty) {
      _finishIfEmpty();
    } else if (_pointers.length == 1 && _mode == _RulerGestureMode.twoFinger) {
      // Ä°ki parmaktan biri kalkÄ±nca tek parmakla sÄ±Ã§rama olmasÄ±n; mod
      // ikinci parmak da kalkana dek korunur ki aÃ§Ä± kalÄ±cÄ± kaydedilsin.
      _moved = true;
      _activePointer = _pointers.keys.first;
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty) _finishIfEmpty();
  }

  void _handleTap() {
    if (_twoFingerUsed) return;
    widget.onToggleBar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double height = constraints.maxHeight;
        _size = Size(width, height);
        final double minCenterY =
            AppLayout.editorRulerHeight / 2 +
            AppLayout.editorRulerBarHeight +
            4;
        final double centerY = (height / 2 + widget.verticalOffset).clamp(
          minCenterY,
          math.max(minCenterY, height - AppLayout.editorRulerHeight / 2 - 4),
        );
        _centerY = centerY;
        _halfLength = rulerHalfLength(width);
        final double rulerTop = centerY - AppLayout.editorRulerHeight / 2;
        final double barTop = math.max(
          AppSpacing.xxs,
          rulerTop - AppLayout.editorRulerBarHeight - AppSpacing.sm,
        );
        final double radians = widget.angleDegrees * math.pi / 180;

        return SizedBox.expand(
          key: _surfaceKey,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const ValueKey<String>('ruler-layer'),
                    painter: RulerPainter(
                      center: Offset(width / 2, centerY),
                      halfLength: _halfLength,
                      angleDegrees: widget.angleDegrees,
                      unitLabel: widget.unitLabel,
                      surface: p.surfaceRaised,
                      border: p.border,
                      tick: p.textMuted,
                      label: p.text,
                      accent: p.accent,
                      handleFill: p.surfaceRaised,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Transform.rotate(
                  angle: radians,
                  origin: Offset(0, centerY - height / 2),
                  child: Stack(
                    children: <Widget>[
                      Positioned(
                        left: 0,
                        top: centerY - _interactionHeight / 2,
                        width: width,
                        height: _interactionHeight,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _handleTap,
                          child: Listener(
                            key: const ValueKey<String>('ruler-interaction'),
                            behavior: HitTestBehavior.opaque,
                            onPointerDown: _onPointerDown,
                            onPointerMove: _onPointerMove,
                            onPointerUp: _onPointerUp,
                            onPointerCancel: _onPointerCancel,
                            child: Stack(
                              children: <Widget>[
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: GestureDetector(
                                    key: const ValueKey<String>(
                                      'ruler-handle-left',
                                    ),
                                    behavior: HitTestBehavior.opaque,
                                    child: const SizedBox(
                                      width: 44,
                                      height: 44,
                                    ),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: GestureDetector(
                                    key: const ValueKey<String>(
                                      'ruler-handle-right',
                                    ),
                                    behavior: HitTestBehavior.opaque,
                                    child: const SizedBox(
                                      width: 44,
                                      height: 44,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.barVisible)
                Positioned(
                  left: 0,
                  right: 0,
                  top: barTop,
                  child: Center(
                    child: RulerContextBar(
                      foreground: p.surfaceRaised,
                      background: p.text,
                      onInteractionStart: () =>
                          widget.onInteractionStart?.call(),
                      onRotate: widget.onRotate,
                      onMove: widget.onMove,
                      onHide: widget.onHide,
                      onOptions: widget.onOptions,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

