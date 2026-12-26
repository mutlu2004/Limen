import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/painting.dart' show Color;

/// Mürekkep renkleri ışıktan bağımsızdır; açık ve koyu temada aynı kalır.
class InkColorOption {
  const InkColorOption({required this._name, required this.argb});
  final String _name;
  String get name => uiText(_name);
  final int argb;
  Color get color => Color(argb);
}

class InkWidthOption {
  const InkWidthOption({required this._name, required this.width});
  final String _name;
  String get name => uiText(_name);
  final double width;
}

class InkPatternOption {
  const InkPatternOption({required this.key, required this._label});
  final String key;
  final String _label;
  String get label => uiText(_label);
}

abstract final class InkPalette {
  static const List<InkColorOption> colors = <InkColorOption>[
    InkColorOption(name: 'Siyah', argb: 0xFF1B1B1B),
    InkColorOption(name: 'Lacivert', argb: 0xFF1F3A68),
    InkColorOption(name: 'Kırmızı', argb: 0xFFB3261E),
    InkColorOption(name: 'Yeşil', argb: 0xFF1D6B45),
    InkColorOption(name: 'Turuncu', argb: 0xFF9A4A00),
    InkColorOption(name: 'Sarı', argb: 0xFFF2C94C),
  ];

  static const List<InkWidthOption> widths = <InkWidthOption>[
    InkWidthOption(name: 'İnce', width: 2.0),
    InkWidthOption(name: 'Orta', width: 4.0),
    InkWidthOption(name: 'Kalın', width: 7.0),
  ];

  static const List<InkWidthOption> highlighterWidths = <InkWidthOption>[
    InkWidthOption(name: 'İnce', width: 10.0),
    InkWidthOption(name: 'Orta', width: 18.0),
    InkWidthOption(name: 'Kalın', width: 28.0),
  ];

  static const List<InkWidthOption> tapeWidths = <InkWidthOption>[
    InkWidthOption(name: 'İnce', width: 16.0),
    InkWidthOption(name: 'Orta', width: 24.0),
    InkWidthOption(name: 'Kalın', width: 34.0),
  ];

  /// Kalem çubuğundaki üç hızlı renk (siyah, kırmızı, beyaz).
  static const List<InkColorOption> penQuickColors = <InkColorOption>[
    InkColorOption(name: 'Siyah', argb: 0xFF1B1B1B),
    InkColorOption(name: 'Kırmızı', argb: 0xFFB3261E),
    InkColorOption(name: 'Beyaz', argb: 0xFFFDFDFB),
  ];

  /// Vurgulayıcı çubuğundaki üç hızlı renk (sarı, yeşil, turkuaz).
  static const List<InkColorOption> highlighterQuickColors = <InkColorOption>[
    InkColorOption(name: 'Sarı', argb: 0xFFF2C94C),
    InkColorOption(name: 'Yeşil', argb: 0xFFB9F18C),
    InkColorOption(name: 'Turkuaz', argb: 0xFF9FEAEE),
  ];

  /// Bant çubuğundaki üç hızlı renk.
  static const List<InkColorOption> tapeQuickColors = <InkColorOption>[
    InkColorOption(name: 'Sarı', argb: 0xFFF1E4A6),
    InkColorOption(name: 'Pembe', argb: 0xFFF6BCCB),
    InkColorOption(name: 'Mavi', argb: 0xFFB9D9F5),
  ];

  static const List<InkPatternOption> patterns = <InkPatternOption>[
    InkPatternOption(key: 'solid', label: 'Düz'),
    InkPatternOption(key: 'dashed', label: 'Kesikli'),
  ];

  static const int defaultColor = 0xFF1B1B1B;
  static const double defaultWidth = 4.0;
  static const int whiteColor = 0xFFFDFDFB;

  /// Fosforlu varsayılanı: yarı saydam sarı, geniş uç.
  static const int highlighterDefaultColor = 0xFFF2C94C;
  static const double highlighterDefaultWidth = 18.0;
  static const double highlighterOpacity = 0.38;

  /// Bant varsayılanı: yarı saydam şerit.
  static const int tapeDefaultColor = 0xFFF1E4A6;
  static const double tapeDefaultWidth = 24.0;
  static const double tapeOpacity = 0.62;

  /// Mantıksal sayfa biriminde silgi yarıçapı.
  static const double eraserRadius = 8.0;

  /// Silgi boyut çarpanları: küçük / orta / büyük.
  static const List<double> eraserScales = <double>[0.6, 1.0, 1.6];
  static List<String> get eraserSizeNames => isEnglish
      ? const ['Small', 'Medium', 'Large']
      : const ['Küçük', 'Orta', 'Büyük'];

  static const double swatchSize = 28.0;
  static const double strokeSampleWidth = 20.0;
}
