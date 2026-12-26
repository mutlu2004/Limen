import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Kapak / kâğıt / dil / yön anahtarlarının tema rollerine eşlemesi.
///
/// Renkler yalnızca `AppPalette` rollerinden türetilir; yeni ham hex yoktur.
class CoverChoice {
  const CoverChoice(this.key, this.label);
  final String key;
  final String label;
}

List<CoverChoice> get coverChoices => <CoverChoice>[
  CoverChoice('plain_brown', uiText('Sade')),
  CoverChoice('navy', uiText('Lacivert')),
  CoverChoice('forest', uiText('Yeşil')),
  CoverChoice('brick', uiText('Kiremit')),
  CoverChoice('plum', uiText('Mor')),
  CoverChoice('slate', uiText('Antrasit')),
];

class PaperColorChoice {
  const PaperColorChoice(this.key, this.label);
  final String key;
  final String label;
}

List<PaperColorChoice> get paperColorChoices => <PaperColorChoice>[
  PaperColorChoice('white', uiText('Beyaz kâğıt')),
  PaperColorChoice('yellow', uiText('Sarı kâğıt')),
  PaperColorChoice('cream', uiText('Krem kâğıt')),
  PaperColorChoice('dark', uiText('Koyu kâğıt')),
];

Map<String, String> get templateLanguageLabels => <String, String>{
  'tr': uiText('Türkçe'),
  'en': uiText('İngilizce'),
};

Map<String, String> get orientationLabels => <String, String>{
  'portrait': uiText('Dikey'),
  'landscape': uiText('Yatay'),
};

String coverLabelForKey(String? key) {
  for (final CoverChoice choice in coverChoices) {
    if (choice.key == key) return choice.label;
  }
  return uiText('Sade');
}

Color coverColorForKey(BuildContext context, String? key) {
  final AppPalette p = context.palette;
  return switch (key) {
    'navy' => p.chrome,
    'forest' => Color.lerp(p.success, p.chromeStrong, 0.35)!,
    'brick' => Color.lerp(p.danger, p.warning, 0.28)!,
    'plum' => Color.lerp(p.accent, p.danger, 0.42)!,
    'slate' => Color.lerp(p.text, p.chromeStrong, 0.45)!,
    _ => p.cover,
  };
}

String paperColorLabelForKey(String key) {
  for (final PaperColorChoice choice in paperColorChoices) {
    if (choice.key == key) return choice.label;
  }
  return uiText('Sarı kâğıt');
}

Color paperColorForKey(BuildContext context, String key) =>
    paperColorForPalette(context.palette, key);

Color paperColorForPalette(AppPalette p, String key) {
  return switch (key) {
    'white' => Color.lerp(p.paper, p.surfaceRaised, 0.72)!,
    'cream' => Color.lerp(p.paper, p.warningSoft, 0.42)!,
    'dark' => p.chromeStrong,
    _ => p.paper,
  };
}

Color paperLineColorForKey(BuildContext context, String key) =>
    paperLineColorForPalette(context.palette, key);

Color paperLineColorForPalette(AppPalette p, String key) {
  if (key == 'dark') {
    return p.chromeMuted.withValues(alpha: 0.34);
  }
  return p.paperLine;
}

String templateLanguageLabel(String key) => templateLanguageLabels[key] ?? key;

String orientationLabel(String key) => orientationLabels[key] ?? key;
