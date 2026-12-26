/// Editör tercihleri: lasso filtresi ve araç stilleri için ortak anahtarlar.
library;

import 'package:x_notebook/core/ui_text.dart';

import 'dart:convert';

/// Lasso "Seçime dahil olanlar" anahtarları (şema varsayılanıyla aynı sıra).
const List<String> kLassoFilterKeys = <String>[
  'handwriting',
  'images',
  'shapes',
  'arrows',
  'text_boxes',
  'tape',
  'sticky_notes',
];

Map<String, String> get kLassoFilterLabels => <String, String>{
  'handwriting': uiText('El yazısı'),
  'images': uiText('Resimler'),
  'shapes': uiText('Şekiller'),
  'arrows': uiText('Oklar'),
  'text_boxes': uiText('Metin kutuları'),
  'tape': uiText('Bant'),
  'sticky_notes': uiText('Yapışkan Notlar'),
};

const Map<String, bool> kDefaultLassoFilter = <String, bool>{
  'handwriting': true,
  'images': true,
  'shapes': false,
  'arrows': false,
  'text_boxes': true,
  'tape': false,
  'sticky_notes': false,
};

/// Silgi filtresi: hangi mürekkep türleri silinebilir.
const List<String> kEraserFilterKeys = <String>[
  'pen',
  'pencil',
  'highlighter',
  'tape',
];

Map<String, String> get kEraserFilterLabels => <String, String>{
  'pen': uiText('Kalem'),
  'pencil': uiText('Kurşun kalem'),
  'highlighter': uiText('Vurgulayıcı'),
  'tape': uiText('Bant'),
};

const Map<String, bool> kDefaultEraserFilter = <String, bool>{
  'pen': true,
  'highlighter': true,
  'pencil': true,
  'tape': true,
};

/// `app_settings.lasso_filter` JSON'unu varsayılanlarla birleştirir.
Map<String, bool> parseLassoFilter(String? json) {
  final Map<String, bool> result = Map<String, bool>.of(kDefaultLassoFilter);
  if (json == null || json.trim().isEmpty) return result;
  try {
    final Object? decoded = jsonDecode(json);
    if (decoded is! Map) return result;
    for (final String key in kLassoFilterKeys) {
      final Object? value = decoded[key];
      if (value is bool) result[key] = value;
    }
  } catch (_) {
    // Bozuk JSON varsayılanları korur.
  }
  return result;
}

/// `app_settings.tool_styles` JSON'u (araç başına stil nesnesi).
Map<String, dynamic> parseToolStyles(String? json) {
  if (json == null || json.trim().isEmpty) return <String, dynamic>{};
  try {
    final Object? decoded = jsonDecode(json);
    if (decoded is Map) {
      return decoded.map(
        (Object? key, Object? value) =>
            MapEntry<String, dynamic>(key.toString(), value),
      );
    }
  } catch (_) {
    // Bozuk JSON boş stil haritasına düşer.
  }
  return <String, dynamic>{};
}

Map<String, dynamic>? toolStyleMap(Object? value) {
  if (value is Map) {
    return value.map(
      (Object? key, Object? item) =>
          MapEntry<String, dynamic>(key.toString(), item),
    );
  }
  return null;
}

int? intFromStyle(Object? value) {
  if (value is num) return value.toInt();
  return null;
}

double? doubleFromStyle(Object? value) {
  if (value is num) return value.toDouble();
  return null;
}

bool? boolFromStyle(Object? value) {
  if (value is bool) return value;
  return null;
}

Map<String, bool>? eraserFilterFromStyle(Object? value) {
  if (value is! Map) return null;
  final Map<String, bool> filter = Map<String, bool>.of(kDefaultEraserFilter);
  for (final String key in kEraserFilterKeys) {
    final Object? flag = value[key];
    if (flag is bool) filter[key] = flag;
  }
  return filter;
}
