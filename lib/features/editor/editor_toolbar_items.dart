import 'package:x_notebook/core/ui_text.dart';

import 'dart:convert';

import 'editor_state.dart';
import '../../design_system/icons/app_icons.dart';

/// Araç çubuğu öğesi tanımı (S10 / S25 / S26 "Araç çubuğunu özelleştirme").
class EditorToolbarItemDef {
  const EditorToolbarItemDef({
    required this.key,
    required this._label,
    required this.icon,
    this.tool,
    this.hasOptions = false,
    this.implemented = false,
  });

  final String key;
  final String _label;
  String get label => uiText(_label);
  final AppIconId icon;

  /// Düğmenin seçtiği editör aracı; `null` ise araç değil menü/satırdır.
  final EditorTool? tool;

  /// Sağdaki küçük okla açılan seçenek popover'ı var mı?
  final bool hasOptions;

  /// Bu adımda gerçekten çalışan araçlar. M4 nesne araçları henüz yer tutar.
  final bool implemented;
}

const List<EditorToolbarItemDef> editorToolbarCatalog = <EditorToolbarItemDef>[
  EditorToolbarItemDef(
    key: 'lasso',
    label: 'Lasso',
    icon: AppIconId.lasso,
    tool: EditorTool.lasso,
    hasOptions: true,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'pen',
    label: 'Kalem',
    icon: AppIconId.pen,
    tool: EditorTool.pen,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'pencil',
    label: 'Kurşun kalem',
    icon: AppIconId.pencil,
    tool: EditorTool.pencil,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'eraser',
    label: 'Silgi',
    icon: AppIconId.eraser,
    tool: EditorTool.eraser,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'highlighter',
    label: 'Fosforlu',
    icon: AppIconId.highlighter,
    tool: EditorTool.highlighter,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'text',
    label: 'Metin',
    icon: AppIconId.text,
    tool: EditorTool.text,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'elements',
    label: 'Çıkartmalar',
    icon: AppIconId.sticker,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'image',
    label: 'Resim',
    icon: AppIconId.image,
    hasOptions: true,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'shapes',
    label: 'Şekiller',
    icon: AppIconId.shapes,
    tool: EditorTool.shape,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'sticky',
    label: 'Yapışkan notlar',
    icon: AppIconId.stickyNote,
    tool: EditorTool.sticky,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'ruler',
    label: 'Cetvel',
    icon: AppIconId.ruler,
    tool: EditorTool.ruler,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'laser',
    label: 'Lazer işaretçi',
    icon: AppIconId.laser,
    tool: EditorTool.laser,
    hasOptions: true,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'tape',
    label: 'Bant',
    icon: AppIconId.tape,
    tool: EditorTool.tape,
    implemented: true,
  ),
  EditorToolbarItemDef(
    key: 'extras',
    label: 'Ekstralar',
    icon: AppIconId.mic,
    hasOptions: true,
    implemented: true,
  ),
];

/// Şema varsayılanı: `app_settings.toolbar_items` ile aynı sıra.
const List<String> defaultToolbarItemKeys = <String>[
  'lasso',
  'pen',
  'pencil',
  'eraser',
  'highlighter',
  'text',
  'elements',
  'image',
  'shapes',
  'sticky',
  'ruler',
  'laser',
  'tape',
  'extras',
];

EditorToolbarItemDef? toolbarItemDef(String key) {
  for (final EditorToolbarItemDef item in editorToolbarCatalog) {
    if (item.key == key) return item;
  }
  return null;
}

EditorTool? editorToolForToolbarKey(String key) => toolbarItemDef(key)?.tool;

/// `toolbar_items` JSON'unu bilinen anahtarların sıralı listesine çevirir.
List<String> parseToolbarItems(String? json) {
  if (json == null || json.trim().isEmpty) {
    return List<String>.of(defaultToolbarItemKeys);
  }
  try {
    final Object? decoded = jsonDecode(json);
    if (decoded is! List) return List<String>.of(defaultToolbarItemKeys);
    final List<String> keys = <String>[];
    for (final Object? entry in decoded) {
      if (entry is! String) continue;
      final String key = entry;
      if (toolbarItemDef(key) != null && !keys.contains(key)) keys.add(key);
    }
    // Bring the former rail-only pencil into the original default layout.
    // Keep explicitly customized layouts intact.
    if (keys.join(',') ==
        defaultToolbarItemKeys.where((e) => e != 'pencil').join(',')) {
      return List.of(defaultToolbarItemKeys);
    }
    return keys;
  } catch (_) {
    return List<String>.of(defaultToolbarItemKeys);
  }
}
