/// Gerçek A4 (210 mm × 297 mm) ve milimetre tabanlı ölçü dönüşümleri.
///
/// Sayfa içi çizim koordinatları PDF noktasıdır (1 inç = 72 pt); bu yüzden
/// 1 mm = 72 / 25,4 pt. Ekran ölçeği ise Flutter'ın mantıksal pikseli üzerinden
/// `pxPerMm` ile tanımlanır (varsayılan: 160 dpi / 25,4 ≈ 6,30 px/mm).
library;

/// A4 kısa kenarı (mm).
const double kA4WidthMm = 210.0;

/// A4 uzun kenarı (mm).
const double kA4HeightMm = 297.0;

/// 1 milimetrenin sayfa (pt) birimi karşılığı.
const double kPointsPerMm = 72.0 / 25.4;

/// 1 sayfa biriminin (pt) milimetre karşılığı.
const double kMmPerPoint = 25.4 / 72.0;

/// Kalibrasyon yapılmadan önce kullanılan makul varsayılan: 160 dpi.
const double kDefaultPxPerMm = 160.0 / 25.4;

/// Kalibrasyon değeri için kabul edilen alt/üst sınır (mantıksal px / mm).
const double kMinPxPerMm = 2.0;
const double kMaxPxPerMm = 14.0;

/// Kareli şablon çizgi aralığı (mm).
const double kGridSpacingMm = 5.0;

/// Çizgili şablon çizgi aralığı (mm).
const double kLinedSpacingMm = 7.0;

/// Kalem kalınlığı aralığı (mm) ve hazır hızlı seçenekler.
const double kMinPenWidthMm = 0.2;
const double kMaxPenWidthMm = 3.0;
const List<double> kQuickPenWidthsMm = <double>[0.3, 0.5, 0.7, 1.0];

/// Milimetreyi sayfa (pt) birimine çevirir.
double mmToPageUnits(double mm) => mm * kPointsPerMm;

/// Sayfa (pt) birimini milimetreye çevirir.
double pageUnitsToMm(double units) => units * kMmPerPoint;

/// Kalem kalınlığını milimetre cinsinden güvenli aralığa sıkıştırır.
double clampPenWidthMm(double mm) =>
    mm.clamp(kMinPenWidthMm, kMaxPenWidthMm).toDouble();

/// Kalibrasyon değerini kabul edilen aralığa sıkıştırır.
double clampPxPerMm(double pxPerMm) =>
    pxPerMm.clamp(kMinPxPerMm, kMaxPxPerMm).toDouble();

/// Sayfa genişliğinin (pt) milimetre karşılığı.
double pageWidthToMm(double widthPt) => pageUnitsToMm(widthPt);

/// Milimetre değerini okunaklı biçimde yazar ("0.50 mm").
String formatPenWidthMm(double mm) => '${mm.toStringAsFixed(2)} mm';

/// Hızlı kalem kalınlığı etiketi ("0.3 mm", "0.5 mm", "0.7 mm", "1.0 mm").
String formatQuickPenWidthMm(double mm) => '${mm.toStringAsFixed(1)} mm';
