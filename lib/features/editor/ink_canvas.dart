import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/ink/ink_codec.dart';
import '../../core/ink/pen_engine.dart';
import '../../core/ink/shape_geometry.dart';
import '../../data/database/app_database.dart';
import '../../data/models/object_hierarchy.dart';
import '../../data/models/stroke_style.dart';
import 'canvas_overlay.dart';
import 'editor_state.dart';
import 'ink_painter.dart';
import 'ink_palette.dart';
import 'paper_painter.dart';
import 'selection_ops.dart';
import 'text_edit_overlay.dart';

/// Sayfa tuvali: kâğıt arka planı, kayıtlı tüm nesneler (çizgi/şekil/metin/
/// yapışkan not/resim/çıkartma), aktif araç önizlemesi, seçim kaplaması ve
/// metin düzenleme alanı.
///
/// Girdi kuralları:
/// - Kalem/fosforlu/cetvel/şekil/lasso/silgi yalnız kalem (stylus), ters kalem
///   ve fareyle çalışır; parmak kaydırmaya kalır.
/// - Metin ve yapışkan not aracı dokunuşla (parmak veya kalem) yerleştirir.
/// - Yapışkan notun içine başlayan çizgi `parent_id` ile notun çocuğu olur;
///   noktalar notun sol-üst köşesine göre göreli kaydedilir.
/// - Kalemle çizip sonunda beklemek (450 ms) şekil tanımayı tetikler.
class InkCanvas extends StatefulWidget {
  const InkCanvas({
    super.key,
    required this.pageSize,
    required this.paperStyle,
    required this.paperColor,
    required this.lineColor,
    required this.objects,
    required this.state,
    required this.eraserColor,
    required this.selectionColor,
    required this.laserColor,
    required this.onStrokeCompleted,
    required this.onEraseAlong,
    required this.onShapeCompleted,
    required this.onRecognizedShape,
    required this.onLassoFreehand,
    required this.onLassoRect,
    required this.onQuickSelect,
    required this.onLaserUsed,
    required this.onPlaceText,
    required this.onPlaceSticky,
    required this.onTextDraftChanged,
    required this.onCommitTextEdit,
    required this.onMoveSelection,
    this.images = const <String, ui.Image>{},
    this.background,
    this.searchHighlightIds = const <String>{},
    this.searchHighlightColor,
  });

  final Size pageSize;
  final String paperStyle;
  final Color paperColor;
  final Color lineColor;
  final List<PageObjectRow> objects;
  final EditorState state;
  final Color eraserColor;
  final Color selectionColor;
  final Color laserColor;
  final Map<String, ui.Image> images;
  final void Function(Float32List ink, String? parentId) onStrokeCompleted;
  final void Function(List<Offset> path, double radius) onEraseAlong;
  final ValueChanged<ShapeDraft> onShapeCompleted;
  final ValueChanged<RecognizedShape> onRecognizedShape;
  final void Function(List<Offset> polygon) onLassoFreehand;
  final ValueChanged<Rect> onLassoRect;
  final ValueChanged<Offset> onQuickSelect;
  final VoidCallback onLaserUsed;
  final ValueChanged<Offset> onPlaceText;
  final ValueChanged<Offset> onPlaceSticky;
  final ValueChanged<String> onTextDraftChanged;
  final VoidCallback onCommitTextEdit;

  /// Lasso ile seçili nesneleri sürükleyerek taşıma (sayfa koordinatı farkı).
  final ValueChanged<Offset> onMoveSelection;

  /// PDF sayfalarında kâğıt deseni yerine geçen arka plan katmanı.
  final Widget? background;

  /// S13 arama sonucundan gelince çerçevelenecek metin/yapışkan not kimlikleri.
  final Set<String> searchHighlightIds;
  final Color? searchHighlightColor;

  @override
  State<InkCanvas> createState() => _InkCanvasState();
}

class _InkCanvasState extends State<InkCanvas>
    with SingleTickerProviderStateMixin {
  static const Duration _holdDelay = Duration(milliseconds: 450);
  static const Duration _laserFade = Duration(milliseconds: 900);

  final List<double> _draft = <double>[];
  final _draftRevision = ValueNotifier<int>(0);
  Timer? _predictionExpiry;
  Offset? _prediction;
  bool _buttonEraser = false;

  void _refreshDraft([Offset? tip]) {
    _predictionExpiry?.cancel();
    _prediction = tip;
    if (tip != null) {
      _predictionExpiry = Timer(
        const Duration(milliseconds: 24),
        _refreshDraft,
      );
    }
    _draftRevision.value++;
  }

  final List<Offset> _eraserPath = <Offset>[];
  int _eraserRevision = 0;
  int? _activePointer;
  int _strokeStartMs = 0;
  double _strokeStartPressure = 0.5;
  Size _canvasSize = Size.zero;

  bool _shaping = false;
  Offset? _shapeStart;
  Offset? _shapeCurrent;

  bool _lassoDragging = false;
  Offset? _lassoStart;
  Offset? _lassoCurrent;
  final List<Offset> _lassoPoints = <Offset>[];

  final List<Offset> _laserPoints = <Offset>[];
  Timer? _laserTimer;
  Timer? _holdTimer;
  bool _holdArmed = false;

  String? _strokeParentId;
  Offset _strokeOrigin = Offset.zero;
  Offset? _pendingTapLogical;

  Set<String> _movingIds = <String>{};
  Offset _moveStart = Offset.zero;
  Offset _moveDelta = Offset.zero;

  late final AnimationController _gifController;

  EditorState get _state => widget.state;

  bool get _readOnly => _state.readOnly;

  @override
  void initState() {
    super.initState();
    _gifController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _syncGifAnimation();
  }

  @override
  void didUpdateWidget(covariant InkCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncGifAnimation();
  }

  bool get _hasAnimatedElement => widget.objects.any(
    (PageObjectRow o) =>
        o.kind == 'element' && o.props.contains('"is_gif":true'),
  );

  void _syncGifAnimation() {
    if (_hasAnimatedElement) {
      if (!_gifController.isAnimating) _gifController.repeat();
    } else if (_gifController.isAnimating) {
      _gifController.stop();
    }
  }

  @override
  void dispose() {
    _predictionExpiry?.cancel();
    _draftRevision.dispose();
    _gifController.dispose();
    _laserTimer?.cancel();
    _holdTimer?.cancel();
    super.dispose();
  }

  Offset _toLogical(Offset local) {
    if (_canvasSize.isEmpty) return Offset.zero;
    final double x = (local.dx / _canvasSize.width * widget.pageSize.width)
        .clamp(0.0, widget.pageSize.width);
    final double y = (local.dy / _canvasSize.height * widget.pageSize.height)
        .clamp(0.0, widget.pageSize.height);
    return Offset(x, y);
  }

  double _pressure(PointerEvent event) {
    if (event.kind == PointerDeviceKind.stylus &&
        _state.tool == EditorTool.pen) {
      return stylusPressure(
        pressure: event.pressure,
        maxPressure: event.pressureMax,
        tilt: event.tilt,
        type: _state.penType,
        previous: event is PointerMoveEvent && _draft.isNotEmpty
            ? _draft[_draft.length - 2]
            : null,
      );
    }
    final double p = event.pressure;
    if (p <= 0) return 0.5;
    return p.clamp(0.0, 1.0);
  }

  StrokeStyle _draftStyle() {
    final EditorState s = _state;
    switch (s.tool) {
      case EditorTool.highlighter:
        return StrokeStyle(
          tool: 'highlighter',
          color: s.highlighterColor,
          width: s.highlighterWidth,
          opacity: s.highlighterOpacity,
          pattern: 'solid',
        );
      case EditorTool.tape:
        return StrokeStyle(
          tool: 'tape',
          color: s.tapeColor,
          width: s.tapeWidth,
          opacity: InkPalette.tapeOpacity,
          pattern: 'solid',
        );
      case EditorTool.pencil:
        return StrokeStyle(
          tool: 'pencil',
          preset: 'graphite',
          color: s.penColor,
          width: s.penWidth,
          opacity: 0.86,
          pattern: s.penPattern,
        );
      case EditorTool.pen:
        return StrokeStyle(
          tool: 'pen',
          color: s.penColor,
          width: s.penWidth,
          opacity: s.penOpacity,
          pattern: s.penPattern,
          penType: s.penType.key,
          pressureSensitivity: s.pressureSensitivity,
          stabilization: s.penStabilization,
          tipSharpness: s.tipSharpness,
        );
      default:
        return StrokeStyle(
          tool: 'pen',
          color: s.penColor,
          width: s.penWidth,
          opacity: s.penOpacity,
          pattern: s.tool == EditorTool.ruler ? 'solid' : s.penPattern,
        );
    }
  }

  bool _holdEnabledFor(EditorTool tool) => switch (tool) {
    EditorTool.pen => _state.penDrawHold,
    EditorTool.pencil => _state.pencilDrawAndHold,
    _ => false,
  };

  bool _straightModeFor(EditorTool tool) => switch (tool) {
    EditorTool.highlighter => _state.highlighterStraightLine,
    EditorTool.tape => _state.tapeStraight,
    _ => false,
  };

  void _armHoldTimer() {
    _holdTimer?.cancel();
    if (!_holdEnabledFor(_state.tool)) return;
    _holdTimer = Timer(_holdDelay, () {
      if (mounted && _activePointer != null) _holdArmed = true;
    });
  }

  void _scheduleLaserClear() {
    _laserTimer?.cancel();
    _laserTimer = Timer(_laserFade, () {
      if (!mounted) return;
      setState(_laserPoints.clear);
    });
  }

  void _clearGestureState() {
    _draft.clear();
    _eraserPath.clear();
    _shaping = false;
    _shapeStart = null;
    _shapeCurrent = null;
    _lassoDragging = false;
    _lassoStart = null;
    _lassoCurrent = null;
    _lassoPoints.clear();
    _holdArmed = false;
    _strokeParentId = null;
    _strokeOrigin = Offset.zero;
    _pendingTapLogical = null;
    _movingIds = <String>{};
    _moveDelta = Offset.zero;
  }

  /// [point] sayfa koordinatında en üstteki yapışkan notu bulur.
  PageObjectRow? _stickyAt(Offset point) {
    PageObjectRow? found;
    for (final PageObjectRow row in widget.objects) {
      if (row.kind != 'sticky' || row.parentId != null) continue;
      final Rect rect = Rect.fromLTWH(row.x, row.y, row.width, row.height);
      if (!rect.contains(point)) continue;
      if (found == null || row.zIndex > found.zIndex) found = row;
    }
    return found;
  }

  /// Dokunuşla yerleştirme (metin/yapışkan) veya açık metin düzenlemesini bitirme.
  void _handleCanvasTap(Offset logical) {
    if (_readOnly) return;
    if (_state.editingTextId != null) {
      widget.onCommitTextEdit();
      return;
    }
    if (_state.tool == EditorTool.text) {
      widget.onPlaceText(logical);
    } else if (_state.tool == EditorTool.sticky) {
      widget.onPlaceSticky(logical);
    }
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_readOnly) return;
    if (_activePointer != null) return;
    _canvasSize = context.size ?? _canvasSize;
    if (_canvasSize.isEmpty) return;
    final Offset logical = _toLogical(event.localPosition);
    if (_state.editingTextId != null) {
      widget.onCommitTextEdit();
      return;
    }
    // Düğmeyi ilk temasta oku. Hareket ortasında bırakmak çizgiye dönüşmez.
    _buttonEraser =
        event.kind == PointerDeviceKind.stylus &&
        (event.buttons & kPrimaryStylusButton) != 0;
    final EditorTool tool = _buttonEraser ? EditorTool.eraser : _state.tool;
    _activePointer = event.pointer;
    _strokeStartMs = event.timeStamp.inMilliseconds;

    if (tool == EditorTool.text || tool == EditorTool.sticky) {
      // Kalem/fare dokunuşu: pointer-up'ta yerleştir.
      _pendingTapLogical = logical;
      return;
    }
    _pendingTapLogical = null;

    switch (tool) {
      case EditorTool.pen:
      case EditorTool.pencil:
      case EditorTool.tape:
      case EditorTool.highlighter:
      case EditorTool.ruler:
        final PageObjectRow? sticky = tool == EditorTool.ruler
            ? null
            : _stickyAt(logical);
        _strokeParentId = sticky?.id;
        _strokeOrigin = sticky == null
            ? Offset.zero
            : Offset(sticky.x, sticky.y);
        _strokeStartPressure = _pressure(event);
        final Offset local = logical - _strokeOrigin;
        _draft
          ..clear()
          ..addAll(<double>[local.dx, local.dy, _strokeStartPressure, 0]);
        _holdArmed = false;
        if (tool == EditorTool.pen || tool == EditorTool.pencil) {
          _armHoldTimer();
        }
        _refreshDraft();
      case EditorTool.eraser:
        _eraserPath
          ..clear()
          ..add(logical);
        setState(() => _eraserRevision++);
      case EditorTool.shape:
        _shaping = true;
        _shapeStart = logical;
        _shapeCurrent = logical;
        setState(() {});
      case EditorTool.lasso:
        // Seçili bir nesnenin üzerinden başlayan sürükleme seçimi taşır.
        if (_state.selectedIds.isNotEmpty) {
          final String? hit = hitTestObjectId(
            widget.objects,
            logical,
            _state.lassoFilter,
          );
          if (hit != null && _state.selectedIds.contains(hit)) {
            _movingIds = Set<String>.of(_state.selectedIds);
            _moveStart = logical;
            _moveDelta = Offset.zero;
            setState(() {});
            return;
          }
        }
        _lassoDragging = false;
        _lassoStart = logical;
        _lassoCurrent = logical;
        _lassoPoints
          ..clear()
          ..add(logical);
        setState(() {});
      case EditorTool.laser:
        _laserTimer?.cancel();
        _laserPoints
          ..clear()
          ..add(logical);
        setState(() {});
      case EditorTool.text:
      case EditorTool.sticky:
        break;
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer) return;
    final Offset logical = _toLogical(event.localPosition);
    final EditorTool tool = _buttonEraser ? EditorTool.eraser : _state.tool;

    switch (tool) {
      case EditorTool.pen:
      case EditorTool.pencil:
      case EditorTool.highlighter:
      case EditorTool.tape:
        final Offset rawLocal = logical - _strokeOrigin;
        Offset local = rawLocal;
        final double stabilization = tool == EditorTool.pen
            ? _state.penStabilization
            : (tool == EditorTool.highlighter
                  ? _state.highlighterStabilization
                  : 0);
        if ((tool == EditorTool.pen || tool == EditorTool.highlighter) &&
            stabilization > 0) {
          final int base = _draft.length - kInkStride;
          final Offset previous = Offset(_draft[base], _draft[base + 1]);
          local = stabilizeInkPoint(
            previous: previous,
            raw: rawLocal,
            stabilization: stabilization,
          );
        }
        final int elapsed = event.timeStamp.inMilliseconds - _strokeStartMs;
        if (_straightModeFor(tool)) {
          final Offset start = Offset(_draft[0], _draft[1]);
          _draft
            ..clear()
            ..addAll(<double>[
              start.dx,
              start.dy,
              _strokeStartPressure,
              0,
              local.dx,
              local.dy,
              _pressure(event),
              elapsed.clamp(0, 60000).toDouble(),
            ]);
          _refreshDraft();
          return;
        }
        _draft.addAll(<double>[
          local.dx,
          local.dy,
          _pressure(event),
          elapsed.clamp(0, 60000).toDouble(),
        ]);
        if (tool == EditorTool.pen || tool == EditorTool.pencil) {
          if (_holdEnabledFor(tool)) {
            _holdArmed = false;
            _armHoldTimer();
          }
        }
        final bool predict =
            event.kind == PointerDeviceKind.stylus &&
            (tool == EditorTool.pen || tool == EditorTool.pencil) &&
            _state.penPattern == 'solid';
        _refreshDraft(predict ? predictInkTip(_draft) : null);
      case EditorTool.ruler:
        final Offset local = logical - _strokeOrigin;
        final Offset start = Offset(_draft[0], _draft[1]);
        final double radians = _state.rulerAngle * math.pi / 180;
        final Offset dir = Offset(math.cos(radians), math.sin(radians));
        final Offset delta = local - start;
        final double projection = delta.dx * dir.dx + delta.dy * dir.dy;
        final Offset end = projection.abs() < 1
            ? local
            : start + dir * projection;
        final int elapsed = event.timeStamp.inMilliseconds - _strokeStartMs;
        _draft
          ..clear()
          ..addAll(<double>[
            start.dx,
            start.dy,
            _pressure(event),
            0,
            end.dx,
            end.dy,
            _pressure(event),
            elapsed.clamp(0, 60000).toDouble(),
          ]);
        _refreshDraft();
      case EditorTool.eraser:
        if (_eraserPath.isEmpty ||
            (logical - _eraserPath.last).distance >= 0.8) {
          _eraserPath.add(logical);
          setState(() => _eraserRevision++);
        }
      case EditorTool.shape:
        _shapeCurrent = logical;
        setState(() {});
      case EditorTool.lasso:
        if (_movingIds.isNotEmpty) {
          _moveDelta = logical - _moveStart;
          setState(() {});
          return;
        }
        final Offset? start = _lassoStart;
        _lassoCurrent = logical;
        if (start != null &&
            !_lassoDragging &&
            (logical - start).distance >= 4) {
          _lassoDragging = true;
        }
        if (_lassoDragging &&
            _state.lassoType == LassoType.freehand &&
            (_lassoPoints.isEmpty ||
                (logical - _lassoPoints.last).distance >= 1.0)) {
          _lassoPoints.add(logical);
        }
        setState(() {});
      case EditorTool.laser:
        if (_state.laserMode == LaserMode.dot) {
          _laserPoints
            ..clear()
            ..add(logical);
        } else if (_laserPoints.isEmpty ||
            (logical - _laserPoints.last).distance >= 0.8) {
          _laserPoints.add(logical);
        }
        setState(() {});
      case EditorTool.text:
      case EditorTool.sticky:
        _pendingTapLogical = logical;
        setState(() {});
    }
  }

  void _handlePointerUp(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    _activePointer = null;
    _holdTimer?.cancel();
    final EditorTool tool = _buttonEraser ? EditorTool.eraser : _state.tool;

    _buttonEraser = false;
    if (tool == EditorTool.text || tool == EditorTool.sticky) {
      final Offset? logical = _pendingTapLogical;
      _pendingTapLogical = null;
      if (logical != null) {
        if (tool == EditorTool.text) {
          widget.onPlaceText(logical);
        } else {
          widget.onPlaceSticky(logical);
        }
      }
      return;
    }

    switch (tool) {
      case EditorTool.eraser:
        final List<Offset> path = List<Offset>.of(_eraserPath);
        _eraserPath.clear();
        setState(() => _eraserRevision++);
        if (path.isNotEmpty) {
          widget.onEraseAlong(path, InkPalette.eraserRadius);
        }
      case EditorTool.laser:
        _scheduleLaserClear();
        setState(() {});
        widget.onLaserUsed();
      case EditorTool.shape:
        final Offset? start = _shapeStart;
        final Offset? end = _shapeCurrent;
        final bool valid =
            start != null && end != null && (end - start).distance >= 3;
        _shaping = false;
        _shapeStart = null;
        _shapeCurrent = null;
        setState(() {});
        if (valid) {
          widget.onShapeCompleted(
            shapeDraftForDrag(_state.shapeKind, start, end),
          );
        }
      case EditorTool.lasso:
        if (_movingIds.isNotEmpty) {
          final Offset delta = _moveDelta;
          _movingIds = <String>{};
          _moveDelta = Offset.zero;
          setState(() {});
          if (delta.distance >= 1) widget.onMoveSelection(delta);
          return;
        }
        final Offset? start = _lassoStart;
        final Offset? end = _lassoCurrent;
        final bool dragging = _lassoDragging;
        final bool rectangular = _state.lassoType == LassoType.rectangular;
        final List<Offset> polygon = List<Offset>.of(_lassoPoints);
        if (end != null) polygon.add(end);
        _lassoDragging = false;
        _lassoStart = null;
        _lassoCurrent = null;
        _lassoPoints.clear();
        setState(() {});
        if (start == null || end == null) {
          return;
        }
        if (!dragging || (end - start).distance < 4) {
          widget.onQuickSelect(start);
        } else if (rectangular) {
          widget.onLassoRect(Rect.fromPoints(start, end));
        } else {
          widget.onLassoFreehand(polygon);
        }
      case EditorTool.pen:
      case EditorTool.pencil:
      case EditorTool.highlighter:
      case EditorTool.tape:
      case EditorTool.ruler:
        final bool armed = _holdArmed;
        final String? parentId = _strokeParentId;
        _holdArmed = false;
        _strokeParentId = null;
        _strokeOrigin = Offset.zero;
        if (_draft.length < kInkStride) {
          _draft.clear();
          _refreshDraft();
          return;
        }
        final Float32List ink = Float32List.fromList(_draft);
        _draft.clear();
        _refreshDraft();
        if ((tool == EditorTool.pen || tool == EditorTool.pencil) &&
            parentId == null &&
            armed &&
            _holdEnabledFor(tool)) {
          final List<Offset> points = decodeInkPoints(ink)
              .map((InkPoint p) => p.offset)
              .toList(growable: false);
          final RecognizedShape? recognized = recognizeShape(points);
          if (recognized != null) {
            widget.onRecognizedShape(recognized);
            return;
          }
        }
        widget.onStrokeCompleted(ink, parentId);
      case EditorTool.text:
      case EditorTool.sticky:
        break;
    }
  }

  void _handlePointerCancel(PointerEvent event) {
    if (event.pointer != _activePointer) return;
    _activePointer = null;
    _holdTimer?.cancel();
    _laserTimer?.cancel();
    setState(() {
      _buttonEraser = false;
      _clearGestureState();
      _laserPoints.clear();
      _refreshDraft();
      _eraserRevision++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final EditorState state = widget.state;
    final StrokeStyle draftStyle = _draftStyle();
    final List<PageObjectRow> selectedRows = <PageObjectRow>[
      for (final PageObjectRow row in widget.objects)
        if (state.selectedIds.contains(row.id)) row,
    ];
    final List<PageObjectRow> searchHighlightRows = <PageObjectRow>[
      for (final PageObjectRow row in widget.objects)
        if (widget.searchHighlightIds.contains(row.id)) row,
    ];
    final Map<String, Offset> origins = buildObjectOrigins(widget.objects);
    final PageObjectRow? editingRow = state.editingTextId == null
        ? null
        : widget.objects
              .where((PageObjectRow o) => o.id == state.editingTextId)
              .firstOrNull;

    ShapeDraft? shapePreview;
    if (_shaping && _shapeStart != null && _shapeCurrent != null) {
      shapePreview = shapeDraftForDrag(
        state.shapeKind,
        _shapeStart!,
        _shapeCurrent!,
      );
    }

    List<Offset>? lassoPolygon;
    Rect? lassoRect;
    if (_lassoStart != null && _lassoCurrent != null) {
      if (state.lassoType == LassoType.rectangular) {
        lassoRect = Rect.fromPoints(_lassoStart!, _lassoCurrent!);
      } else if (_lassoDragging) {
        lassoPolygon = <Offset>[..._lassoPoints, _lassoCurrent!];
      }
    }

    return Semantics(
      label: uiText('Sayfa tuvali'),
      container: true,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          _canvasSize = constraints.biggest;
          final double scaleX = _canvasSize.width / widget.pageSize.width;
          final double scaleY = _canvasSize.height / widget.pageSize.height;
          final Widget canvas = RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: <Type, GestureRecognizerFactory<GestureRecognizer>>{
              _InkGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<_InkGestureRecognizer>(
                    () => _InkGestureRecognizer(),
                    (_InkGestureRecognizer instance) {
                      instance
                        ..onDown = _handlePointerDown
                        ..onMove = _handlePointerMove
                        ..onUp = _handlePointerUp
                        ..onCancel = _handlePointerCancel;
                    },
                  ),
            },
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                widget.background ??
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: PaperPainter(
                          paperStyle: widget.paperStyle,
                          paperColor: widget.paperColor,
                          lineColor: widget.lineColor,
                        ),
                      ),
                    ),
                RepaintBoundary(
                  child: CustomPaint(
                    key: const ValueKey<String>('committed-ink-layer'),
                    painter: CommittedInkPainter(
                      objects: widget.objects,
                      pageSize: widget.pageSize,
                      images: widget.images,
                      animationPhase: _gifController.value,
                      editingObjectId: state.editingTextId,
                      previewMovingIds: _movingIds,
                      previewDelta: _moveDelta,
                    ),
                  ),
                ),
                RepaintBoundary(
                  child: ValueListenableBuilder<int>(
                    valueListenable: _draftRevision,
                    builder: (context, revision, child) => CustomPaint(
                      key: const ValueKey<String>('draft-ink-layer'),
                      willChange: _draft.isNotEmpty,
                      painter: DraftInkPainter(
                        points: _draft,
                        revision: revision,
                        style: draftStyle,
                        pageSize: widget.pageSize,
                        origin: _strokeOrigin,
                        prediction: _prediction,
                      ),
                    ),
                  ),
                ),
                if (_eraserPath.isNotEmpty)
                  CustomPaint(
                    key: const ValueKey<String>('eraser-layer'),
                    painter: EraserTrailPainter(
                      path: _eraserPath,
                      revision: _eraserRevision,
                      radius: effectiveEraserRadius(
                        state.eraserMode,
                        scale: state.eraserScale,
                      ),
                      color: widget.eraserColor,
                      pageSize: widget.pageSize,
                    ),
                  ),
                IgnorePointer(
                  child: CustomPaint(
                    key: const ValueKey<String>('canvas-overlay-layer'),
                    painter: CanvasOverlayPainter(
                      pageSize: widget.pageSize,
                      selectedRows: selectedRows,
                      origins: origins,
                      previewMovingIds: _movingIds,
                      previewDelta: _moveDelta,
                      selectionColor: widget.selectionColor,
                      lassoPolygon: lassoPolygon,
                      lassoRect: lassoRect,
                      shapePreview: shapePreview,
                      laserPoints: List<Offset>.of(_laserPoints),
                      laserIsLine: state.laserMode == LaserMode.line,
                      laserColor: widget.laserColor,
                      searchHighlightRows: searchHighlightRows,
                      searchHighlightColor: widget.searchHighlightColor,
                    ),
                  ),
                ),
                if (editingRow != null)
                  Positioned(
                    left: editingRow.x * scaleX,
                    top: editingRow.y * scaleY,
                    width: math.max(80, editingRow.width * scaleX),
                    height: math.max(40, editingRow.height * scaleY),
                    child: TextEditOverlay(
                      key: ValueKey<String>('text-edit-${editingRow.id}'),
                      row: editingRow,
                      initialText: state.editingDraft,
                      scale: scaleX,
                      onChanged: widget.onTextDraftChanged,
                      onCommit: widget.onCommitTextEdit,
                    ),
                  ),
              ],
            ),
          );
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapUp: (TapUpDetails details) =>
                _handleCanvasTap(_toLogical(details.localPosition)),
            child: canvas,
          );
        },
      ),
    );
  }
}

/// Yalnız kalem/fare işaretçilerini kabul eden, arenayı hemen kazanan tanıyıcı.
/// Dokunma işaretçileri arenaya girmez; sayfa kaydırma/kıstırma onlarla çalışır.
class _InkGestureRecognizer extends OneSequenceGestureRecognizer {
  _InkGestureRecognizer();

  void Function(PointerDownEvent event)? onDown;
  void Function(PointerMoveEvent event)? onMove;
  void Function(PointerEvent event)? onUp;
  void Function(PointerEvent event)? onCancel;
  int? _pointer;

  bool _accepts(PointerDeviceKind kind) {
    return kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus ||
        kind == PointerDeviceKind.mouse;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_pointer != null || !_accepts(event.kind)) return;
    _pointer = event.pointer;
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
    onDown?.call(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    if (event is PointerMoveEvent) {
      onMove?.call(event);
    } else if (event is PointerUpEvent) {
      onUp?.call(event);
      _pointer = null;
      stopTrackingPointer(event.pointer);
      resolvePointer(event.pointer, GestureDisposition.accepted);
    } else if (event is PointerCancelEvent) {
      onCancel?.call(event);
      _pointer = null;
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void rejectGesture(int pointer) {
    stopTrackingPointer(pointer);
    if (_pointer == pointer) _pointer = null;
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'ink canvas';
}
