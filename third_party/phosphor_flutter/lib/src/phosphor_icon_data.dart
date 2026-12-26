// Patched for Flutter 3.47+: IconData is a final class and can no longer be
// extended outside the Flutter framework. The generated icon tables now use
// plain const IconData values, so these types are only kept as lightweight
// metadata holders for source compatibility with the upstream API.
library phosphor_flutter;

import 'package:flutter/widgets.dart';

class PhosphorIconData {
  const PhosphorIconData(this.codePoint, this.style);

  final int codePoint;
  final String style;

  IconData get iconData => IconData(
        codePoint,
        fontFamily: 'Phosphor$style',
        fontPackage: 'phosphor_flutter',
        matchTextDirection: true,
      );
}

class PhosphorFlatIconData extends PhosphorIconData {
  const PhosphorFlatIconData(int codePoint, String style)
      : super(codePoint, style);
}

class PhosphorDuotoneIconData extends PhosphorFlatIconData {
  const PhosphorDuotoneIconData(int codePoint, this.secondary)
      : super(codePoint, 'Duotone');

  final IconData secondary;
}
