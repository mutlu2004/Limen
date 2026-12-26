import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/object_content.dart';
import '../editor_controller.dart';
import '../editor_state.dart';
import '../ink_palette.dart';
import 'radial_wheel_models.dart';

/// Kalınlık panelindeki tek hızlı seçenek.
class RadialWidthChoice {
  const RadialWidthChoice({
    required this.name,
    required this.value,
    required this.visualWidth,
  });

  final String name;

  /// Kontrolcüye yazılacak gerçek değer (kalınlık, silgi çarpanı, punto...).
  final double value;

  /// Düğmedeki çizgi glyph'ini çizerken kullanılan görsel kalınlık.
  final double visualWidth;
}

/// Aktif araca göre "sol" kalınlık düğmesinin bağlandığı seçenekler.
class RadialWidthSpec {
  const RadialWidthSpec({
    required this.caption,
    required this.current,
    required this.choices,
    required this.apply,
  });

  final String caption;
  final double current;
  final List<RadialWidthChoice> choices;
  final ValueChanged<double> apply;

  int get selectedIndex {
    for (int i = 0; i < choices.length; i++) {
      if ((choices[i].value - current).abs() < 0.01) return i;
    }
    return -1;
  }

  String get currentName {
    final int index = selectedIndex;
    return index < 0 ? '' : choices[index].name;
  }

  double get currentVisualWidth {
    final int index = selectedIndex;
    return index < 0 ? 4.0 : choices[index].visualWidth;
  }
}

List<RadialWidthChoice> _widthChoices(List<InkWidthOption> options) =>
    <RadialWidthChoice>[
      for (final InkWidthOption option in options)
        RadialWidthChoice(
          name: option.name,
          value: option.width,
          visualWidth: option.width,
        ),
    ];

/// Aktif araç ve mevcut duruma göre hızlı kalınlık seçeneklerini üretir.
RadialWidthSpec radialWidthSpecFor(
  EditorState state,
  EditorController controller,
) {
  switch (state.tool) {
    case EditorTool.highlighter:
      return RadialWidthSpec(
        caption: uiText('Vurgulayıcı kalınlığı'),
        current: state.highlighterWidth,
        choices: _widthChoices(InkPalette.highlighterWidths),
        apply: controller.setHighlighterWidth,
      );
    case EditorTool.tape:
      return RadialWidthSpec(
        caption: uiText('Bant genişliği'),
        current: state.tapeWidth,
        choices: _widthChoices(InkPalette.tapeWidths),
        apply: controller.setTapeWidth,
      );
    case EditorTool.shape:
      return RadialWidthSpec(
        caption: uiText('Şekil çizgi kalınlığı'),
        current: state.shapeWidth,
        choices: _widthChoices(InkPalette.widths),
        apply: controller.setShapeWidth,
      );
    case EditorTool.text:
      return RadialWidthSpec(
        caption: uiText('Metin boyutu'),
        current: state.textSize,
        choices: <RadialWidthChoice>[
          for (final TextSizeOption option in kTextSizeOptions)
            RadialWidthChoice(
              name: option.name,
              value: option.size,
              visualWidth: (option.size / 4).clamp(2.0, 7.0),
            ),
        ],
        apply: controller.setTextSize,
      );
    case EditorTool.eraser:
      const List<double> visuals = <double>[2.0, 4.5, 7.0];
      return RadialWidthSpec(
        caption: uiText('Silgi boyutu'),
        current: state.eraserScale,
        choices: <RadialWidthChoice>[
          for (int i = 0; i < InkPalette.eraserScales.length; i++)
            RadialWidthChoice(
              name: InkPalette.eraserSizeNames[i],
              value: InkPalette.eraserScales[i],
              visualWidth: visuals[i],
            ),
        ],
        apply: controller.setEraserScale,
      );
    default:
      return RadialWidthSpec(
        caption: uiText('Kalem kalınlığı'),
        current: state.penWidth,
        choices: _widthChoices(InkPalette.widths),
        apply: controller.setPenWidth,
      );
  }
}

/// Renk panelinde gösterilecek hızlı renkler (aktif araca göre).
List<InkColorOption> radialQuickColorsFor(EditorTool tool) {
  if (tool == EditorTool.sticky) {
    return <InkColorOption>[
      for (final StickyColorOption option in kStickyColorOptions)
        InkColorOption(name: option.name, argb: option.argb),
    ];
  }
  final List<InkColorOption> result = <InkColorOption>[...InkPalette.colors];
  final List<InkColorOption> extras = switch (tool) {
    EditorTool.highlighter => InkPalette.highlighterQuickColors,
    EditorTool.tape => InkPalette.tapeQuickColors,
    _ => InkPalette.penQuickColors,
  };
  for (final InkColorOption option in extras) {
    if (!result.any((InkColorOption item) => item.argb == option.argb)) {
      result.add(option);
    }
  }
  return result;
}

/// Aktif aracın renk değeri (renk dairesi ve merkez önizleme için).
int radialActiveColor(EditorState state) => switch (state.tool) {
  EditorTool.highlighter => state.highlighterColor,
  EditorTool.tape => state.tapeColor,
  EditorTool.shape => state.shapeColor,
  EditorTool.text => state.textColor,
  EditorTool.sticky => stickyColorOption(state.stickyColorKey).argb,
  _ => state.penColor,
};

/// Renk seçici başlığı.
String radialColorTitle(EditorTool tool) => switch (tool) {
  EditorTool.highlighter => uiText('Vurgulayıcı rengi'),
  EditorTool.tape => uiText('Bant rengi'),
  EditorTool.shape => uiText('Şekil rengi'),
  EditorTool.text => uiText('Metin rengi'),
  EditorTool.sticky => uiText('Yapışkan not rengi'),
  _ => uiText('Kalem rengi'),
};

/// Seçilen rengi aktif araca (yoksa kalem rengine) uygular.
void applyRadialColor(EditorController controller, EditorTool tool, int argb) {
  switch (tool) {
    case EditorTool.highlighter:
      controller.setHighlighterColor(argb);
    case EditorTool.tape:
      controller.setTapeColor(argb);
    case EditorTool.shape:
      controller.setShapeColor(argb);
    case EditorTool.text:
      controller.setTextColor(argb);
    case EditorTool.sticky:
      for (final StickyColorOption option in kStickyColorOptions) {
        if (option.argb == argb) {
          controller.setStickyColor(option.key);
          return;
        }
      }
      // Yapışkan not paleti yalnızca hazır renk anahtarlarını destekler.
      return;
    default:
      controller.setPenColor(argb);
  }
}

/// Mevcut kalem/kurşun kalem/vurgulayıcı durumundan kaydedilebilir önayar.
QuickPenPreset quickPresetFromState(
  EditorState state, {
  required String id,
  required String name,
}) {
  switch (state.tool) {
    case EditorTool.highlighter:
      return QuickPenPreset(
        id: id,
        name: name,
        tool: EditorTool.highlighter,
        penType: state.penType,
        color: state.highlighterColor,
        width: state.highlighterWidth,
      );
    case EditorTool.pencil:
      return QuickPenPreset(
        id: id,
        name: name,
        tool: EditorTool.pencil,
        penType: state.penType,
        color: state.penColor,
        width: state.penWidth,
      );
    default:
      return QuickPenPreset(
        id: id,
        name: name,
        tool: EditorTool.pen,
        penType: state.penType,
        color: state.penColor,
        width: state.penWidth,
      );
  }
}

/// Kayıtlı önayarı aktif araca uygular.
void applyQuickPreset(EditorController controller, QuickPenPreset preset) {
  switch (preset.tool) {
    case EditorTool.highlighter:
      controller.setHighlighterColor(preset.color);
      controller.setHighlighterWidth(preset.width);
      controller.setTool(EditorTool.highlighter);
    case EditorTool.pencil:
      controller.setPenColor(preset.color);
      controller.setPenWidth(preset.width);
      controller.setTool(EditorTool.pencil);
    default:
      controller.setPenType(preset.penType);
      controller.setPenColor(preset.color);
      controller.setPenWidth(preset.width);
      controller.setTool(EditorTool.pen);
  }
}

/// Önayar kartındaki kısa açıklama ("Dolma kalem · 4.0" gibi).
String radialPresetSubtitle(QuickPenPreset preset) {
  final String tool = switch (preset.tool) {
    EditorTool.highlighter => uiText('Vurgulayıcı'),
    EditorTool.pencil => uiText('Kurşun kalem'),
    _ => preset.penType.label,
  };
  final String width = preset.width == preset.width.roundToDouble()
      ? preset.width.toStringAsFixed(0)
      : preset.width.toStringAsFixed(1);
  return '$tool · $width';
}
