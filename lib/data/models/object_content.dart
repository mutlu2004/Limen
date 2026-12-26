/// Nesne içerikleri: metin kutusu, yapışkan not, resim ve çıkartma `props`
/// JSON sözleşmeleri ile renk/boyut seçenekleri (`replica/schema.sql`).
library;

import 'package:x_notebook/core/ui_text.dart';

import 'dart:convert';
import 'dart:ui' show Rect;

/// Yapışkan not paleti: 9 renk (S27 sağ kenar dikey palet).
class StickyColorOption {
  const StickyColorOption({
    required this.key,
    required this._name,
    required this.argb,
  });

  final String key;
  final String _name;
  String get name => uiText(_name);

  /// Opak pastel dolgu rengi.
  final int argb;
}

const List<StickyColorOption> kStickyColorOptions = <StickyColorOption>[
  StickyColorOption(key: 'pink', name: 'Pembe', argb: 0xFFFF9AA2),
  StickyColorOption(key: 'orange', name: 'Turuncu', argb: 0xFFFFBE7D),
  StickyColorOption(key: 'yellow', name: 'Sarı', argb: 0xFFFFE66D),
  StickyColorOption(key: 'green', name: 'Yeşil', argb: 0xFFA8E06C),
  StickyColorOption(key: 'teal', name: 'Turkuaz', argb: 0xFF7FE3D2),
  StickyColorOption(key: 'blue', name: 'Mavi', argb: 0xFF9CCBFF),
  StickyColorOption(key: 'purple', name: 'Mor', argb: 0xFFC3A6FF),
  StickyColorOption(key: 'magenta', name: 'Eflatun', argb: 0xFFF3A6E3),
  StickyColorOption(key: 'gray', name: 'Gri', argb: 0xFFD9D9D9),
];

const String kDefaultStickyColorKey = 'yellow';

StickyColorOption stickyColorOption(String key) {
  for (final StickyColorOption option in kStickyColorOptions) {
    if (option.key == key) return option;
  }
  return kStickyColorOptions[2];
}

bool isStickyColorKey(String key) =>
    kStickyColorOptions.any((StickyColorOption o) => o.key == key);

/// Yazı tipi boyutu seçenekleri (metin paleti).
class TextSizeOption {
  const TextSizeOption({required this._name, required this.size});
  final String _name;
  String get name => uiText(_name);
  final double size;
}

const List<TextSizeOption> kTextSizeOptions = <TextSizeOption>[
  TextSizeOption(name: 'Küçük', size: 14),
  TextSizeOption(name: 'Normal', size: 18),
  TextSizeOption(name: 'Büyük', size: 26),
  TextSizeOption(name: 'Başlık', size: 34),
];

const double kDefaultTextSize = 18;

/// Metin vurgusu renkleri (`highlight_color`; çizimde yarı saydam uygulanır).
class TextHighlightOption {
  const TextHighlightOption({
    required this.key,
    required this._name,
    required this.argb,
  });
  final String key;
  final String _name;
  String get name => uiText(_name);
  final int argb;
}

const List<TextHighlightOption> kTextHighlightOptions = <TextHighlightOption>[
  TextHighlightOption(key: 'yellow', name: 'Sarı', argb: 0xFFFFE45C),
  TextHighlightOption(key: 'pink', name: 'Pembe', argb: 0xFFFF9EC4),
  TextHighlightOption(key: 'green', name: 'Yeşil', argb: 0xFF9BE38B),
  TextHighlightOption(key: 'blue', name: 'Mavi', argb: 0xFF9CCBFF),
];

const List<String> kTextAlignKeys = <String>['left', 'center', 'right'];

Map<String, dynamic> decodeProps(String props) {
  try {
    final Object? decoded = jsonDecode(props);
    if (decoded is Map) {
      return decoded.map(
        (Object? key, Object? value) =>
            MapEntry<String, dynamic>(key.toString(), value),
      );
    }
  } catch (_) {
    // Bozuk props boş haritaya düşer.
  }
  return <String, dynamic>{};
}

String encodeProps(Map<String, dynamic> props) => jsonEncode(props);

/// `text` nesnesinin `props` içeriği.
class TextBoxContent {
  const TextBoxContent({
    this.text = '',
    this.fontSize = kDefaultTextSize,
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.align = 'left',
    this.color = 0xFF1B1B1B,
    this.highlightColor,
    this.pinned = false,
  });

  final String text;
  final double fontSize;
  final bool bold;
  final bool italic;
  final bool underline;

  /// `left`, `center` veya `right`.
  final String align;
  final int color;
  final int? highlightColor;
  final bool pinned;

  static TextBoxContent fromProps(String props) {
    final Map<String, dynamic> map = decodeProps(props);
    final Object? rawSize = map['font_size'];
    final Object? rawAlign = map['align'];
    final Object? rawHighlight = map['highlight_color'];
    return TextBoxContent(
      text: map['text'] is String ? map['text'] as String : '',
      fontSize: rawSize is num && rawSize > 0
          ? rawSize.toDouble()
          : kDefaultTextSize,
      bold: map['bold'] == true,
      italic: map['italic'] == true,
      underline: map['underline'] == true,
      align: rawAlign is String && kTextAlignKeys.contains(rawAlign)
          ? rawAlign
          : 'left',
      color: map['color'] is num ? (map['color'] as num).toInt() : 0xFF1B1B1B,
      highlightColor: rawHighlight is num ? rawHighlight.toInt() : null,
      pinned: map['pinned'] == true,
    );
  }

  Map<String, dynamic> toProps() => <String, dynamic>{
    'text': text,
    'font_size': fontSize,
    'bold': bold,
    'italic': italic,
    'underline': underline,
    'align': align,
    'color': color,
    'highlight_color': highlightColor,
    'pinned': pinned,
  };

  TextBoxContent copyWith({
    String? text,
    double? fontSize,
    bool? bold,
    bool? italic,
    bool? underline,
    String? align,
    int? color,
    int? highlightColor,
    bool clearHighlight = false,
    bool? pinned,
  }) {
    return TextBoxContent(
      text: text ?? this.text,
      fontSize: fontSize ?? this.fontSize,
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      underline: underline ?? this.underline,
      align: align ?? this.align,
      color: color ?? this.color,
      highlightColor: clearHighlight
          ? null
          : (highlightColor ?? this.highlightColor),
      pinned: pinned ?? this.pinned,
    );
  }
}

/// `sticky` nesnesinin `props` içeriği.
class StickyNoteContent {
  const StickyNoteContent({
    this.text = '',
    this.colorKey = kDefaultStickyColorKey,
    this.collapsed = false,
  });

  final String text;
  final String colorKey;
  final bool collapsed;

  static StickyNoteContent fromProps(String props) {
    final Map<String, dynamic> map = decodeProps(props);
    final Object? rawColor = map['color'];
    return StickyNoteContent(
      text: map['text'] is String ? map['text'] as String : '',
      colorKey: rawColor is String && isStickyColorKey(rawColor)
          ? rawColor
          : kDefaultStickyColorKey,
      collapsed: map['collapsed'] == true,
    );
  }

  Map<String, dynamic> toProps() => <String, dynamic>{
    'text': text,
    'color': colorKey,
    'collapsed': collapsed,
  };

  StickyNoteContent copyWith({
    String? text,
    String? colorKey,
    bool? collapsed,
  }) {
    return StickyNoteContent(
      text: text ?? this.text,
      colorKey: colorKey ?? this.colorKey,
      collapsed: collapsed ?? this.collapsed,
    );
  }
}

/// Resim kırpma dikdörtgeni: kaynak görsele göre 0..1 normalize.
class ImageCrop {
  const ImageCrop({this.x = 0, this.y = 0, this.width = 1, this.height = 1});

  final double x;
  final double y;
  final double width;
  final double height;

  static const ImageCrop full = ImageCrop();

  bool get isFull =>
      x.abs() < 0.0001 &&
      y.abs() < 0.0001 &&
      width >= 0.9999 &&
      height >= 0.9999;

  ImageCrop normalized() {
    final double nx = x.clamp(0.0, 0.96);
    final double ny = y.clamp(0.0, 0.96);
    final double nw = width.clamp(0.04, 1.0 - nx);
    final double nh = height.clamp(0.04, 1.0 - ny);
    return ImageCrop(x: nx, y: ny, width: nw, height: nh);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'x': x,
    'y': y,
    'w': width,
    'h': height,
  };

  static ImageCrop fromJson(Object? value) {
    if (value is! Map) return ImageCrop.full;
    double read(String key, double fallback) {
      final Object? raw = value[key];
      return raw is num ? raw.toDouble() : fallback;
    }

    return ImageCrop(
      x: read('x', 0),
      y: read('y', 0),
      width: read('w', 1),
      height: read('h', 1),
    ).normalized();
  }

  Rect get unitRect => Rect.fromLTWH(x, y, width, height);

  @override
  bool operator ==(Object other) =>
      other is ImageCrop &&
      other.x == x &&
      other.y == y &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(x, y, width, height);
}

/// `image` nesnesinin `props` içeriği (dosya `media_id` kolonunda).
class ImageContent {
  const ImageContent({
    this.source = 'gallery',
    this.crop = ImageCrop.full,
    this.opacity = 1,
  });

  /// `gallery` veya `camera`.
  final String source;
  final ImageCrop crop;
  final double opacity;

  static ImageContent fromProps(String props) {
    final Map<String, dynamic> map = decodeProps(props);
    final Object? rawSource = map['source'];
    final Object? rawOpacity = map['opacity'];
    return ImageContent(
      source: rawSource == 'camera' ? 'camera' : 'gallery',
      crop: ImageCrop.fromJson(map['crop']),
      opacity: rawOpacity is num ? rawOpacity.toDouble().clamp(0.0, 1.0) : 1.0,
    );
  }

  Map<String, dynamic> toProps() => <String, dynamic>{
    'source': source,
    'crop': crop.toJson(),
    'opacity': opacity,
  };

  ImageContent copyWith({String? source, ImageCrop? crop, double? opacity}) {
    return ImageContent(
      source: source ?? this.source,
      crop: crop ?? this.crop,
      opacity: opacity ?? this.opacity,
    );
  }
}

/// `element` nesnesinin `props` içeriği (paketli çıkartma/GIF).
class ElementContent {
  const ElementContent({
    required this.packKey,
    required this.elementKey,
    this.isGif = false,
  });

  final String packKey;
  final String elementKey;
  final bool isGif;

  static ElementContent? fromProps(String props) {
    final Map<String, dynamic> map = decodeProps(props);
    final Object? pack = map['pack_key'];
    final Object? element = map['element_key'];
    if (pack is! String || pack.isEmpty) return null;
    if (element is! String || element.isEmpty) return null;
    return ElementContent(
      packKey: pack,
      elementKey: element,
      isGif: map['is_gif'] == true,
    );
  }

  Map<String, dynamic> toProps() => <String, dynamic>{
    'pack_key': packKey,
    'element_key': elementKey,
    'is_gif': isGif,
  };
}
