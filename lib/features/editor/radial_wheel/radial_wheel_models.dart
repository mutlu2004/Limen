import 'package:x_notebook/core/ui_text.dart';

import 'dart:ui';

import '../../../app/providers.dart';
import '../../../data/models/editor_preferences.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ink/pen_engine.dart';
import '../editor_state.dart';

/// Hızlı araç tekerinde açılabilen yardımcı paneller.
enum RadialWheelPanel { none, width, color, presets }

/// Tekerin altı hızlı erişim düğmesi.
///
/// Sıra aynı zamanda açılış animasyonundaki gecikmeyi belirler:
/// sol üst, sağ üst, sol, sağ, sol alt, sağ alt.
enum RadialWheelSlot { undo, redo, width, color, presets, penEraser }

/// Favori/kayıtlı kalem önayarı: araç, uç türü, renk ve kalınlık.
class QuickPenPreset {
  const QuickPenPreset({
    required this.id,
    required this.name,
    required this.tool,
    required this.penType,
    required this.color,
    required this.width,
  });

  final String id;
  final String name;
  final EditorTool tool;
  final PenType penType;
  final int color;
  final double width;
}

/// Yeni kurulumda hazır gelen dört favori kalem önayarı.
List<QuickPenPreset> get kDefaultQuickPenPresets => <QuickPenPreset>[
  QuickPenPreset(
    id: 'fountain-classic',
    name: uiText('Dolma Kalem'),
    tool: EditorTool.pen,
    penType: PenType.fountain,
    color: 0xFF1B1B1B,
    width: 4.0,
  ),
  QuickPenPreset(
    id: 'ballpoint-navy',
    name: uiText('Tükenmez'),
    tool: EditorTool.pen,
    penType: PenType.ballpoint,
    color: 0xFF1F3A68,
    width: 2.0,
  ),
  QuickPenPreset(
    id: 'brush-red',
    name: uiText('Fırça'),
    tool: EditorTool.pen,
    penType: PenType.brush,
    color: 0xFFB3261E,
    width: 7.0,
  ),
  QuickPenPreset(
    id: 'highlighter-yellow',
    name: uiText('Vurgulayıcı'),
    tool: EditorTool.highlighter,
    penType: PenType.fountain,
    color: 0xFFF2C94C,
    width: 18.0,
  ),
];

/// Kaydedilebilecek en fazla önayar sayısı.
const int kMaxQuickPenPresets = 6;

final wheelPositionProvider = Provider<Offset?>((ref) {
  final raw = ref.watch(settingsProvider).asData?.value.toolStyles;
  if (raw == null) return null;
  final data = toolStyleMap(parseToolStyles(raw)['wheelPosition']);
  final x = data?['x'], y = data?['y'];
  return x is num && y is num ? Offset(x.toDouble(), y.toDouble()) : null;
});

final quickPenPresetsProvider = Provider<List<QuickPenPreset>>((ref) {
  final raw = ref.watch(settingsProvider).asData?.value.toolStyles;
  if (raw == null) return kDefaultQuickPenPresets;
  final list = toolStyleMap(parseToolStyles(raw)['wheelPens'])?['items'];
  if (list is! List) return kDefaultQuickPenPresets;
  final items = <QuickPenPreset>[];
  for (final entry in list.take(kMaxQuickPenPresets)) {
    if (entry case {
      'id': String id,
      'name': String name,
      'tool': String tool,
      'type': String type,
      'color': int color,
      'width': num width,
    }) {
      if (width <= 0 || width > 100 || items.any((p) => p.id == id)) continue;
      items.add(
        QuickPenPreset(
          id: id,
          name: name,
          tool: switch (tool) {
            'highlighter' => EditorTool.highlighter,
            'pencil' => EditorTool.pencil,
            _ => EditorTool.pen,
          },
          penType: PenType.fromKey(type),
          color: color,
          width: width.toDouble(),
        ),
      );
    }
  }
  return items;
});

Future<void> saveWheelPens(WidgetRef ref, List<QuickPenPreset> pens) async {
  await ref.read(settingsRepositoryProvider).saveToolStyle('wheelPens', {
    'items': [
      for (final p in pens)
        {
          'id': p.id,
          'name': p.name,
          'tool': p.tool.name,
          'type': p.penType.key,
          'color': p.color,
          'width': p.width,
        },
    ],
  });
}

/// Hızlı araç tekeri kenar tetikleyicisinin görünürlüğü (varsayılan açık).
///
/// Üst çubuktaki "Daha fazla" menüsünden açılıp kapatılır; oturum boyunca
/// korunur, veritabanına yazılmaz.
final StateProvider<bool> radialWheelVisibleProvider = StateProvider<bool>(
  (Ref ref) => true,
);
