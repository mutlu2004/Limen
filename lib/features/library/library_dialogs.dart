import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../app/widgets/app_text_field.dart';
import '../../data/database/app_database.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'folder_cover.dart';
import '../../design_system/app_icons.dart';

/// Klasör oluşturma formunun sonucu.
class FolderDraft {
  const FolderDraft({required this.name, this.colorKey});
  final String name;
  final String? colorKey;
}

/// Taşıma hedefi seçimi (`folderId == null` = kitaplık kökü).
class MoveSelection {
  const MoveSelection(this.folderId);
  final String? folderId;
}

void showLibrarySnack(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final AppPalette p = context.palette;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppTypography.sm.copyWith(
            color: p.surfaceRaised,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: error ? p.danger : p.text,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        margin: const EdgeInsets.all(AppSpacing.lg),
      ),
    );
}

Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  String? subtitle,
  required String label,
  String initialValue = '',
  String hintText = '',
  String confirmLabel = 'Kaydet',
  String cancelLabel = 'Vazgeç',
}) {
  return showAppModal<String>(
    context,
    builder: (BuildContext modalContext) => _TextInputDialog(
      title: title,
      subtitle: subtitle,
      label: label,
      initialValue: initialValue,
      hintText: hintText,
      confirmLabel: uiText(confirmLabel),
      cancelLabel: uiText(cancelLabel),
    ),
  );
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.subtitle,
    required this.label,
    required this.initialValue,
    required this.hintText,
    required this.confirmLabel,
    required this.cancelLabel,
  });

  final String title;
  final String? subtitle;
  final String label;
  final String initialValue;
  final String hintText;
  final String confirmLabel;
  final String cancelLabel;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final String value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = uiText('Bu alan boş bırakılamaz.'));
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: AppModalSurface(
          title: widget.title,
          subtitle: widget.subtitle,
          onClose: () => Navigator.of(context).pop(),
          actions: <Widget>[
            AppButton(
              label: widget.cancelLabel,
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(
              label: widget.confirmLabel,
              icon: AppIcons.check,
              onPressed: _submit,
            ),
          ],
          child: AppTextField(
            key: const ValueKey<String>('library-text-input'),
            label: widget.label,
            hintText: widget.hintText,
            controller: _controller,
            autofocus: true,
            errorText: _error,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
        ),
      ),
    );
  }
}

Future<FolderDraft?> showFolderFormDialog(
  BuildContext context, {
  String title = 'Yeni klasör',
  String subtitle = 'Klasöre bir ad ve isteğe bağlı bir renk seç.',
  String initialName = '',
  String? initialColorKey,
  String confirmLabel = 'Oluştur',
}) {
  return showAppModal<FolderDraft>(
    context,
    builder: (BuildContext modalContext) => _FolderFormDialog(
      title: uiText(title),
      subtitle: uiText(subtitle),
      initialName: initialName,
      initialColorKey: initialColorKey,
      confirmLabel: uiText(confirmLabel),
    ),
  );
}

class _FolderFormDialog extends StatefulWidget {
  const _FolderFormDialog({
    required this.title,
    required this.subtitle,
    required this.initialName,
    required this.initialColorKey,
    required this.confirmLabel,
  });

  final String title;
  final String subtitle;
  final String initialName;
  final String? initialColorKey;
  final String confirmLabel;

  @override
  State<_FolderFormDialog> createState() => _FolderFormDialogState();
}

class _FolderFormDialogState extends State<_FolderFormDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  late String? _colorKey = widget.initialColorKey;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final String value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = uiText('Klasör adı boş olamaz.'));
      return;
    }
    Navigator.of(context).pop(FolderDraft(name: value, colorKey: _colorKey));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return LayoutBuilder(
      builder: (context, bounds) {
        final compact = bounds.maxHeight < 440;
        final form = ConstrainedBox(
          constraints: BoxConstraints(maxWidth: compact ? 650 : 460),
          child: AppModalSurface(
            title: widget.title,
            subtitle: compact ? null : widget.subtitle,
            onClose: () => Navigator.of(context).pop(),
            actions: <Widget>[
              AppButton(
                label: uiText('Vazgeç'),
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
              AppButton(
                label: widget.confirmLabel,
                icon: AppIcons.check,
                onPressed: _submit,
              ),
            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AppTextField(
                  key: const ValueKey<String>('folder-name-input'),
                  label: uiText('Klasör adı'),
                  hintText: uiText('Örn. Fizik'),
                  controller: _controller,
                  autofocus: true,
                  errorText: _error,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _submit(),
                ),
                SizedBox(height: compact ? AppSpacing.xs : AppSpacing.lg),
                if (!compact)
                  Text(
                    uiText('Kapak rengi'),
                    style: AppTypography.sm.copyWith(
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: folderColorOptions
                      .map((FolderColorOption option) {
                        final bool selected = _colorKey == option.key;
                        final Color swatch = folderColorForKey(
                          context,
                          option.key,
                        );
                        return Semantics(
                          button: true,
                          selected: selected,
                          label: (isEnglish
                              ? '${option.label} cover'
                              : '${option.label} kapak'),
                          child: Tooltip(
                            message: option.label,
                            child: InkWell(
                              key: ValueKey<String>(
                                'folder-color-${option.key}',
                              ),
                              onTap: () =>
                                  setState(() => _colorKey = option.key),
                              customBorder: const CircleBorder(),
                              focusColor: p.focus.withValues(alpha: 0.24),
                              child: Container(
                                width: AppLayout.touchTarget,
                                height: AppLayout.touchTarget,
                                alignment: Alignment.center,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: swatch,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected ? p.text : p.border,
                                      width: selected ? 2 : 1,
                                    ),
                                  ),
                                  child: selected
                                      ? AppIcon(
                                          AppIcons.check,
                                          size: 18,
                                          color: p.bg,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        );
                      })
                      .toList(growable: false),
                ),
              ],
            ),
          ),
        );
        return Center(
          child: compact ? SingleChildScrollView(child: form) : form,
        );
      },
    );
  }
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Vazgeç',
  bool danger = true,
}) async {
  final bool? result = await showAppModal<bool>(
    context,
    builder: (BuildContext modalContext) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AppModalSurface(
            title: title,
            onClose: () => Navigator.of(modalContext).pop(false),
            actions: <Widget>[
              AppButton(
                label: uiText(cancelLabel),
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(modalContext).pop(false),
              ),
              AppButton(
                label: confirmLabel,
                variant: danger
                    ? AppButtonVariant.danger
                    : AppButtonVariant.primary,
                onPressed: () => Navigator.of(modalContext).pop(true),
              ),
            ],
            child: Text(
              message,
              style: AppTypography.sm.copyWith(
                fontWeight: FontWeight.w400,
                color: modalContext.palette.text,
              ),
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}

List<(FolderRow, int)> _flattenFolders(
  List<FolderRow> folders, {
  required Set<String> excludedIds,
}) {
  final Map<String?, List<FolderRow>> byParent = <String?, List<FolderRow>>{};
  for (final FolderRow folder in folders) {
    byParent.putIfAbsent(folder.parentId, () => <FolderRow>[]).add(folder);
  }
  for (final List<FolderRow> list in byParent.values) {
    list.sort((FolderRow a, FolderRow b) {
      final int c = a.nameFolded.compareTo(b.nameFolded);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  }

  final List<(FolderRow, int)> flattened = <(FolderRow, int)>[];
  final Set<String?> visited = <String?>{};

  void visit(String? parentId, int depth) {
    if (!visited.add(parentId)) return;
    for (final FolderRow folder in byParent[parentId] ?? const <FolderRow>[]) {
      if (excludedIds.contains(folder.id)) continue;
      flattened.add((folder, depth));
      visit(folder.id, depth + 1);
    }
  }

  visit(null, 0);
  return flattened;
}

Future<MoveSelection?> showMoveTargetPicker(
  BuildContext context, {
  required String title,
  required List<FolderRow> folders,
  String? currentFolderId,
  Set<String> excludedIds = const <String>{},
  String? subtitle,
}) {
  final List<(FolderRow, int)> entries = _flattenFolders(
    folders,
    excludedIds: excludedIds,
  );

  return showAppModal<MoveSelection>(
    context,
    builder: (BuildContext modalContext) {
      final AppPalette p = modalContext.palette;
      Widget row({
        required Key key,
        required String label,
        required IconData icon,
        Color? iconColor,
        int depth = 0,
        required bool selected,
        required VoidCallback onTap,
      }) {
        return Padding(
          padding: EdgeInsets.only(left: depth * AppSpacing.md),
          child: Semantics(
            button: true,
            selected: selected,
            label: label,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.md),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: key,
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppRadii.md),
                focusColor: p.focus.withValues(alpha: 0.20),
                hoverColor: p.text.withValues(
                  alpha: modalContext.isDark ? 0.08 : 0.04,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppLayout.touchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: <Widget>[
                        AppIcon(
                          icon,
                          size: 20,
                          color: iconColor ?? p.textMuted,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sm.copyWith(
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: selected ? p.accent : p.text,
                            ),
                          ),
                        ),
                        if (selected)
                          AppIcon(
                            AppIcons.checkCircle,
                            size: 20,
                            color: p.accent,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AppModalSurface(
            title: title,
            subtitle: subtitle ?? uiText('Belgenin taşınacağı klasörü seç.'),
            onClose: () => Navigator.of(modalContext).pop(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                row(
                  key: const ValueKey<String>('move-target-root'),
                  label: uiText('Kitaplık (kök)'),
                  icon: AppIcons.home,
                  selected: currentFolderId == null,
                  onTap: () =>
                      Navigator.of(modalContext).pop(const MoveSelection(null)),
                ),
                if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      uiText('Henüz taşınabilecek başka bir klasör yok.'),
                      style: AppTypography.sm.copyWith(
                        fontWeight: FontWeight.w400,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                for (final (FolderRow folder, int depth) in entries)
                  row(
                    key: ValueKey<String>('move-target-${folder.id}'),
                    label: folder.name,
                    icon: AppIcons.folder,
                    iconColor: folderColorForKey(modalContext, folder.colorKey),
                    depth: depth + 1,
                    selected: currentFolderId == folder.id,
                    onTap: () =>
                        Navigator.of(modalContext)
                            .pop(MoveSelection(folder.id)),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
