import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ids/id_generator.dart';
import '../../core/ink/ink_codec.dart';
import '../../core/ink/ink_eraser.dart';
import '../../core/ink/pen_engine.dart';
import '../../core/ink/shape_geometry.dart';
import '../../core/units/paper_units.dart';
import '../../data/database/app_database.dart';
import '../../data/models/editor_preferences.dart';
import '../../data/models/element_catalog.dart';
import '../../data/models/object_content.dart';
import '../../data/models/object_hierarchy.dart';
import '../../data/models/object_ops.dart';
import '../../data/models/shape_style.dart';
import '../../data/models/stroke_style.dart';
import '../../data/repositories/object_repository.dart';
import '../../data/repositories/settings_repository.dart';
import 'edit_history.dart';
import 'editor_state.dart';
import 'ink_palette.dart';
import 'pen_type_settings.dart';
import 'selection_ops.dart';

/// Editör durum denetleyicisi: araçlar, stiller, çizgi/şekil kaydı, silme,
/// lasso seçimi, nesne menüsü işlemleri, geri al/ileri al ve salt okunur.
class EditorController extends StateNotifier<EditorState> {
  EditorController({
    required ObjectRepository objectRepo,
    required String pageId,
    IdGenerator? ids,
    int Function()? clock,
    SettingsRepository? settingsRepo,
  }) : _repo = objectRepo,
       _pageId = pageId,
       _ids = ids ?? UuidV7Generator(),
       _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch),
       _settingsRepo = settingsRepo, // ignore: prefer_initializing_formals
       _history = EditHistory(objectRepo),
       super(const EditorState()) {
    _subscription = _repo
        .watchPageObjects(pageId)
        .listen(
          _onObjects,
          onError: (Object error, StackTrace stack) {
            _setError();
          },
        );
    if (_settingsRepo != null) unawaited(_restorePreferences());
  }

  final ObjectRepository _repo;
  final String _pageId;
  final IdGenerator _ids;
  final int Function() _clock;
  final SettingsRepository? _settingsRepo;
  final EditHistory _history;
  StreamSubscription<List<PageObjectRow>>? _subscription;

  List<PageObjectRow> _clipboard = const <PageObjectRow>[];
  int _pasteCount = 0;
  bool _alignObjects = true;
  bool _prefsTouched = false;
  Future<void> _persistQueue = Future<void>.value();
  Size _pageSize = const Size(595.28, 841.89);

  int _nowMs() => _clock();

  List<PageObjectRow> get _selectedRows => state.objects
      .where((PageObjectRow o) => state.selectedIds.contains(o.id))
      .toList(growable: false);

  void _onObjects(List<PageObjectRow> objects) {
    if (!mounted) return;
    final Set<String> live = objects.map((PageObjectRow o) => o.id).toSet();
    final Set<String> selected = state.selectedIds.where(live.contains).toSet();
    state = state.copyWith(
      objects: objects,
      selectedIds: selected,
      isLoading: false,
      canUndo: _history.canUndo,
      canRedo: _history.canRedo,
    );
  }

  void _setError([String? message]) {
    if (!mounted) return;
    state = state.copyWith(
      errorMessage: message ?? uiText('Değişiklik kaydedilemedi. Tekrar dene.'),
      canUndo: _history.canUndo,
      canRedo: _history.canRedo,
    );
  }

  void clearError() {
    if (!mounted || state.errorMessage == null) return;
    state = state.copyWith(clearError: true);
  }

  /// Sayfa boyutu (hizalama kenarı yapıştırması için).
  void setPageSize(Size size) {
    if (size.width > 0 && size.height > 0) _pageSize = size;
  }

  /// S25 "Nesneleri Hizala" anahtarının canlı değeri.
  void setAlignObjects(bool value) {
    _alignObjects = value;
  }

  bool get alignObjects => _alignObjects;

  // ---------------------------------------------------------------------------
  // Tercih yükleme / kaydetme (#22, #44)
  // ---------------------------------------------------------------------------

  Future<void> _restorePreferences() async {
    final SettingsRepository? repo = _settingsRepo;
    if (repo == null) return;
    try {
      final AppSettingsRow settings = await repo.get();
      if (!mounted || _prefsTouched) return;
      final Map<String, dynamic> styles = parseToolStyles(settings.toolStyles);
      EditorState next = state.copyWith(
        lassoFilter: parseLassoFilter(settings.lassoFilter),
      );
      _alignObjects = settings.alignObjects == 1;

      final Map<String, dynamic>? pen = toolStyleMap(styles['pen']);
      if (pen != null) {
        final PenType restoredType = pen['pen_type'] is String
            ? PenType.fromKey(pen['pen_type'] as String)
            : next.penType;
        final Map<PenType, PenTypeSettings> restoredSettings =
            Map<PenType, PenTypeSettings>.of(next.penSettings);
        final Map<String, dynamic>? types = toolStyleMap(pen['types']);
        for (final PenType type in PenType.values) {
          final Map<String, dynamic>? map = toolStyleMap(
            types?[type.key] ?? pen[type.key],
          );
          if (map == null) continue;
          final double? pressure = doubleFromStyle(map['pressure_sensitivity']);
          final double? stabilization = doubleFromStyle(map['stabilization']);
          final double? sharpness = doubleFromStyle(
            map['tip_sharpness'] ?? map['sharpness'],
          );
          final Object? drawHold = map['draw_and_hold'] ?? map['drawHold'];
          restoredSettings[type] = PenTypeSettings(
            pressureSensitivity:
                pressure?.clamp(0.0, 1.0) ?? kDefaultPressureSensitivity,
            stabilization:
                stabilization?.clamp(0.0, 1.0) ?? kDefaultPenStabilization,
            tipSharpness: sharpness?.clamp(0.0, 1.0) ?? kDefaultTipSharpness,
            drawAndHold: drawHold is bool ? drawHold : true,
          );
        }
        final PenTypeSettings current =
            restoredSettings[restoredType] ?? const PenTypeSettings();
        final double? pressure = doubleFromStyle(pen['pressure_sensitivity']);
        final double? stabilization = doubleFromStyle(pen['stabilization']);
        final double? sharpness = doubleFromStyle(
          pen['tip_sharpness'] ?? pen['sharpness'],
        );
        final Object? drawHold = pen['draw_and_hold'] ?? pen['drawHold'];
        restoredSettings[restoredType] = current.copyWith(
          pressureSensitivity: pressure?.clamp(0.0, 1.0),
          stabilization: stabilization?.clamp(0.0, 1.0),
          tipSharpness: sharpness?.clamp(0.0, 1.0),
          drawAndHold: drawHold is bool ? drawHold : null,
        );
        next = next.copyWith(
          penColor: intFromStyle(pen['color']),
          penWidth: doubleFromStyle(pen['width']),
          penOpacity: doubleFromStyle(pen['opacity']),
          penPattern: pen['pattern'] == 'dashed' || pen['pattern'] == 'solid'
              ? pen['pattern'] as String
              : null,
          penType: restoredType,
          penSettings: restoredSettings,
        );
      }
      final Map<String, dynamic>? tape = toolStyleMap(styles['tape']);
      if (tape != null) {
        next = next.copyWith(
          tapeColor: intFromStyle(tape['color']),
          tapeWidth: doubleFromStyle(tape['width']),
          tapeStraight: boolFromStyle(
            tape['straight'] ?? tape['straight_line'] ?? tape['straightLine'],
          ),
        );
      }
      final Map<String, dynamic>? highlighter = toolStyleMap(
        styles['highlighter'],
      );
      if (highlighter != null) {
        final double? stabilization = doubleFromStyle(
          highlighter['stabilization'],
        );
        next = next.copyWith(
          highlighterColor: intFromStyle(highlighter['color']),
          highlighterWidth: doubleFromStyle(highlighter['width']),
          highlighterOpacity: doubleFromStyle(highlighter['opacity']),
          highlighterStabilization: stabilization?.clamp(0.0, 1.0),
          highlighterStraightLine: boolFromStyle(
            highlighter['straight_line'] ??
                highlighter['straightLine'] ??
                highlighter['straight'],
          ),
        );
      }
      final Map<String, dynamic>? pencil = toolStyleMap(styles['pencil']);
      if (pencil != null) {
        next = next.copyWith(
          pencilDrawAndHold: boolFromStyle(
            pencil['draw_and_hold'] ?? pencil['drawHold'],
          ),
        );
      }
      final Map<String, dynamic>? eraser = toolStyleMap(styles['eraser']);
      if (eraser != null) {
        final String? mode = eraser['mode'] as String?;
        final Map<String, bool>? filter = eraserFilterFromStyle(
          eraser['filter'],
        );
        final Set<String>? eraserFilter = filter?.entries
            .where((MapEntry<String, bool> e) => e.value)
            .map((MapEntry<String, bool> e) => e.key)
            .toSet();
        final double? size = doubleFromStyle(eraser['size']);
        final Object? autoDeselect = eraser['auto_deselect'];
        next = next.copyWith(
          eraserMode: _eraserModeFromName(mode),
          eraserFilter: eraserFilter,
          eraserScale: size != null && size > 0 ? size : null,
          eraserAutoDeselect: autoDeselect is bool ? autoDeselect : null,
        );
      }
      final Map<String, dynamic>? shape = toolStyleMap(styles['shape']);
      if (shape != null) {
        next = next.copyWith(
          shapeKind: ShapeKind.fromKey(shape['kind'] as String?),
          shapeColor: intFromStyle(shape['color']),
          shapeWidth: doubleFromStyle(shape['width']),
          shapeDashed: boolFromStyle(shape['dash']),
          shapeFill: boolFromStyle(shape['fill']),
          shapeRecognition: boolFromStyle(shape['recognition']),
        );
      }
      final Map<String, dynamic>? lasso = toolStyleMap(styles['lasso']);
      if (lasso != null) {
        next = next.copyWith(
          lassoType: _lassoTypeFromName(lasso['type'] as String?),
        );
      }
      final Map<String, dynamic>? laser = toolStyleMap(styles['laser']);
      if (laser != null) {
        next = next.copyWith(
          laserMode: _laserModeFromName(laser['mode'] as String?),
        );
      }
      final Map<String, dynamic>? ruler = toolStyleMap(styles['ruler']);
      if (ruler != null) {
        next = next.copyWith(
          rulerAngle: doubleFromStyle(ruler['angle']),
          rulerOffset: doubleFromStyle(ruler['offset']),
        );
      }
      final Map<String, dynamic>? sticky = toolStyleMap(styles['sticky']);
      if (sticky != null) {
        final Object? colorKey = sticky['color'];
        if (colorKey is String && isStickyColorKey(colorKey)) {
          next = next.copyWith(stickyColorKey: colorKey);
        }
      }
      final Map<String, dynamic>? text = toolStyleMap(styles['text']);
      if (text != null) {
        final double? size = doubleFromStyle(text['font_size']);
        final Object? align = text['align'];
        next = next.copyWith(
          textSize: size != null && size >= 10 && size <= 72 ? size : null,
          textColor: intFromStyle(text['color']),
          textBold: boolFromStyle(text['bold']),
          textItalic: boolFromStyle(text['italic']),
          textUnderline: boolFromStyle(text['underline']),
          textAlign: align is String && kTextAlignKeys.contains(align)
              ? align
              : null,
          textHighlightColor: intFromStyle(text['highlight_color']),
          textPinned: boolFromStyle(text['pinned']),
        );
      }
      if (!mounted) return;
      state = next;
    } catch (_) {
      // Tercihler okunamazsa varsayılanlarla çalışılır.
    }
  }

  EraserMode? _eraserModeFromName(String? name) {
    for (final EraserMode mode in EraserMode.values) {
      if (mode.name == name) return mode;
    }
    return null;
  }

  LassoType? _lassoTypeFromName(String? name) {
    for (final LassoType type in LassoType.values) {
      if (type.name == name) return type;
    }
    return null;
  }

  LaserMode? _laserModeFromName(String? name) {
    for (final LaserMode mode in LaserMode.values) {
      if (mode.name == name) return mode;
    }
    return null;
  }

  /// Tercih yazmalarını sıraya sokar; eşzamanlı araç değişimleri birbirini
  /// ezmesin (her yazma öncekinin commit'ini görür).
  void _enqueuePersist(Future<Object?> Function() action) {
    _persistQueue = _persistQueue.then<void>((_) async {
      try {
        await action();
      } catch (_) {
        // Tercih kaydı başarısız olsa da düzenleme devam eder.
      }
    });
  }

  void _persistTool(String tool, Map<String, dynamic> style) {
    final SettingsRepository? repo = _settingsRepo;
    if (repo == null) return;
    final Map<String, dynamic> copy = Map<String, dynamic>.of(style);
    _enqueuePersist(() => repo.saveToolStyle(tool, copy));
  }

  void _persistPen() {
    final Map<String, dynamic> perType = <String, dynamic>{};
    for (final PenType type in PenType.values) {
      final PenTypeSettings settings =
          state.penSettings[type] ?? const PenTypeSettings();
      perType[type.key] = <String, dynamic>{
        'pressure_sensitivity': settings.pressureSensitivity,
        'stabilization': settings.stabilization,
        'tip_sharpness': settings.tipSharpness,
        'sharpness': settings.tipSharpness,
        'draw_and_hold': settings.drawAndHold,
      };
    }
    _persistTool('pen', <String, dynamic>{
      'tool': 'pen',
      'color': state.penColor,
      'width': state.penWidth,
      'opacity': state.penOpacity,
      'pattern': state.penPattern,
      'pen_type': state.penType.key,
      'pressure_sensitivity': state.pressureSensitivity,
      'stabilization': state.penStabilization,
      'tip_sharpness': state.tipSharpness,
      'sharpness': state.tipSharpness,
      'draw_and_hold': state.penDrawHold,
      'types': perType,
      for (final PenType type in PenType.values) type.key: perType[type.key],
    });
  }

  void _persistTape() => _persistTool('tape', <String, dynamic>{
    'tool': 'tape',
    'color': state.tapeColor,
    'width': state.tapeWidth,
    'opacity': InkPalette.tapeOpacity,
    'straight': state.tapeStraight,
    'straight_line': state.tapeStraight,
  });

  void _persistHighlighter() => _persistTool('highlighter', <String, dynamic>{
    'tool': 'highlighter',
    'color': state.highlighterColor,
    'width': state.highlighterWidth,
    'opacity': state.highlighterOpacity,
    'pattern': 'solid',
    'stabilization': state.highlighterStabilization,
    'straight_line': state.highlighterStraightLine,
  });

  void _persistPencil() => _persistTool('pencil', <String, dynamic>{
    'tool': 'pencil',
    'color': state.penColor,
    'width': state.penWidth,
    'draw_and_hold': state.pencilDrawAndHold,
  });

  void _persistEraser() => _persistTool('eraser', <String, dynamic>{
    'mode': state.eraserMode.name,
    'filter': <String, bool>{
      for (final String key in kEraserFilterKeys)
        key: state.eraserFilter.contains(key),
    },
    'size': state.eraserScale,
    'auto_deselect': state.eraserAutoDeselect,
  });

  void _persistShape() => _persistTool('shape', <String, dynamic>{
    'kind': state.shapeKind.key,
    'color': state.shapeColor,
    'width': state.shapeWidth,
    'dash': state.shapeDashed,
    'fill': state.shapeFill,
    'recognition': state.shapeRecognition,
  });

  void _persistLassoType() =>
      _persistTool('lasso', <String, dynamic>{'type': state.lassoType.name});

  void _persistLaser() =>
      _persistTool('laser', <String, dynamic>{'mode': state.laserMode.name});

  void _persistRuler() => _persistTool('ruler', <String, dynamic>{
    'angle': state.rulerAngle,
    'offset': state.rulerOffset,
  });

  void _persistLassoFilter() {
    final SettingsRepository? repo = _settingsRepo;
    if (repo == null) return;
    final Map<String, bool> copy = Map<String, bool>.of(state.lassoFilter);
    _enqueuePersist(() => repo.update(AppSettingsPatch(lassoFilter: copy)));
  }

  // ---------------------------------------------------------------------------
  // Araç ve stil seçimleri
  // ---------------------------------------------------------------------------

  void setTool(EditorTool tool) {
    _finishEditingBeforeAction();
    if (state.tool == tool) return;
    // Silgiye geçerken seçim korunur; "Seçimi otomatik kaldır" açıksa silme
    // sırasında kaldırılır. Diğer araç değişimleri seçimi temizler.
    state = state.copyWith(
      tool: tool,
      selectedIds: tool == EditorTool.eraser ? null : const <String>{},
    );
  }

  void setPenType(PenType type) {
    if (state.penType == type) return;
    _prefsTouched = true;
    state = state.copyWith(penType: type);
    _persistPen();
  }

  void setPressureSensitivity(double value) {
    final double next = value.clamp(0.0, 1.0);
    if (state.pressureSensitivity == next) return;
    _prefsTouched = true;
    state = state.copyWith(pressureSensitivity: next);
    _persistPen();
  }

  void setPenStabilization(double value) {
    final double next = value.clamp(0.0, 1.0);
    if (state.penStabilization == next) return;
    _prefsTouched = true;
    state = state.copyWith(penStabilization: next);
    _persistPen();
  }

  /// Dolma kalem uç keskinliği (0..1); yalnız aktif uç türünün ayarını değiştirir.
  void setTipSharpness(double value) {
    final double next = value.clamp(0.0, 1.0);
    if (state.tipSharpness == next) return;
    _prefsTouched = true;
    state = state.copyWith(tipSharpness: next);
    _persistPen();
  }

  /// Geriye dönük adlandırma.
  void setPenSharpness(double value) => setTipSharpness(value);

  void setSharpness(double value) => setTipSharpness(value);

  /// Aktif kalem ucunun "Çiz ve tut" anahtarı. Şekil tanıma bayrağı da
  /// eski davranışla uyumlu kalması için eşitlenir.
  void setPenDrawHold(bool value) {
    if (state.penDrawHold == value) return;
    _prefsTouched = true;
    state = state.copyWith(penDrawHold: value, shapeRecognition: value);
    _persistPen();
  }

  /// Geriye dönük adlandırma.
  void setDrawAndHold(bool value) => setPenDrawHold(value);

  void setPencilDrawAndHold(bool value) {
    if (state.pencilDrawAndHold == value) return;
    _prefsTouched = true;
    state = state.copyWith(pencilDrawAndHold: value);
    _persistPencil();
  }

  /// Geriye dönük adlandırma.
  void setPencilDrawHold(bool value) => setPencilDrawAndHold(value);

  void setHighlighterStabilization(double value) {
    final double next = value.clamp(0.0, 1.0);
    if (state.highlighterStabilization == next) return;
    _prefsTouched = true;
    state = state.copyWith(highlighterStabilization: next);
    _persistHighlighter();
  }

  void setHighlighterStraightLine(bool value) {
    if (state.highlighterStraightLine == value) return;
    _prefsTouched = true;
    state = state.copyWith(highlighterStraightLine: value);
    _persistHighlighter();
  }

  void setHighlighterStraightLineMode(bool value) =>
      setHighlighterStraightLine(value);

  void setTapeStraight(bool value) {
    if (state.tapeStraight == value) return;
    _prefsTouched = true;
    state = state.copyWith(tapeStraight: value);
    _persistTape();
  }

  /// Geriye dönük adlandırma.
  void setTapeStraightLine(bool value) => setTapeStraight(value);

  void setTapeColor(int argb) {
    if (state.tapeColor == argb) return;
    _prefsTouched = true;
    state = state.copyWith(tapeColor: argb);
    _persistTape();
  }

  void setTapeWidth(double width) {
    if (width <= 0 || state.tapeWidth == width) return;
    _prefsTouched = true;
    state = state.copyWith(tapeWidth: width);
    _persistTape();
  }

  /// #46 — Oturumluk salt okunur bayrağı; yazma çağrılarını engeller.
  void setReadOnly(bool value) {
    if (state.readOnly == value) return;
    if (value && state.editingTextId != null) {
      state = state.copyWith(clearEditingText: true, editingDraft: '');
    }
    state = state.copyWith(
      readOnly: value,
      selectedIds: value ? const <String>{} : null,
    );
  }

  void setPenColor(int argb) {
    if (state.penColor == argb) return;
    _prefsTouched = true;
    state = state.copyWith(penColor: argb);
    _persistPen();
  }

  void setPenWidth(double width) {
    if (state.penWidth == width) return;
    _prefsTouched = true;
    state = state.copyWith(penWidth: width);
    _persistPen();
  }

  /// Kalem kalınlığını milimetre cinsinden ayarlar (0.2 – 3.0 mm).
  ///
  /// Değer, belge koordinatlarında (pt) saklanır; böylece 1:1 A4 görünümünde
  /// çizgi ekranda tam fiziksel kalınlığında görünür.
  void setPenWidthMm(double millimeters) {
    if (!millimeters.isFinite) return;
    final double clamped = clampPenWidthMm(millimeters);
    setPenWidth(mmToPageUnits(clamped));
  }

  void setPenPattern(String pattern) {
    if (pattern != 'solid' && pattern != 'dashed') return;
    if (state.penPattern == pattern) return;
    _prefsTouched = true;
    state = state.copyWith(penPattern: pattern);
    _persistPen();
  }

  void setHighlighterColor(int argb) {
    if (state.highlighterColor == argb) return;
    _prefsTouched = true;
    state = state.copyWith(highlighterColor: argb);
    _persistHighlighter();
  }

  void setHighlighterWidth(double width) {
    if (state.highlighterWidth == width) return;
    _prefsTouched = true;
    state = state.copyWith(highlighterWidth: width);
    _persistHighlighter();
  }

  void setEraserMode(EraserMode mode) {
    if (state.eraserMode == mode) return;
    _prefsTouched = true;
    state = state.copyWith(eraserMode: mode);
    _persistEraser();
  }

  void setEraserScale(double scale) {
    if (scale <= 0 || state.eraserScale == scale) return;
    _prefsTouched = true;
    state = state.copyWith(eraserScale: scale);
    _persistEraser();
  }

  void setEraserAutoDeselect(bool value) {
    if (state.eraserAutoDeselect == value) return;
    _prefsTouched = true;
    state = state.copyWith(
      eraserAutoDeselect: value,
      selectedIds: value && state.selectedIds.isNotEmpty
          ? const <String>{}
          : null,
    );
    _persistEraser();
  }

  /// Bant aracıyla sayfaya eklenmiş tüm bant çizgilerini kaldırır
  /// (geri alınabilir).
  Future<void> removeAllTapes() async {
    if (state.readOnly) return;
    final List<PageObjectRow> tapes = state.objects
        .where(
          (PageObjectRow o) =>
              o.kind == 'stroke' &&
              o.ink != null &&
              parseStrokeStyle(o.props).tool == 'tape',
        )
        .toList(growable: false);
    if (tapes.isEmpty) return;
    final bool ok = await _run(
      () => _history.dispatch(
        ObjectChangeCommand(
          pageId: _pageId,
          before: tapes,
          after: const <PageObjectRow>[],
        ),
      ),
    );
    if (ok && mounted) {
      final Set<String> removed = tapes.map((PageObjectRow o) => o.id).toSet();
      state = state.copyWith(
        selectedIds: state.selectedIds
            .where((String id) => !removed.contains(id))
            .toSet(),
      );
    }
  }

  /// Geriye dönük adlandırma.
  Future<void> clearTapes() => removeAllTapes();

  /// "Sayfayı Temizle": sayfadaki tüm nesneleri tek adımda kaldırır (geri
  /// alınabilir).
  Future<void> clearPage() async {
    if (state.readOnly || state.objects.isEmpty) return;
    final List<PageObjectRow> before = List<PageObjectRow>.of(state.objects);
    final bool ok = await _run(
      () => _history.dispatch(
        ObjectChangeCommand(
          pageId: _pageId,
          before: before,
          after: const <PageObjectRow>[],
        ),
      ),
    );
    if (ok && mounted) {
      state = state.copyWith(selectedIds: const <String>{});
    }
  }

  void setEraserFilter(String tool, bool enabled) {
    if (!kEraserFilterKeys.contains(tool)) return;
    final Set<String> next = Set<String>.of(state.eraserFilter);
    if (enabled) {
      next.add(tool);
    } else {
      next.remove(tool);
    }
    if (next.length == state.eraserFilter.length &&
        next.containsAll(state.eraserFilter)) {
      return;
    }
    _prefsTouched = true;
    state = state.copyWith(eraserFilter: next);
    _persistEraser();
  }

  void setShapeKind(ShapeKind kind) {
    if (state.shapeKind == kind) return;
    _prefsTouched = true;
    state = state.copyWith(shapeKind: kind);
    _persistShape();
  }

  void setShapeColor(int argb) {
    if (state.shapeColor == argb) return;
    _prefsTouched = true;
    state = state.copyWith(shapeColor: argb);
    _persistShape();
  }

  void setShapeWidth(double width) {
    if (state.shapeWidth == width) return;
    _prefsTouched = true;
    state = state.copyWith(shapeWidth: width);
    _persistShape();
  }

  void setShapeDashed(bool value) {
    if (state.shapeDashed == value) return;
    _prefsTouched = true;
    state = state.copyWith(shapeDashed: value);
    _persistShape();
  }

  void setShapeFill(bool value) {
    if (state.shapeFill == value) return;
    _prefsTouched = true;
    state = state.copyWith(shapeFill: value);
    _persistShape();
  }

  void setShapeRecognition(bool value) {
    if (state.shapeRecognition == value) return;
    _prefsTouched = true;
    state = state.copyWith(shapeRecognition: value);
    _persistShape();
  }

  void setLassoType(LassoType type) {
    if (state.lassoType == type) return;
    _prefsTouched = true;
    state = state.copyWith(lassoType: type);
    _persistLassoType();
  }

  void setLassoFilter(String key, bool enabled) {
    if (!kLassoFilterKeys.contains(key)) return;
    if ((state.lassoFilter[key] ?? false) == enabled) return;
    _prefsTouched = true;
    final Map<String, bool> next = Map<String, bool>.of(state.lassoFilter);
    next[key] = enabled;
    state = state.copyWith(lassoFilter: next);
    _persistLassoFilter();
  }

  void toggleLassoFilter(String key) {
    setLassoFilter(key, !(state.lassoFilter[key] ?? false));
  }

  void setLaserMode(LaserMode mode) {
    if (state.laserMode == mode) return;
    _prefsTouched = true;
    state = state.copyWith(laserMode: mode);
    _persistLaser();
  }

  void rotateRuler() {
    _prefsTouched = true;
    final double next = _normalizeRulerAngle(state.rulerAngle + 45);
    state = state.copyWith(rulerAngle: next);
    _persistRuler();
  }

  /// Cetveli serbest açıyla döndürür. [persist] false iken yalnız canlı
  /// önizleme güncellenir; hareket bitince kalıcı olarak kaydedilir.
  void setRulerAngle(double degrees, {bool persist = true}) {
    final double next = _normalizeRulerAngle(degrees);
    if (state.rulerAngle == next) {
      if (persist && _settingsRepo != null) _persistRuler();
      return;
    }
    _prefsTouched = true;
    state = state.copyWith(rulerAngle: next);
    if (persist) _persistRuler();
  }

  void commitRulerAngle(double degrees) {
    setRulerAngle(degrees);
  }

  double _normalizeRulerAngle(double degrees) {
    double value = degrees % 360;
    if (value > 180) value -= 360;
    if (value <= -180) value += 360;
    if (value == 0 || value == -0.0) return 0;
    return value;
  }

  void moveRuler() {
    _prefsTouched = true;
    final double next = state.rulerOffset + 36;
    state = state.copyWith(rulerOffset: next > 144 ? -144 : next);
    _persistRuler();
  }

  void resetRulerPosition() {
    _prefsTouched = true;
    state = state.copyWith(rulerAngle: 0, rulerOffset: 0);
    _persistRuler();
  }

  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      if (!mounted) return false;
      state = state.copyWith(
        canUndo: _history.canUndo,
        canRedo: _history.canRedo,
        clearError: true,
      );
      return true;
    } catch (_) {
      _setError();
      return false;
    }
  }

  Future<bool> _appendRow(PageObjectRow row) {
    return _run(
      () => _history.dispatch(
        ObjectChangeCommand(
          pageId: _pageId,
          before: const <PageObjectRow>[],
          after: <PageObjectRow>[row],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Mürekkep, fosforlu, şekil
  // ---------------------------------------------------------------------------

  /// Pointer-up sonrası yeni çizgiyi kaydeder ve geri alma yığınına ekler.
  ///
  /// [parentId] verilirse (yapışkan not içine çizim) noktalar ebeveynin sol-üst
  /// köşesine göre göreli koordinattadır ve satır `parent_id` ile bağlanır.
  Future<void> commitStroke(Float32List ink, {String? parentId}) async {
    if (state.readOnly) return;
    if (ink.length < kInkStride) return;
    final EditorTool tool = state.tool;
    final bool highlighter = tool == EditorTool.highlighter;
    if (tool != EditorTool.pen &&
        tool != EditorTool.pencil &&
        tool != EditorTool.highlighter &&
        tool != EditorTool.tape &&
        tool != EditorTool.ruler) {
      return;
    }
    final int now = _nowMs();
    late final StrokeStyle style;
    if (highlighter) {
      style = StrokeStyle(
        tool: 'highlighter',
        color: state.highlighterColor,
        width: state.highlighterWidth,
        opacity: state.highlighterOpacity,
        pattern: 'solid',
      );
    } else if (tool == EditorTool.tape) {
      style = StrokeStyle(
        tool: 'tape',
        color: state.tapeColor,
        width: state.tapeWidth,
        opacity: InkPalette.tapeOpacity,
        pattern: 'solid',
      );
    } else if (tool == EditorTool.pencil) {
      style = StrokeStyle(
        tool: 'pencil',
        preset: 'graphite',
        color: state.penColor,
        width: state.penWidth,
        opacity: 0.86,
        pattern: state.penPattern,
      );
    } else if (tool == EditorTool.pen) {
      style = StrokeStyle(
        tool: 'pen',
        color: state.penColor,
        width: state.penWidth,
        opacity: state.penOpacity,
        pattern: state.penPattern,
        penType: state.penType.key,
        pressureSensitivity: state.pressureSensitivity,
        stabilization: state.penStabilization,
        tipSharpness: state.tipSharpness,
      );
    } else {
      // Cetvel düz çizgisi: kalem rengi/kalınlığı, sabit desen.
      style = StrokeStyle(
        tool: 'pen',
        color: state.penColor,
        width: state.penWidth,
        opacity: state.penOpacity,
        pattern: state.penPattern,
        tipSharpness: state.tipSharpness,
      );
    }
    final Rect bounds = inkBounds(ink);
    final PageObjectRow object = PageObjectRow(
      id: _ids.next(),
      pageId: _pageId,
      parentId: parentId,
      kind: 'stroke',
      zIndex: state.objects.length,
      x: bounds.left,
      y: bounds.top,
      width: bounds.width,
      height: bounds.height,
      rotation: 0,
      mediaId: null,
      ink: inkToBytes(ink),
      props: jsonEncode(style.toJson()),
      createdAt: now,
      updatedAt: now,
    );
    await _appendRow(object);
  }

  static int _withAlpha(int argb, int alpha) {
    return ((alpha & 0xFF) << 24) | (argb & 0x00FFFFFF);
  }

  PageObjectRow _shapeRow({
    required ShapeKind kind,
    required Rect bounds,
    required Offset start,
    required Offset end,
    required ShapeStyle style,
    required int now,
  }) {
    final Rect normalized = Rect.fromLTRB(
      bounds.left <= bounds.right ? bounds.left : bounds.right,
      bounds.top <= bounds.bottom ? bounds.top : bounds.bottom,
      bounds.left <= bounds.right ? bounds.right : bounds.left,
      bounds.top <= bounds.bottom ? bounds.bottom : bounds.top,
    );
    return PageObjectRow(
      id: _ids.next(),
      pageId: _pageId,
      parentId: null,
      kind: 'shape',
      zIndex: state.objects.length,
      x: normalized.left,
      y: normalized.top,
      width: normalized.width,
      height: normalized.height,
      rotation: 0,
      mediaId: null,
      ink: null,
      props: jsonEncode(style.toJson()),
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Şekil aracıyla sürüklenen şekli kaydeder; hassas olmayan araç
  /// tek kullanımdan sonra lasso'ya döner.
  Future<void> commitShapeDraft(ShapeDraft draft) async {
    if (state.readOnly) return;
    if (draft.bounds.width <= 0 && draft.bounds.height <= 0) return;
    final int now = _nowMs();
    final ShapeStyle style = ShapeStyle(
      shape: draft.kind.key,
      strokeColor: state.shapeColor,
      strokeWidth: state.shapeWidth,
      fillColor: state.shapeFill ? _withAlpha(state.shapeColor, 0x33) : null,
      dash: state.shapeDashed,
      start: draft.start,
      end: draft.end,
    );
    final PageObjectRow row = _shapeRow(
      kind: draft.kind,
      bounds: draft.bounds,
      start: draft.start,
      end: draft.end,
      style: style,
      now: now,
    );
    final bool ok = await _appendRow(row);
    if (ok && mounted && state.tool == EditorTool.shape) {
      state = state.copyWith(tool: EditorTool.lasso);
    }
  }

  /// Kalemle çizip bekleme sonucu tanınan şekli mürekkep stiliyle ekler.
  Future<void> commitRecognizedShape(RecognizedShape recognized) async {
    if (state.readOnly) return;
    final int now = _nowMs();
    final ShapeStyle style = ShapeStyle(
      shape: recognized.kind.key,
      strokeColor: state.penColor,
      strokeWidth: state.penWidth,
      dash: state.penPattern == 'dashed',
      sides: recognized.sides,
      start: recognized.start,
      end: recognized.end,
    );
    final PageObjectRow row = _shapeRow(
      kind: recognized.kind,
      bounds: recognized.bounds,
      start: recognized.start,
      end: recognized.end,
      style: style,
      now: now,
    );
    await _appendRow(row);
  }

  /// Lazer işaretçi gibi hassas olmayan araçların tek kullanım sonrası dönüşü.
  void completeTransientTool() {
    if (state.tool != EditorTool.laser && state.tool != EditorTool.shape) {
      return;
    }
    state = state.copyWith(tool: EditorTool.lasso);
  }

  /// Silgi hareketi tamamlandığında etkilenen tüm çizgileri tek adımda uygular.
  Future<void> eraseAlong(List<Offset> path, double radius) async {
    if (state.readOnly) return;
    if (path.isEmpty) return;
    if (state.eraserAutoDeselect && state.selectedIds.isNotEmpty) {
      state = state.copyWith(selectedIds: const <String>{});
    }
    final EraserMode mode = state.eraserMode;
    final bool splits = mode != EraserMode.stroke && mode != EraserMode.dab;
    final double effectiveRadius =
        radius * eraserModeFactor(mode) * state.eraserScale;
    final List<PageObjectRow> before = <PageObjectRow>[];
    final List<PageObjectRow> after = <PageObjectRow>[];
    final int now = _nowMs();
    final Map<String, Offset> origins = buildObjectOrigins(state.objects);

    for (final PageObjectRow object in state.objects) {
      if (object.kind != 'stroke' || object.ink == null) continue;
      final StrokeStyle style = parseStrokeStyle(object.props);
      if (!state.eraserFilter.contains(style.tool)) continue;
      final Float32List ink = inkFromBytes(object.ink!);
      // Yapışkan not içindeki çizgiler göreli koordinatta; silgi yolu da
      // o nesnenin kökenine göre kaydırılır.
      final Offset origin = origins[object.id] ?? Offset.zero;
      final List<Offset> localPath = origin == Offset.zero
          ? path
          : <Offset>[for (final Offset p in path) p - origin];
      if (!splits) {
        if (inkNearPath(ink, localPath, effectiveRadius)) before.add(object);
        continue;
      }
      final List<Float32List>? pieces = splitInkByEraser(
        ink,
        localPath,
        effectiveRadius,
      );
      if (pieces == null) continue;
      before.add(object);
      for (final Float32List piece in pieces) {
        if (piece.length < kInkStride) continue;
        final Rect bounds = inkBounds(piece);
        after.add(
          PageObjectRow(
            id: _ids.next(),
            pageId: object.pageId,
            parentId: object.parentId,
            kind: 'stroke',
            zIndex: object.zIndex,
            x: bounds.left,
            y: bounds.top,
            width: bounds.width,
            height: bounds.height,
            rotation: object.rotation,
            mediaId: null,
            ink: inkToBytes(piece),
            props: object.props,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    }
    if (before.isEmpty && after.isEmpty) return;
    await _run(
      () => _history.dispatch(
        ObjectChangeCommand(pageId: _pageId, before: before, after: after),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Lasso seçimi (#17, #18, S27 filtreleri)
  // ---------------------------------------------------------------------------

  void selectInFreehand(List<Offset> polygon) {
    if (state.readOnly) return;
    _finishEditingBeforeAction();
    final Set<String> ids = selectIdsWithLasso(
      state.objects,
      polygon: polygon,
      filter: state.lassoFilter,
    );
    _applySelection(ids);
  }

  void selectInRect(Rect rect) {
    if (state.readOnly) return;
    _finishEditingBeforeAction();
    final Set<String> ids = selectIdsWithLasso(
      state.objects,
      rect: rect,
      filter: state.lassoFilter,
    );
    _applySelection(ids);
  }

  void selectAtPoint(Offset point) {
    if (state.readOnly) return;
    _finishEditingBeforeAction();
    final String? id = hitTestObjectId(state.objects, point, state.lassoFilter);
    _applySelection(id == null ? const <String>{} : <String>{id});
  }

  void clearSelection() {
    if (state.selectedIds.isEmpty) return;
    state = state.copyWith(selectedIds: const <String>{});
  }

  // ---------------------------------------------------------------------------
  // Nesne menüsü (S18): kes/kopyala/yapıştır/çoğalt/sil/sırala/boyutlandır/
  // döndür/renklendir
  // ---------------------------------------------------------------------------

  void copySelection() {
    final List<PageObjectRow> rows = _changeRows();
    if (rows.isEmpty) return;
    _clipboard = rows;
    _pasteCount = 0;
    state = state.copyWith(hasClipboard: true);
  }

  Future<void> cutSelection() async {
    if (state.readOnly) return;
    final List<PageObjectRow> rows = _changeRows();
    if (rows.isEmpty) return;
    _clipboard = rows;
    _pasteCount = 0;
    final bool ok = await _run(
      () => _history.dispatch(
        ObjectChangeCommand(
          pageId: _pageId,
          before: rows,
          after: const <PageObjectRow>[],
        ),
      ),
    );
    if (ok && mounted) {
      state = state.copyWith(selectedIds: const <String>{}, hasClipboard: true);
    }
  }

  List<PageObjectRow> _buildClones(List<PageObjectRow> sources, Offset offset) {
    final int now = _nowMs();
    return cloneRowsWithHierarchy(
      sources: sources,
      all: state.objects,
      nextId: _ids.next,
      baseZ: state.objects.length,
      offset: offset,
      now: now,
    );
  }

  Future<bool> _insertClones(List<PageObjectRow> clones) async {
    final bool ok = await _run(
      () => _history.dispatch(
        ObjectChangeCommand(
          pageId: _pageId,
          before: const <PageObjectRow>[],
          after: clones,
        ),
      ),
    );
    if (ok && mounted) {
      state = state.copyWith(
        selectedIds: <String>{
          for (final PageObjectRow c in clones)
            if (c.parentId == null) c.id,
        },
      );
    }
    return ok;
  }

  Future<void> duplicateSelection() async {
    if (state.readOnly) return;
    final List<PageObjectRow> rows = _changeRows();
    if (rows.isEmpty) return;
    await _insertClones(_buildClones(rows, const Offset(12, 12)));
  }

  Future<void> pasteClipboard() async {
    if (state.readOnly || _clipboard.isEmpty) return;
    _pasteCount++;
    final double delta = 12.0 * _pasteCount;
    await _insertClones(_buildClones(_clipboard, Offset(delta, delta)));
  }

  Future<void> deleteSelection() async {
    if (state.readOnly) return;
    final List<PageObjectRow> rows = _changeRows();
    if (rows.isEmpty) return;
    final bool ok = await _run(
      () => _history.dispatch(
        ObjectChangeCommand(
          pageId: _pageId,
          before: rows,
          after: const <PageObjectRow>[],
        ),
      ),
    );
    if (ok && mounted) {
      state = state.copyWith(selectedIds: const <String>{});
    }
  }

  Future<void> arrangeSelection(ZOrderMove move) async {
    if (state.readOnly) return;
    final Set<String> selected = state.selectedIds;
    if (selected.isEmpty) return;
    final List<String> beforeOrder = state.objects
        .map((PageObjectRow o) => o.id)
        .toList(growable: false);
    final List<String> afterOrder = orderIdsWithMove(
      beforeOrder,
      expandSelectionWithDescendants(selected, state.objects),
      move,
    );
    if (_sameOrderList(beforeOrder, afterOrder)) return;
    await _run(
      () => _history.dispatch(
        ObjectOrderCommand(
          pageId: _pageId,
          beforeOrder: beforeOrder,
          afterOrder: afterOrder,
        ),
      ),
    );
  }

  Future<void> resizeSelection(double factor) async {
    if (state.readOnly || factor <= 0) return;
    final List<PageObjectRow> rows = _selectedRows;
    if (rows.isEmpty) return;
    final Set<String> selected = normalizeSelection(
      rows.map((PageObjectRow r) => r.id).toSet(),
      state.objects,
    );
    final Map<String, Offset> origins = buildObjectOrigins(state.objects);
    final Rect? beforeBounds = worldBoundsForRows(rows, origins);
    if (beforeBounds == null) return;
    final int now = _nowMs();
    final Offset pivot = beforeBounds.center;
    List<PageObjectRow> updated = transformRowsWithHierarchy(
      all: state.objects,
      selectedIds: selected,
      scaleFactor: factor,
      pivot: pivot,
      now: now,
    );
    if (_alignObjects) {
      final List<PageObjectRow> updatedRoots = updated
          .where((PageObjectRow r) => selected.contains(r.id))
          .toList(growable: false);
      final Rect? afterBounds = worldBoundsForRows(updatedRoots, origins);
      if (afterBounds != null) {
        final Offset delta = alignmentSnapDelta(afterBounds, _pageSize);
        if (delta != Offset.zero) {
          updated = <PageObjectRow>[
            for (final PageObjectRow row in updated)
              selected.contains(row.id)
                  ? translateRow(row, delta, now: now)
                  : row,
          ];
        }
      }
    }
    await _run(
      () => _history.dispatch(
        ObjectChangeCommand(
          pageId: _pageId,
          before: _changeRows(),
          after: updated,
        ),
      ),
    );
  }

  Future<void> rotateSelection(double degrees) async {
    if (state.readOnly || degrees == 0) return;
    final List<PageObjectRow> rows = _selectedRows;
    if (rows.isEmpty) return;
    final int now = _nowMs();
    final Set<String> selected = rows.map((PageObjectRow r) => r.id).toSet();
    final List<PageObjectRow> updated = transformRowsWithHierarchy(
      all: state.objects,
      selectedIds: selected,
      rotateDegrees: degrees,
      now: now,
    );
    await _run(
      () => _history.dispatch(
        ObjectChangeCommand(
          pageId: _pageId,
          before: _changeRows(),
          after: updated,
        ),
      ),
    );
  }

  /// Seçili nesneleri (ve yapışkan not içindekileri birlikte) taşır.
  /// Yalnız seçili köklerin koordinatı değişir; torunlar göreli kalır.
  Future<void> moveSelection(Offset delta) async {
    if (state.readOnly || delta == Offset.zero) return;
    final Set<String> selected = normalizeSelection(
      state.selectedIds,
      state.objects,
    );
    if (selected.isEmpty) return;
    final int now = _nowMs();
    final List<PageObjectRow> before = _changeRows();
    final List<PageObjectRow> after = <PageObjectRow>[
      for (final PageObjectRow row in before)
        selected.contains(row.id) ? translateRow(row, delta, now: now) : row,
    ];
    await _run(
      () => _history.dispatch(
        ObjectChangeCommand(pageId: _pageId, before: before, after: after),
      ),
    );
  }

  Future<void> recolorSelection(int argb) async {
    if (state.readOnly) return;
    final List<PageObjectRow> rows = _selectedRows;
    if (rows.isEmpty) return;
    final int now = _nowMs();
    final List<PageObjectRow> updated = <PageObjectRow>[
      for (final PageObjectRow row in rows) recolorRow(row, argb, now: now),
    ];
    await _run(
      () => _history.dispatch(
        ObjectChangeCommand(pageId: _pageId, before: rows, after: updated),
      ),
    );
  }

  bool _sameOrderList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // M4 ? Nesneler: metin kutusu, yap??kan not, resim, ??kartma/GIF
  // ---------------------------------------------------------------------------

  // ---------------------------------------------------------------------------
  // M4 — Nesneler: metin kutusu, yapışkan not, resim, çıkartma/GIF
  // ---------------------------------------------------------------------------

  void _finishEditingBeforeAction() {
    if (state.editingTextId != null) unawaited(commitTextEdit());
  }

  /// Seçimi normalize eder; tek metin/yapışkan seçildiyse paleti nesnenin
  /// stiliyle eşitler (kullanıcı seçili nesneyi biçimlendirebilsin).
  void _applySelection(Set<String> ids) {
    final Set<String> normalized = normalizeSelection(ids, state.objects);
    EditorState next = state.copyWith(selectedIds: normalized);
    if (normalized.length == 1) {
      final PageObjectRow? row = state.objects
          .where((PageObjectRow o) => o.id == normalized.first)
          .firstOrNull;
      if (row != null && row.kind == 'text') {
        final TextBoxContent content = TextBoxContent.fromProps(row.props);
        next = next.copyWith(
          textSize: content.fontSize,
          textColor: content.color,
          textBold: content.bold,
          textItalic: content.italic,
          textUnderline: content.underline,
          textAlign: content.align,
          textHighlightColor: content.highlightColor,
          clearTextHighlight: content.highlightColor == null,
          textPinned: content.pinned,
        );
      } else if (row != null && row.kind == 'sticky') {
        next = next.copyWith(
          stickyColorKey: StickyNoteContent.fromProps(row.props).colorKey,
        );
      }
    }
    state = next;
  }

  /// Seçili kökler + torunları (değişiklik/geri alma için).
  List<PageObjectRow> _changeRows() =>
      expandRowsWithDescendants(state.objects, state.selectedIds);

  // ---------------------------------------------------------------------------
  // Tercihler (#22, #44)
  // ---------------------------------------------------------------------------

  void _persistSticky() {
    _persistTool('sticky', <String, dynamic>{'color': state.stickyColorKey});
  }

  void _persistText() {
    _persistTool('text', <String, dynamic>{
      'font_size': state.textSize,
      'color': state.textColor,
      'bold': state.textBold,
      'italic': state.textItalic,
      'underline': state.textUnderline,
      'align': state.textAlign,
      'highlight_color': state.textHighlightColor,
      'pinned': state.textPinned,
    });
  }

  void setStickyColor(String key) {
    if (!isStickyColorKey(key) || state.stickyColorKey == key) return;
    _prefsTouched = true;
    state = state.copyWith(stickyColorKey: key);
    _persistSticky();
  }

  void setTextSize(double size) {
    if (size < 10 || size > 72 || state.textSize == size) return;
    _prefsTouched = true;
    state = state.copyWith(textSize: size);
    _afterTextStyleChanged();
  }

  void setTextColor(int argb) {
    if (state.textColor == argb) return;
    _prefsTouched = true;
    state = state.copyWith(textColor: argb);
    _afterTextStyleChanged();
  }

  void setTextBold(bool value) {
    if (state.textBold == value) return;
    _prefsTouched = true;
    state = state.copyWith(textBold: value);
    _afterTextStyleChanged();
  }

  void setTextItalic(bool value) {
    if (state.textItalic == value) return;
    _prefsTouched = true;
    state = state.copyWith(textItalic: value);
    _afterTextStyleChanged();
  }

  void setTextUnderline(bool value) {
    if (state.textUnderline == value) return;
    _prefsTouched = true;
    state = state.copyWith(textUnderline: value);
    _afterTextStyleChanged();
  }

  void setTextAlign(String align) {
    if (!kTextAlignKeys.contains(align) || state.textAlign == align) return;
    _prefsTouched = true;
    state = state.copyWith(textAlign: align);
    _afterTextStyleChanged();
  }

  void setTextHighlightColor(int? argb) {
    if (state.textHighlightColor == argb) return;
    _prefsTouched = true;
    state = state.copyWith(
      textHighlightColor: argb,
      clearTextHighlight: argb == null,
    );
    _afterTextStyleChanged();
  }

  void setTextPinned(bool value) {
    if (state.textPinned == value) return;
    _prefsTouched = true;
    state = state.copyWith(textPinned: value);
    _afterTextStyleChanged();
  }

  void _afterTextStyleChanged() {
    _persistText();
    if (state.readOnly) return;
    final List<PageObjectRow> rows = state.objects
        .where(
          (PageObjectRow o) =>
              state.selectedIds.contains(o.id) && o.kind == 'text',
        )
        .toList(growable: false);
    if (rows.isEmpty) return;
    unawaited(_applyTextStyleToRows(rows));
  }

  Future<void> _applyTextStyleToRows(List<PageObjectRow> rows) async {
    final int now = _nowMs();
    final List<PageObjectRow> before = <PageObjectRow>[];
    final List<PageObjectRow> after = <PageObjectRow>[];
    for (final PageObjectRow row in rows) {
      final PageObjectRow? current = state.objects
          .where((PageObjectRow o) => o.id == row.id && o.kind == 'text')
          .firstOrNull;
      if (current == null) continue;
      final TextBoxContent content = TextBoxContent.fromProps(current.props)
          .copyWith(
            fontSize: state.textSize,
            color: state.textColor,
            bold: state.textBold,
            italic: state.textItalic,
            underline: state.textUnderline,
            align: state.textAlign,
            highlightColor: state.textHighlightColor,
            clearHighlight: state.textHighlightColor == null,
            pinned: state.textPinned,
          );
      before.add(current);
      after.add(
        PageObjectRow(
          id: current.id,
          pageId: current.pageId,
          parentId: current.parentId,
          kind: current.kind,
          zIndex: current.zIndex,
          x: current.x,
          y: current.y,
          width: current.width,
          height: current.height,
          rotation: current.rotation,
          mediaId: current.mediaId,
          ink: current.ink,
          props: encodeProps(content.toProps()),
          createdAt: current.createdAt,
          updatedAt: now,
        ),
      );
    }
    if (before.isEmpty) return;
    await _run(
      () => _history.dispatch(
        ObjectChangeCommand(pageId: _pageId, before: before, after: after),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Yerleştirme: metin, yapışkan not, resim, çıkartma (#16, #19, #20)
  // ---------------------------------------------------------------------------

  /// Metin aracıyla tuvale dokunulunca boş metin kutusu ekler ve düzenlemeyi
  /// başlatır. Hassas olmayan araç tek kullanımdan sonra Lasso'ya döner.
  Future<PageObjectRow?> addTextBoxAt(Offset point) async {
    if (state.readOnly) return null;
    _finishEditingBeforeAction();
    final int now = _nowMs();
    final double width = math.min(240.0, math.max(80.0, _pageSize.width - 16));
    final double height = math.max(40.0, state.textSize * 1.5 + 14);
    final double maxX = math.max(8.0, _pageSize.width - width - 8);
    final double maxY = math.max(8.0, _pageSize.height - height - 8);
    final TextBoxContent content = TextBoxContent(
      text: '',
      fontSize: state.textSize,
      bold: state.textBold,
      italic: state.textItalic,
      underline: state.textUnderline,
      align: state.textAlign,
      color: state.textColor,
      highlightColor: state.textHighlightColor,
      pinned: state.textPinned,
    );
    final PageObjectRow row = PageObjectRow(
      id: _ids.next(),
      pageId: _pageId,
      parentId: null,
      kind: 'text',
      zIndex: state.objects.length,
      x: point.dx.clamp(8.0, maxX),
      y: point.dy.clamp(8.0, maxY),
      width: width,
      height: height,
      rotation: 0,
      mediaId: null,
      ink: null,
      props: encodeProps(content.toProps()),
      createdAt: now,
      updatedAt: now,
    );
    final bool ok = await _appendRow(row);
    if (!ok || !mounted) return null;
    state = state.copyWith(
      tool: EditorTool.lasso,
      selectedIds: const <String>{},
      editingTextId: row.id,
      editingDraft: '',
    );
    return row;
  }

  /// Yapışkan not aracıyla dokunulan noktaya seçili renkte not ekler.
  Future<PageObjectRow?> addStickyNoteAt(
    Offset point, {
    double size = 168,
  }) async {
    if (state.readOnly) return null;
    _finishEditingBeforeAction();
    final int now = _nowMs();
    final double side = math.min(
      size,
      math.max(96.0, math.min(_pageSize.width, _pageSize.height) - 16),
    );
    final double maxX = math.max(8.0, _pageSize.width - side - 8);
    final double maxY = math.max(8.0, _pageSize.height - side - 8);
    final StickyNoteContent content = StickyNoteContent(
      text: '',
      colorKey: state.stickyColorKey,
    );
    final PageObjectRow row = PageObjectRow(
      id: _ids.next(),
      pageId: _pageId,
      parentId: null,
      kind: 'sticky',
      zIndex: state.objects.length,
      x: point.dx.clamp(8.0, maxX),
      y: point.dy.clamp(8.0, maxY),
      width: side,
      height: side,
      rotation: 0,
      mediaId: null,
      ink: null,
      props: encodeProps(content.toProps()),
      createdAt: now,
      updatedAt: now,
    );
    final bool ok = await _appendRow(row);
    if (!ok || !mounted) return null;
    state = state.copyWith(
      tool: EditorTool.lasso,
      selectedIds: const <String>{},
      editingTextId: row.id,
      editingDraft: '',
    );
    return row;
  }

  /// İçe aktarılmış resmi sayfaya nesne olarak ekler (#8 + #16).
  Future<PageObjectRow?> insertImage({
    required MediaFileRow media,
    String source = 'gallery',
    double? pixelWidth,
    double? pixelHeight,
  }) async {
    if (state.readOnly) return null;
    _finishEditingBeforeAction();
    final int now = _nowMs();
    final double w0 = pixelWidth ?? media.width?.toDouble() ?? 1.0;
    final double h0 = pixelHeight ?? media.height?.toDouble() ?? 1.0;
    final double aspect = (w0 > 0 && h0 > 0) ? w0 / h0 : 1.0;
    final double maxSide = math.min(
      240.0,
      math.min(_pageSize.width, _pageSize.height) * 0.6,
    );
    final double width = aspect >= 1 ? maxSide : maxSide * aspect;
    final double height = aspect >= 1 ? maxSide / aspect : maxSide;
    final int imageCount = state.objects
        .where((PageObjectRow o) => o.kind == 'image')
        .length;
    final double stagger = (imageCount % 4) * 14.0;
    final double maxX = math.max(8.0, _pageSize.width - width - 8);
    final double maxY = math.max(8.0, _pageSize.height - height - 8);
    final ImageContent content = ImageContent(
      source: source == 'camera' ? 'camera' : 'gallery',
    );
    final PageObjectRow row = PageObjectRow(
      id: _ids.next(),
      pageId: _pageId,
      parentId: null,
      kind: 'image',
      zIndex: state.objects.length,
      x: ((_pageSize.width - width) / 2 + stagger).clamp(8.0, maxX),
      y: ((_pageSize.height - height) / 2 + stagger).clamp(8.0, maxY),
      width: width,
      height: height,
      rotation: 0,
      mediaId: media.id,
      ink: null,
      props: encodeProps(content.toProps()),
      createdAt: now,
      updatedAt: now,
    );
    final bool ok = await _appendRow(row);
    if (!ok || !mounted) return null;
    state = state.copyWith(
      tool: EditorTool.lasso,
      selectedIds: <String>{row.id},
    );
    return row;
  }

  /// Çıkartma/GIF seçiciden seçilen paketli öğeyi sayfaya yerleştirir.
  Future<PageObjectRow?> addElement({
    required ElementRef element,
    double size = 112,
  }) async {
    if (state.readOnly) return null;
    _finishEditingBeforeAction();
    final int now = _nowMs();
    final double side = math.min(
      size,
      math.max(48.0, math.min(_pageSize.width, _pageSize.height) * 0.4),
    );
    final int elementCount = state.objects
        .where((PageObjectRow o) => o.kind == 'element')
        .length;
    final double stagger = (elementCount % 4) * 16.0;
    final double maxX = math.max(8.0, _pageSize.width - side - 8);
    final double maxY = math.max(8.0, _pageSize.height - side - 8);
    final ElementContent content = ElementContent(
      packKey: element.packKey,
      elementKey: element.elementKey,
      isGif: element.isGif,
    );
    final PageObjectRow row = PageObjectRow(
      id: _ids.next(),
      pageId: _pageId,
      parentId: null,
      kind: 'element',
      zIndex: state.objects.length,
      x: ((_pageSize.width - side) / 2 + stagger).clamp(8.0, maxX),
      y: ((_pageSize.height - side) / 2 + stagger).clamp(8.0, maxY),
      width: side,
      height: side,
      rotation: 0,
      mediaId: null,
      ink: null,
      props: encodeProps(content.toProps()),
      createdAt: now,
      updatedAt: now,
    );
    final bool ok = await _appendRow(row);
    if (!ok || !mounted) return null;
    state = state.copyWith(
      tool: EditorTool.lasso,
      selectedIds: <String>{row.id},
    );
    return row;
  }

  // ---------------------------------------------------------------------------
  // Metin düzenleme oturumu (#19)
  // ---------------------------------------------------------------------------

  /// Metin kutusu veya yapışkan notun yerinde düzenlenmesini başlatır.
  void beginTextEdit(String objectId) {
    if (state.readOnly) return;
    final PageObjectRow? row = state.objects
        .where((PageObjectRow o) => o.id == objectId)
        .firstOrNull;
    if (row == null || (row.kind != 'text' && row.kind != 'sticky')) return;
    final String text = row.kind == 'text'
        ? TextBoxContent.fromProps(row.props).text
        : StickyNoteContent.fromProps(row.props).text;
    EditorState next = state.copyWith(
      editingTextId: objectId,
      editingDraft: text,
      selectedIds: const <String>{},
    );
    if (row.kind == 'text') {
      final TextBoxContent content = TextBoxContent.fromProps(row.props);
      next = next.copyWith(
        textSize: content.fontSize,
        textColor: content.color,
        textBold: content.bold,
        textItalic: content.italic,
        textUnderline: content.underline,
        textAlign: content.align,
        textHighlightColor: content.highlightColor,
        clearTextHighlight: content.highlightColor == null,
        textPinned: content.pinned,
      );
    }
    state = next;
  }

  void updateTextDraft(String draft) {
    if (state.editingTextId == null || state.editingDraft == draft) return;
    state = state.copyWith(editingDraft: draft);
  }

  /// Açık düzenlemeyi kaydeder. Boş kalan metin kutusu kaldırılır; boş yapışkan
  /// not görünür kalır. Metin `page_search('typed')` indeksini aynı tx'te yeniler.
  Future<void> commitTextEdit() async {
    final String? id = state.editingTextId;
    final String draft = state.editingDraft;
    if (id == null) return;
    state = state.copyWith(clearEditingText: true, editingDraft: '');
    if (state.readOnly) return;
    final PageObjectRow? row = state.objects
        .where((PageObjectRow o) => o.id == id)
        .firstOrNull;
    if (row == null) return;
    if (row.kind == 'text' && draft.trim().isEmpty) {
      await _run(
        () => _history.dispatch(
          ObjectChangeCommand(
            pageId: _pageId,
            before: <PageObjectRow>[row],
            after: const <PageObjectRow>[],
          ),
        ),
      );
      return;
    }
    await _run(() => _repo.setText(id, draft));
  }

  // ---------------------------------------------------------------------------
  // Resim kırpma (#17)
  // ---------------------------------------------------------------------------

  Future<void> cropImage(String objectId, ImageCrop crop) async {
    if (state.readOnly) return;
    final PageObjectRow? row = state.objects
        .where((PageObjectRow o) => o.id == objectId && o.kind == 'image')
        .firstOrNull;
    if (row == null) return;
    final int now = _nowMs();
    final ImageContent content = ImageContent.fromProps(row.props)
        .copyWith(crop: crop.normalized());
    final PageObjectRow updated = PageObjectRow(
      id: row.id,
      pageId: row.pageId,
      parentId: row.parentId,
      kind: row.kind,
      zIndex: row.zIndex,
      x: row.x,
      y: row.y,
      width: row.width,
      height: row.height,
      rotation: row.rotation,
      mediaId: row.mediaId,
      ink: row.ink,
      props: encodeProps(content.toProps()),
      createdAt: row.createdAt,
      updatedAt: now,
    );
    await _run(
      () => _history.dispatch(
        ObjectChangeCommand(
          pageId: _pageId,
          before: <PageObjectRow>[row],
          after: <PageObjectRow>[updated],
        ),
      ),
    );
  }

  Future<void> undo() async {
    if (state.readOnly || !_history.canUndo) return;
    await _run(() => _history.undo());
  }

  Future<void> redo() async {
    if (state.readOnly || !_history.canRedo) return;
    await _run(() => _history.redo());
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// Seçim sınır kutusunu sayfa kenarlarına/orta çizgilerine yapıştırma kayması.
Offset alignmentSnapDelta(Rect bounds, Size pageSize, {double tolerance = 8}) {
  double snapAxis(List<double> edges, List<double> targets) {
    double best = tolerance;
    double delta = 0;
    for (final double edge in edges) {
      for (final double target in targets) {
        final double diff = target - edge;
        if (diff.abs() < best) {
          best = diff.abs();
          delta = diff;
        }
      }
    }
    return delta;
  }

  final double dx = snapAxis(
    <double>[bounds.left, bounds.center.dx, bounds.right],
    <double>[0, pageSize.width / 2, pageSize.width],
  );
  final double dy = snapAxis(
    <double>[bounds.top, bounds.center.dy, bounds.bottom],
    <double>[0, pageSize.height / 2, pageSize.height],
  );
  return Offset(dx, dy);
}
