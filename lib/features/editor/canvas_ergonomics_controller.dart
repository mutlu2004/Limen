import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'canvas_view_transform.dart';

/// Tuval ergonomisi: parmakla uzun basma ile Yazım Modu <-> Kağıt/Zoom Modu
/// geçişi, zoom modunda iki parmakla zoom/pan/serbest döndürme ve yazım
/// modunda iki parmakla içe çimdikleyerek tek seferlik Geri Al.
///
/// Yalnızca [PointerDeviceKind.touch] kabul edilir; kalem/fare olayları
/// burada işlenmez, böylece "Çiz ve tut" ile çakışma olmaz.
class CanvasErgonomicsController extends ChangeNotifier {
  CanvasErgonomicsController({this.onUndoRequested});

  static const Duration holdDelay = Duration(milliseconds: 450);
  static const double pinchUndoThreshold = 0.85;
  static const double _holdSlop = 12.0;
  static String get transformBadgeText =>
      uiText('Kağıt / Zoom Modu — çıkmak için basılı tut');
  static String get writingBadgeText => uiText('Yazım Modu');

  /// Yazım modundaki içe çimdikleme geri alma isteği.
  VoidCallback? onUndoRequested;

  final CanvasViewTransform transform = CanvasViewTransform();

  bool _isCanvasTransformMode = false;
  bool get isCanvasTransformMode => _isCanvasTransformMode;

  String? _badgeText;
  String? get badgeText => _badgeText;

  bool _isPinching = false;

  /// En az iki parmak tuvalde mi (kaydırma görünümünü kilitlemek için)?
  bool get isPinching => _isPinching;

  final Map<int, Offset> _touchPoints = <int, Offset>{};
  Timer? _holdTimer;
  int? _holdPointer;
  Offset? _holdStart;
  bool _holdConsumed = false;
  bool _pinchUndoTriggered = false;

  bool _transformGestureActive = false;
  Matrix4? _gestureStartMatrix;
  Offset _gestureStartFocal = Offset.zero;
  Offset _gestureLastFocal = Offset.zero;
  double _gestureStartDistance = 1.0;
  double _gestureStartAngle = 0.0;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _cancelHoldTimer();
    super.dispose();
  }

  void setViewportSize(Size size) {
    if (size.width > 0 && size.height > 0) {
      transform.viewportSize = size;
    }
  }

  void zoomBy(double factor) {
    transform.zoomBy(factor);
    notifyListeners();
  }

  void resetZoom() {
    transform.reset();
    notifyListeners();
  }

  /// Mutlak matrisi uygular (1:1 A4 animasyonu için).
  void setMatrix(Matrix4 matrix) {
    transform.setMatrix(matrix);
    notifyListeners();
  }

  /// "1:1 A4" butonu için Kağıt/Zoom Modu'na geçer (rozeti gösterir).
  void enterTransformMode() {
    if (_isCanvasTransformMode) return;
    _isCanvasTransformMode = true;
    _resetGestureBaselines();
    _badgeText = transformBadgeText;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Mod geçişi (parmakla ~450 ms basılı tutma)
  // ---------------------------------------------------------------------------

  void _cancelHoldTimer() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  void _armHold(int pointer, Offset position) {
    _cancelHoldTimer();
    _holdPointer = pointer;
    _holdStart = position;
    _holdConsumed = false;
    _holdTimer = Timer(holdDelay, () => _completeLongPress(pointer));
  }

  void _completeLongPress(int pointer) {
    _holdTimer = null;
    if (_disposed) return;
    if (_holdPointer != pointer) return;
    if (_touchPoints.length != 1 || !_touchPoints.containsKey(pointer)) {
      return;
    }
    _holdPointer = null;
    _holdConsumed = true;
    _toggleTransformMode();
  }

  void _toggleTransformMode() {
    _isCanvasTransformMode = !_isCanvasTransformMode;
    _resetGestureBaselines();
    _badgeText = _isCanvasTransformMode ? transformBadgeText : writingBadgeText;
    unawaited(HapticFeedback.mediumImpact());
    notifyListeners();
  }

  /// Yazım Modu'na doğrudan dönmek için (ör. dış kontroller).
  void exitTransformMode() {
    if (!_isCanvasTransformMode) return;
    _toggleTransformMode();
  }

  // ---------------------------------------------------------------------------
  // Dokunma işaretçileri
  // ---------------------------------------------------------------------------

  void handlePointerDown(PointerDownEvent event) {
    if (_disposed || event.kind != PointerDeviceKind.touch) return;
    final bool firstTouch = _touchPoints.isEmpty;
    _touchPoints[event.pointer] = event.localPosition;
    if (firstTouch) {
      // Yazım modu rozeti bir sonraki dokunuşa kadar görünür kalır.
      final bool clearWritingBadge =
          !_isCanvasTransformMode && _badgeText == writingBadgeText;
      if (clearWritingBadge) _badgeText = null;
      _pinchUndoTriggered = false;
      _isPinching = false;
      _resetTransformGesture();
      _armHold(event.pointer, event.localPosition);
      if (clearWritingBadge) notifyListeners();
      return;
    }
    // İkinci parmak: uzun basmayı iptal et ve çoklu dokunuş hareketini başlat.
    _cancelHoldTimer();
    _holdPointer = null;
    _holdConsumed = true;
    _beginMultiTouch();
    notifyListeners();
  }

  void handlePointerMove(PointerMoveEvent event) {
    if (_disposed || !_touchPoints.containsKey(event.pointer)) return;
    _touchPoints[event.pointer] = event.localPosition;

    if (_touchPoints.length == 1) {
      final Offset? start = _holdStart;
      if (_holdPointer == event.pointer &&
          !_holdConsumed &&
          start != null &&
          (event.localPosition - start).distance > _holdSlop) {
        _cancelHoldTimer();
        _holdPointer = null;
      }
      return;
    }
    if (_touchPoints.length < 2) return;

    if (_isCanvasTransformMode) {
      _updateTransformGesture();
    } else {
      _updateWritingPinchUndo();
    }
  }

  void handlePointerEnd(PointerEvent event) {
    if (!_touchPoints.containsKey(event.pointer)) return;
    _touchPoints.remove(event.pointer);

    if (_holdPointer == event.pointer) {
      _cancelHoldTimer();
      _holdPointer = null;
      _holdStart = null;
    }

    if (_touchPoints.length < 2) {
      final bool wasPinching = _isPinching;
      _isPinching = false;
      if (_transformGestureActive) {
        transform.snapRotation(pivot: _gestureLastFocal);
        _resetTransformGesture();
      }
      if (wasPinching) notifyListeners();
    }

    if (_touchPoints.isEmpty) {
      _cancelHoldTimer();
      _holdPointer = null;
      _holdStart = null;
      _holdConsumed = false;
      _pinchUndoTriggered = false;
      _isPinching = false;
      _resetTransformGesture();
    }
  }

  void _resetGestureBaselines() {
    _isPinching = false;
    _resetTransformGesture();
  }

  void _resetTransformGesture() {
    _transformGestureActive = false;
    _gestureStartMatrix = null;
  }

  void _beginMultiTouch() {
    _isPinching = true;
    final List<Offset> points = _firstTwoTouchPoints();
    final Offset focal = (points[0] + points[1]) / 2;
    final Offset delta = points[1] - points[0];
    final double distance = math.max(delta.distance, 1.0);
    final double angle = math.atan2(delta.dy, delta.dx);
    _gestureStartFocal = focal;
    _gestureLastFocal = focal;
    _gestureStartDistance = distance;
    _gestureStartAngle = angle;
    if (_isCanvasTransformMode) {
      _transformGestureActive = true;
      _gestureStartMatrix = transform.matrix;
    } else {
      _resetTransformGesture();
    }
  }

  void _updateTransformGesture() {
    final Matrix4? startMatrix = _gestureStartMatrix;
    if (!_transformGestureActive || startMatrix == null) return;
    final List<Offset> points = _firstTwoTouchPoints();
    final Offset focal = (points[0] + points[1]) / 2;
    final Offset delta = points[1] - points[0];
    final double distance = math.max(delta.distance, 1.0);
    final double angle = math.atan2(delta.dy, delta.dx);
    _gestureLastFocal = focal;
    transform.applyGesture(
      startMatrix: startMatrix,
      startFocal: _gestureStartFocal,
      currentFocal: focal,
      startDistance: _gestureStartDistance,
      currentDistance: distance,
      startAngle: _gestureStartAngle,
      currentAngle: angle,
    );
    notifyListeners();
  }

  void _updateWritingPinchUndo() {
    if (_pinchUndoTriggered) return;
    final List<Offset> points = _firstTwoTouchPoints();
    final double distance = math.max((points[1] - points[0]).distance, 1.0);
    final double ratio = distance / _gestureStartDistance;
    if (ratio < pinchUndoThreshold) {
      _pinchUndoTriggered = true;
      onUndoRequested?.call();
    }
  }

  List<Offset> _firstTwoTouchPoints() {
    return _touchPoints.values.take(2).toList(growable: false);
  }
}
