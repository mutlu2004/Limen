import 'package:x_notebook/core/ui_text.dart';

/// Şablon kategorileri (S08 akordeon bölümleri).
const List<String> templateCategoryOrder = <String>[
  'temel',
  'yazim',
  'planlayici',
  'muzik',
];

String templateCategoryLabel(String category) {
  return switch (category) {
    'temel' => uiText('Temel'),
    'yazim' => uiText('Yazım kâğıtları'),
    'planlayici' => uiText('Planlayıcı'),
    'muzik' => uiText('Müzik'),
    _ => category,
  };
}

Map<String, List<T>> groupTemplatesByCategory<T>(
  List<T> templates,
  String Function(T) categoryOf,
) {
  final Map<String, List<T>> grouped = <String, List<T>>{
    for (final String category in templateCategoryOrder) category: <T>[],
  };
  for (final T template in templates) {
    grouped.putIfAbsent(categoryOf(template), () => <T>[]).add(template);
  }
  return grouped;
}

/// `paperStyle` değerinin kısa açıklaması (erişilebilirlik / özet metinleri).
String paperStyleLabel(String paperStyle) {
  return switch (paperStyle) {
    'blank' => uiText('Boş sayfa'),
    'dotted' => uiText('Noktalı'),
    'narrow_lined' => uiText('Dar çizgili'),
    'wide_lined' => uiText('Geniş çizgili'),
    'grid' => uiText('Kareli'),
    'cornell' => uiText('Cornell düzeni'),
    'legal' => uiText('Hukuk düzeni'),
    'single_col' => uiText('Tek sütun'),
    'single_col_mixed' => uiText('Karışık tek sütun'),
    'three_col' => uiText('Üç sütun'),
    'accounting' => uiText('Muhasebe defteri'),
    'monthly_planner_b' => uiText('Aylık planlayıcı ızgarası'),
    'monthly_planner_c' => uiText('Aylık planlayıcı listesi'),
    'todo' => uiText('Yapılacaklar listesi'),
    'weekly_planner_a' => uiText('Haftalık planlayıcı'),
    'guitar_notes' => uiText('Gitar notası dizeleri'),
    'guitar_lesson' => uiText('Gitar dersi düzeni'),
    'music_sheet' => uiText('Nota kağıdı dizeleri'),
    _ => paperStyle,
  };
}

/// Şablon önizlemesi için sabit en-boy oranı (A4 dikey).
const double kTemplatePreviewAspect = 595.28 / 841.89;

/// Sayfa önizlemeleri için güvenli kısaltılmış başlık.
String templateDisplayName(String name) =>
    name.trim().isEmpty ? uiText('Adsız şablon') : uiText(name);
