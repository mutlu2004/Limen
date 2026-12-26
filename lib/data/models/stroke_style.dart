/// Mürekkep / şekil nesnelerinin `page_objects.props` JSON'u.
library;

class StrokeStyle {
  const StrokeStyle({
    this.tool = 'pen',
    required this.color,
    required this.width,
    this.opacity = 1.0,
    this.pattern = 'solid',
    this.preset,
    this.penType,
    this.pressureSensitivity,
    this.stabilization,
    this.tipSharpness,
  });

  /// `pen`, `pencil`, `highlighter`, `tape`, `ruler` (şema yorumu).
  final String tool;

  /// ARGB 32-bit renk değeri; mürekkep ışıktan bağımsız kalır.
  final int color;

  /// Mantıksal sayfa biriminde kalınlık (pt).
  final double width;
  final double opacity;

  /// `solid` veya `dashed`.
  final String pattern;
  final String? preset;

  /// Kalem ucu (`fountain`, `ballpoint`, `brush`); dolma/tükenmez/fırça.
  final String? penType;

  /// Basınç duyarlılığı (0..1). `null` ise eski çizgiler gibi sabit genişlik.
  final double? pressureSensitivity;

  /// Çizgi stabilizasyonu (0..1); dokümantasyon ve geri yükleme için saklanır.
  final double? stabilization;

  /// Dolma kalem uç keskinliği (0..1).
  final double? tipSharpness;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'tool': tool,
    'color': color,
    'width': width,
    'opacity': opacity,
    'pattern': pattern,
    if (preset != null) 'preset': preset,
    if (penType != null) 'pen_type': penType,
    if (pressureSensitivity != null)
      'pressure_sensitivity': pressureSensitivity,
    if (stabilization != null) 'stabilization': stabilization,
    if (tipSharpness != null) 'tip_sharpness': tipSharpness,
  };

  static StrokeStyle fromJson(Map<String, dynamic> json) {
    return StrokeStyle(
      tool: json['tool'] as String? ?? 'pen',
      color: (json['color'] as num?)?.toInt() ?? 0xFF1B1B1B,
      width: (json['width'] as num?)?.toDouble() ?? 4.0,
      opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
      pattern: json['pattern'] as String? ?? 'solid',
      preset: json['preset'] as String?,
      penType: json['pen_type'] as String?,
      pressureSensitivity: (json['pressure_sensitivity'] as num?)?.toDouble(),
      stabilization: (json['stabilization'] as num?)?.toDouble(),
      tipSharpness:
          ((json['tip_sharpness'] ?? json['sharpness']) as num?)?.toDouble(),
    );
  }

  StrokeStyle copyWith({
    String? tool,
    int? color,
    double? width,
    double? opacity,
    String? pattern,
    String? preset,
    String? penType,
    double? pressureSensitivity,
    double? stabilization,
    double? tipSharpness,
  }) {
    return StrokeStyle(
      tool: tool ?? this.tool,
      color: color ?? this.color,
      width: width ?? this.width,
      opacity: opacity ?? this.opacity,
      pattern: pattern ?? this.pattern,
      preset: preset ?? this.preset,
      penType: penType ?? this.penType,
      pressureSensitivity: pressureSensitivity ?? this.pressureSensitivity,
      stabilization: stabilization ?? this.stabilization,
      tipSharpness: tipSharpness ?? this.tipSharpness,
    );
  }
}
