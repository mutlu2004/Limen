/// Yazı/şekil nesnelerinin `page_objects.props` JSON'u.
///
/// Şema: `shape`, `stroke_color`, `fill_color?`, `stroke_width`, `dash?`,
/// `sides?`. Çizgi/bağlayıcı uçları `start`/`end` olarak 0..1 aralığında
/// normalize edilir; böylece şekil taşınıp ölçeklenirken uçlar korunur.
library;

import 'dart:ui' show Offset;

class ShapeStyle {
  const ShapeStyle({
    required this.shape,
    required this.strokeColor,
    this.fillColor,
    this.strokeWidth = 4.0,
    this.dash = false,
    this.sides = 6,
    this.start = Offset.zero,
    this.end = const Offset(1, 1),
  });

  /// `line`, `connector`, `curve`, `rect`, `ellipse`, `triangle`, `diamond`, `polygon`.
  final String shape;
  final int strokeColor;
  final int? fillColor;
  final double strokeWidth;
  final bool dash;
  final int sides;

  /// 0..1 normalize başlangıç/bitiş (çizgi türleri için).
  final Offset start;
  final Offset end;

  bool get isOpen =>
      shape == 'line' || shape == 'connector' || shape == 'curve';

  Map<String, dynamic> toJson() => <String, dynamic>{
    'shape': shape,
    'stroke_color': strokeColor,
    if (fillColor != null) 'fill_color': fillColor,
    'stroke_width': strokeWidth,
    if (dash) 'dash': true,
    if (shape == 'polygon') 'sides': sides,
    if (isOpen) ...<String, dynamic>{
      'start': <double>[start.dx, start.dy],
      'end': <double>[end.dx, end.dy],
    },
  };

  static ShapeStyle fromJson(Map<String, dynamic> json) {
    return ShapeStyle(
      shape: json['shape'] as String? ?? 'rect',
      strokeColor: (json['stroke_color'] as num?)?.toInt() ?? 0xFF1B1B1B,
      fillColor: (json['fill_color'] as num?)?.toInt(),
      strokeWidth: (json['stroke_width'] as num?)?.toDouble() ?? 4.0,
      dash: json['dash'] == true,
      sides: (json['sides'] as num?)?.toInt() ?? 6,
      start: _offsetFromJson(json['start']) ?? Offset.zero,
      end: _offsetFromJson(json['end']) ?? const Offset(1, 1),
    );
  }

  ShapeStyle copyWith({
    String? shape,
    int? strokeColor,
    int? fillColor,
    bool clearFill = false,
    double? strokeWidth,
    bool? dash,
    int? sides,
    Offset? start,
    Offset? end,
  }) {
    return ShapeStyle(
      shape: shape ?? this.shape,
      strokeColor: strokeColor ?? this.strokeColor,
      fillColor: clearFill ? null : (fillColor ?? this.fillColor),
      strokeWidth: strokeWidth ?? this.strokeWidth,
      dash: dash ?? this.dash,
      sides: sides ?? this.sides,
      start: start ?? this.start,
      end: end ?? this.end,
    );
  }
}

Offset? _offsetFromJson(Object? value) {
  if (value is List && value.length >= 2) {
    final Object? x = value[0];
    final Object? y = value[1];
    if (x is num && y is num) return Offset(x.toDouble(), y.toDouble());
  }
  return null;
}
