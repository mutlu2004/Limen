import '../../core/ink/pen_engine.dart';

/// Tek bir kalem ucunun (dolma / tükenmez / fırça) bağımsız ayarları.
class PenTypeSettings {
  const PenTypeSettings({
    this.pressureSensitivity = kDefaultPressureSensitivity,
    this.stabilization = kDefaultPenStabilization,
    this.tipSharpness = kDefaultTipSharpness,
    this.drawAndHold = true,
  });

  final double pressureSensitivity;
  final double stabilization;
  final double tipSharpness;
  final bool drawAndHold;

  PenTypeSettings copyWith({
    double? pressureSensitivity,
    double? stabilization,
    double? tipSharpness,
    bool? drawAndHold,
  }) {
    return PenTypeSettings(
      pressureSensitivity: pressureSensitivity ?? this.pressureSensitivity,
      stabilization: stabilization ?? this.stabilization,
      tipSharpness: tipSharpness ?? this.tipSharpness,
      drawAndHold: drawAndHold ?? this.drawAndHold,
    );
  }
}

/// Her kalem türünün kendi varsayılan ayarı vardır; bir türdeki değişiklik
/// diğerlerini etkilemez.
const Map<PenType, PenTypeSettings> kDefaultPenTypeSettings =
    <PenType, PenTypeSettings>{
      PenType.fountain: PenTypeSettings(),
      PenType.ballpoint: PenTypeSettings(),
      PenType.brush: PenTypeSettings(),
    };
