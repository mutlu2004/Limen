import 'package:flutter/widgets.dart';

import '../../core/units/paper_units.dart';

/// "1:1 A4" boyut kilidinin yumuşak yakınlaştırma süresi.
const Duration kA4ActualSizeDuration = Duration(milliseconds: 200);

/// Kağıt/Zoom Modu'nda kağıt katmanının hafif küçülme oranı (bkz. EditorPageCanvas).
const double kPaperTransformModeScale = 0.985;

/// Sayfa genişliği ekranda tam olarak [pageWidthMm] milimetre görünecek şekilde
/// gereken tuval yakınlaştırma katsayısını hesaplar.
///
/// [pageWidthLayout] sayfanın düzen (layout) koordinatındaki genişliği,
/// [pxPerMm] kalibre edilmiş mantıksal piksel / milimetre değeridir.
/// [paperScale] kağıt katmanına ayrıca uygulanan görsel ölçek katsayısıdır
/// (Kağıt/Zoom Modu'nda 0.985); fiziksel genişliğin tam olması için hesaba
/// katılır.
double a4ActualSizeScale({
  required double pageWidthMm,
  required double pageWidthLayout,
  required double pxPerMm,
  double paperScale = 1.0,
}) {
  if (pageWidthLayout <= 0 ||
      pageWidthMm <= 0 ||
      pxPerMm <= 0 ||
      paperScale <= 0) {
    return 1.0;
  }
  final double targetWidth = pageWidthMm * pxPerMm;
  final double visibleLayoutWidth = pageWidthLayout * paperScale;
  return (targetWidth / visibleLayoutWidth).clamp(0.05, 32.0).toDouble();
}

/// 1:1 A4 görünümü için tuval matrisini üretir.
///
/// Sayfa merkezi ([pageCenterX], [pageTopY]) kaydırma içeriği koordinatındadır.
/// Yatayda sayfa merkezi görünüm alanının tam ortasına ([viewportWidth] / 2)
/// yerleştirilir; dikeyde sayfa üstü [topInset] kadar aşağıdan başlar.
Matrix4 a4ActualSizeMatrix({
  required double scale,
  required double viewportWidth,
  required double pageCenterX,
  double pageTopY = 0,
  double topInset = 0,
}) {
  final double tx = viewportWidth / 2 - scale * pageCenterX;
  final double ty = topInset - scale * pageTopY;
  return Matrix4.identity()
    ..translateByDouble(tx, ty, 0, 1)
    ..multiply(Matrix4.diagonal3Values(scale, scale, 1));
}

/// Yatay kaydırmalı düzende [pageIndex]. sayfanın içerik koordinatı merkezi.
double horizontalPageCenterX({
  required int pageIndex,
  required double pageWidthLayout,
  double leadingPadding = 32,
  double pageGap = 32,
}) {
  final int safeIndex = pageIndex < 0 ? 0 : pageIndex;
  return leadingPadding +
      safeIndex * (pageWidthLayout + pageGap) +
      pageWidthLayout / 2;
}

/// Kalibre edilmiş `pxPerMm` değerinden A4 genişliğinin mantıksal pikseli.
double a4ScreenWidthPx(double pxPerMm) => kA4WidthMm * pxPerMm;
