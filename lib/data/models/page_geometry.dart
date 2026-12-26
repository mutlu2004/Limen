/// Sayfa boyutları (mantıksal pt). A4 = 595.28 × 841.89 pt.
library;

class PageDimensions {
  const PageDimensions(this.width, this.height);
  final double width;
  final double height;
}

const double kA4WidthPt = 595.28;
const double kA4HeightPt = 841.89;

PageDimensions pageDimensionsFor(String orientation) {
  return orientation == 'landscape'
      ? const PageDimensions(kA4HeightPt, kA4WidthPt)
      : const PageDimensions(kA4WidthPt, kA4HeightPt);
}
