import 'package:x_notebook/core/ui_text.dart';

/// PDF dışa aktarma biçimi (#35): raster (flattened) veya vektör mürekkep.
enum PdfExportMode {
  flattened('flattened', 'Düz PDF'),
  vector('vector', 'Vektör PDF');

  const PdfExportMode(this.key, this._label);

  final String key;
  final String _label;
  String get label => uiText(_label);
}
