import '../../core/ink/pen_engine.dart';
import '../../core/ink/shape_geometry.dart';
import '../../core/units/paper_units.dart';
import '../../data/database/app_database.dart';
import '../../data/models/editor_preferences.dart';
import '../../data/models/object_content.dart';
import 'ink_palette.dart';
import 'pen_type_settings.dart';

enum EditorTool {
  pen,
  pencil,
  highlighter,
  tape,
  eraser,
  lasso,
  shape,
  laser,
  ruler,
  text,
  sticky,
}

enum EraserMode { precision, standard, stroke, dab }

enum LassoType { freehand, rectangular }

enum LaserMode { dot, line }

/// Silgi moduna ve boyut çarpanına göre mantıksal yarıçap.
///
/// Standart silgi daha geniş siler; darbe silgisi tüm çizgiyi kaldırır.
double effectiveEraserRadius(EraserMode mode, {double scale = 1.0}) {
  final double base = switch (mode) {
    EraserMode.standard => InkPalette.eraserRadius * 2.2,
    EraserMode.dab => InkPalette.eraserRadius * 1.4,
    _ => InkPalette.eraserRadius,
  };
  return base * scale;
}

/// Silgi modunun yarıçap çarpanı (silme ve iz aynı değeri kullanır).
double eraserModeFactor(EraserMode mode) => switch (mode) {
  EraserMode.standard => 2.2,
  EraserMode.dab => 1.4,
  _ => 1.0,
};

/// Editör ekranının saf durumu (UI'dan bağımsız).
class EditorState {
  const EditorState({
    this.tool = EditorTool.pen,
    this.penColor = InkPalette.defaultColor,
    this.penWidth = InkPalette.defaultWidth,
    this.penPattern = 'solid',
    this.penOpacity = 1.0,
    this.penType = kDefaultPenType,
    this.penSettings = kDefaultPenTypeSettings,
    this.tapeColor = InkPalette.tapeDefaultColor,
    this.tapeWidth = InkPalette.tapeDefaultWidth,
    this.tapeStraight = false,
    this.highlighterColor = InkPalette.highlighterDefaultColor,
    this.highlighterWidth = InkPalette.highlighterDefaultWidth,
    this.highlighterOpacity = InkPalette.highlighterOpacity,
    this.highlighterStabilization = 0.0,
    this.highlighterStraightLine = false,
    this.pencilDrawAndHold = true,
    this.eraserMode = EraserMode.precision,
    this.eraserFilter = const <String>{'pen', 'highlighter', 'pencil', 'tape'},
    this.eraserScale = 1.0,
    this.eraserAutoDeselect = false,
    this.shapeKind = ShapeKind.rect,
    this.shapeColor = InkPalette.defaultColor,
    this.shapeWidth = InkPalette.defaultWidth,
    this.shapeDashed = false,
    this.shapeFill = false,
    this.shapeRecognition = true,
    this.lassoType = LassoType.freehand,
    this.lassoFilter = kDefaultLassoFilter,
    this.laserMode = LaserMode.line,
    this.rulerAngle = 0,
    this.rulerOffset = 0,
    this.stickyColorKey = kDefaultStickyColorKey,
    this.textSize = kDefaultTextSize,
    this.textColor = InkPalette.defaultColor,
    this.textBold = false,
    this.textItalic = false,
    this.textUnderline = false,
    this.textAlign = 'left',
    this.textHighlightColor,
    this.textPinned = false,
    this.editingTextId,
    this.editingDraft = '',
    this.objects = const <PageObjectRow>[],
    this.selectedIds = const <String>{},
    this.hasClipboard = false,
    this.isLoading = true,
    this.canUndo = false,
    this.canRedo = false,
    this.readOnly = false,
    this.errorMessage,
  });

  final EditorTool tool;
  final int penColor;
  final double penWidth;

  /// Kalem kalınlığının milimetre karşılığı (sayfa birimi: 1 mm = 72/25,4 pt).
  double get penWidthMm => pageUnitsToMm(penWidth);

  /// `solid` veya `dashed`.
  final String penPattern;
  final double penOpacity;

  /// Seçili kalem ucu ve her ucun kendi bağımsız ayar haritası.
  final PenType penType;
  final Map<PenType, PenTypeSettings> penSettings;
  PenTypeSettings get activePenSettings =>
      penSettings[penType] ?? const PenTypeSettings();

  /// Aktif kalem ucunun basınç duyarlılığı (0..1), stabilizasyonu (0..1),
  /// uç keskinliği (0..1) ve "Çiz ve tut" bayrağı.
  double get pressureSensitivity => activePenSettings.pressureSensitivity;
  double get penStabilization => activePenSettings.stabilization;
  double get tipSharpness => activePenSettings.tipSharpness;
  double get penSharpness => tipSharpness;
  double get penTipSharpness => tipSharpness;
  double get sharpness => tipSharpness;
  bool get penDrawHold => activePenSettings.drawAndHold;

  /// Bant aracı rengi/kalınlığı (yarı saydam bant şeridi).
  final int tapeColor;
  final double tapeWidth;

  /// "Düz bant": bant çizgisi başlangıç-bitiş arasında düz çizilir.
  final bool tapeStraight;
  bool get tapeStraightLine => tapeStraight;

  final int highlighterColor;
  final double highlighterWidth;
  final double highlighterOpacity;

  /// Vurgulayıcı stabilizasyonu (0..1) ve "Düz bir çizgi çiz" bayrağı.
  final double highlighterStabilization;
  final bool highlighterStraightLine;
  bool get highlighterStraight => highlighterStraightLine;

  /// Kurşun kalem "Çiz ve tut" bayrağı.
  final bool pencilDrawAndHold;
  bool get pencilDrawHold => pencilDrawAndHold;

  final EraserMode eraserMode;
  final Set<String> eraserFilter;

  /// Silgi boyutu çarpanı (küçük/orta/büyük).
  final double eraserScale;

  /// Silgi kullanılırken seçim otomatik kaldırılsın mı?
  final bool eraserAutoDeselect;
  final ShapeKind shapeKind;
  final int shapeColor;
  final double shapeWidth;
  final bool shapeDashed;
  final bool shapeFill;
  final bool shapeRecognition;
  final LassoType lassoType;
  final Map<String, bool> lassoFilter;
  final LaserMode laserMode;
  final double rulerAngle;
  final double rulerOffset;

  /// Yapışkan not paleti seçimi (9 renk anahtarı).
  final String stickyColorKey;

  /// Metin kutusu varsayılan/biçimlendirme durumu (`tool_styles.text`).
  final double textSize;
  final int textColor;
  final bool textBold;
  final bool textItalic;
  final bool textUnderline;
  final String textAlign;
  final int? textHighlightColor;
  final bool textPinned;

  /// Tuval üzerinde düzenlenen metin/yapışkan not ve taslak içeriği.
  final String? editingTextId;
  final String editingDraft;

  final List<PageObjectRow> objects;
  final Set<String> selectedIds;
  final bool hasClipboard;
  final bool isLoading;
  final bool canUndo;
  final bool canRedo;
  final bool readOnly;
  final String? errorMessage;

  bool get hasSelection => selectedIds.isNotEmpty;

  EditorState copyWith({
    EditorTool? tool,
    int? penColor,
    double? penWidth,
    String? penPattern,
    double? penOpacity,
    PenType? penType,
    Map<PenType, PenTypeSettings>? penSettings,
    double? pressureSensitivity,
    double? penStabilization,
    double? tipSharpness,
    bool? penDrawHold,
    int? tapeColor,
    double? tapeWidth,
    bool? tapeStraight,
    int? highlighterColor,
    double? highlighterWidth,
    double? highlighterOpacity,
    double? highlighterStabilization,
    bool? highlighterStraightLine,
    bool? pencilDrawAndHold,
    EraserMode? eraserMode,
    Set<String>? eraserFilter,
    double? eraserScale,
    bool? eraserAutoDeselect,
    ShapeKind? shapeKind,
    int? shapeColor,
    double? shapeWidth,
    bool? shapeDashed,
    bool? shapeFill,
    bool? shapeRecognition,
    LassoType? lassoType,
    Map<String, bool>? lassoFilter,
    LaserMode? laserMode,
    double? rulerAngle,
    double? rulerOffset,
    String? stickyColorKey,
    double? textSize,
    int? textColor,
    bool? textBold,
    bool? textItalic,
    bool? textUnderline,
    String? textAlign,
    int? textHighlightColor,
    bool clearTextHighlight = false,
    bool? textPinned,
    String? editingTextId,
    bool clearEditingText = false,
    String? editingDraft,
    List<PageObjectRow>? objects,
    Set<String>? selectedIds,
    bool? hasClipboard,
    bool? isLoading,
    bool? canUndo,
    bool? canRedo,
    bool? readOnly,
    String? errorMessage,
    bool clearError = false,
  }) {
    final PenType nextPenType = penType ?? this.penType;
    Map<PenType, PenTypeSettings> nextPenSettings =
        penSettings ?? this.penSettings;
    if (pressureSensitivity != null ||
        penStabilization != null ||
        tipSharpness != null ||
        penDrawHold != null) {
      final PenTypeSettings current =
          nextPenSettings[nextPenType] ?? const PenTypeSettings();
      nextPenSettings = <PenType, PenTypeSettings>{
        ...nextPenSettings,
        nextPenType: current.copyWith(
          pressureSensitivity: pressureSensitivity,
          stabilization: penStabilization,
          tipSharpness: tipSharpness,
          drawAndHold: penDrawHold,
        ),
      };
    }
    return EditorState(
      tool: tool ?? this.tool,
      penColor: penColor ?? this.penColor,
      penWidth: penWidth ?? this.penWidth,
      penPattern: penPattern ?? this.penPattern,
      penOpacity: penOpacity ?? this.penOpacity,
      penType: nextPenType,
      penSettings: nextPenSettings,
      tapeColor: tapeColor ?? this.tapeColor,
      tapeWidth: tapeWidth ?? this.tapeWidth,
      tapeStraight: tapeStraight ?? this.tapeStraight,
      highlighterColor: highlighterColor ?? this.highlighterColor,
      highlighterWidth: highlighterWidth ?? this.highlighterWidth,
      highlighterOpacity: highlighterOpacity ?? this.highlighterOpacity,
      highlighterStabilization:
          highlighterStabilization ?? this.highlighterStabilization,
      highlighterStraightLine:
          highlighterStraightLine ?? this.highlighterStraightLine,
      pencilDrawAndHold: pencilDrawAndHold ?? this.pencilDrawAndHold,
      eraserMode: eraserMode ?? this.eraserMode,
      eraserFilter: eraserFilter ?? this.eraserFilter,
      eraserScale: eraserScale ?? this.eraserScale,
      eraserAutoDeselect: eraserAutoDeselect ?? this.eraserAutoDeselect,
      shapeKind: shapeKind ?? this.shapeKind,
      shapeColor: shapeColor ?? this.shapeColor,
      shapeWidth: shapeWidth ?? this.shapeWidth,
      shapeDashed: shapeDashed ?? this.shapeDashed,
      shapeFill: shapeFill ?? this.shapeFill,
      shapeRecognition: shapeRecognition ?? this.shapeRecognition,
      lassoType: lassoType ?? this.lassoType,
      lassoFilter: lassoFilter ?? this.lassoFilter,
      laserMode: laserMode ?? this.laserMode,
      rulerAngle: rulerAngle ?? this.rulerAngle,
      rulerOffset: rulerOffset ?? this.rulerOffset,
      stickyColorKey: stickyColorKey ?? this.stickyColorKey,
      textSize: textSize ?? this.textSize,
      textColor: textColor ?? this.textColor,
      textBold: textBold ?? this.textBold,
      textItalic: textItalic ?? this.textItalic,
      textUnderline: textUnderline ?? this.textUnderline,
      textAlign: textAlign ?? this.textAlign,
      textHighlightColor: clearTextHighlight
          ? null
          : (textHighlightColor ?? this.textHighlightColor),
      textPinned: textPinned ?? this.textPinned,
      editingTextId: clearEditingText
          ? null
          : (editingTextId ?? this.editingTextId),
      editingDraft: editingDraft ?? this.editingDraft,
      objects: objects ?? this.objects,
      selectedIds: selectedIds ?? this.selectedIds,
      hasClipboard: hasClipboard ?? this.hasClipboard,
      isLoading: isLoading ?? this.isLoading,
      canUndo: canUndo ?? this.canUndo,
      canRedo: canRedo ?? this.canRedo,
      readOnly: readOnly ?? this.readOnly,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
