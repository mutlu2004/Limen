import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/widgets/app_feedback.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/settings_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'editor_toolbar_items.dart';
import '../../design_system/app_icons.dart' as legacy;
import '../../design_system/icons/app_icons.dart';

/// Araç çubuğu özelleştirme giriş noktası (S25 / S26 / ileride S27).
///
/// Görünen araçları seçip sıralamayı sağlar ve `app_settings.toolbar_items`
/// alanına yazar. Gerçek araç davranışları M3–M4'te tamamlanır.
Future<void> openToolbarCustomization(
  BuildContext context,
  WidgetRef ref,
) async {
  final AppSettingsRow settings;
  try {
    settings = await ref.read(settingsRepositoryProvider).get();
  } catch (_) {
    if (context.mounted) {
      showAppSnack(
        context,
        uiText('Araç çubuğu ayarları okunamadı.'),
        error: true,
      );
    }
    return;
  }
  if (!context.mounted) return;
  final List<String>? saved = await showAppModal<List<String>>(
    context,
    builder: (BuildContext modalContext) => _ToolbarCustomizationDialog(
      initialVisible: parseToolbarItems(settings.toolbarItems),
    ),
  );
  if (saved == null || !context.mounted) return;
  try {
    await ref
        .read(settingsRepositoryProvider)
        .update(AppSettingsPatch(toolbarItems: saved));
    if (context.mounted) {
      showAppSnack(context, uiText('Araç çubuğu güncellendi.'));
    }
  } catch (_) {
    if (context.mounted) {
      showAppSnack(
        context,
        uiText('Araç çubuğu kaydedilemedi. Tekrar dene.'),
        error: true,
      );
    }
  }
}

class _ToolbarCustomizationDialog extends StatefulWidget {
  const _ToolbarCustomizationDialog({required this.initialVisible});

  final List<String> initialVisible;

  @override
  State<_ToolbarCustomizationDialog> createState() =>
      _ToolbarCustomizationDialogState();
}

class _ToolbarCustomizationDialogState
    extends State<_ToolbarCustomizationDialog> {
  late final List<String> _order;
  late final Set<String> _enabled;

  @override
  void initState() {
    super.initState();
    _enabled = widget.initialVisible.toSet();
    _order = <String>[
      ...widget.initialVisible,
      ...defaultToolbarItemKeys.where(
        (String key) => !widget.initialVisible.contains(key),
      ),
    ];
  }

  void _move(int index, int delta) {
    final int target = index + delta;
    if (target < 0 || target >= _order.length) return;
    setState(() {
      final String key = _order.removeAt(index);
      _order.insert(target, key);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<String> result = _order
        .where((String key) => _enabled.contains(key))
        .toList(growable: false);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: AppModalSurface(
          title: uiText('Araç çubuğunu özelleştir'),
          subtitle: uiText(
            'Görünmesini istediğin araçları seç, sırasını değiştir.',
          ),
          onClose: () => Navigator.of(context).pop(),
          actions: <Widget>[
            AppButton(
              label: uiText('Vazgeç'),
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(
              label: uiText('Kaydet'),
              icon: legacy.AppIcons.check,
              onPressed: () => Navigator.of(context).pop(result),
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < _order.length; i++) ...<Widget>[
                _ToolRow(
                  key: ValueKey<String>('toolbar-customize-row-${_order[i]}'),
                  def: toolbarItemDef(_order[i])!,
                  enabled: _enabled.contains(_order[i]),
                  canMoveUp: i > 0,
                  canMoveDown: i < _order.length - 1,
                  onToggle: (bool value) => setState(() {
                    if (value) {
                      _enabled.add(_order[i]);
                    } else {
                      _enabled.remove(_order[i]);
                    }
                  }),
                  onMoveUp: () => _move(i, -1),
                  onMoveDown: () => _move(i, 1),
                ),
                if (i < _order.length - 1) Divider(height: 1, color: p.border),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({
    super.key,
    required this.def,
    required this.enabled,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onToggle,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final EditorToolbarItemDef def;
  final bool enabled;
  final bool canMoveUp;
  final bool canMoveDown;
  final ValueChanged<bool> onToggle;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        AppIcon(
          def.icon,
          size: 20,
          color: enabled ? p.text : p.textMuted,
          active: enabled,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: AppToggleRow(
            title: def.label,
            value: enabled,
            onChanged: onToggle,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AppIconButton(
              icon: legacy.AppIcons.chevronUp,
              tooltip: (isEnglish
                  ? 'Move ${def.label} up'
                  : '${def.label} yukarı taşı'),
              onPressed: canMoveUp ? onMoveUp : null,
            ),
            AppIconButton(
              icon: legacy.AppIcons.chevronDown,
              tooltip: (isEnglish
                  ? 'Move ${def.label} down'
                  : '${def.label} aşağı taşı'),
              onPressed: canMoveDown ? onMoveDown : null,
            ),
          ],
        ),
      ],
    );
  }
}
