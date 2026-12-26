import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/database/app_database.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'template_gallery.dart';
import '../../design_system/app_icons.dart';

/// S23 "Daha Fazla Şablon..." ve S25 "Şablonu değiştir" için şablon seçici.
Future<TemplateRow?> showTemplatePickerModal(
  BuildContext context, {
  String title = 'Şablon seç',
  String subtitle = 'Sayfanın arka planında kullanılacak düzeni seç.',
  String? selectedTemplateId,
}) {
  return showAppModal<TemplateRow>(
    context,
    builder: (BuildContext modalContext) => _TemplatePickerModal(
      title: uiText(title),
      subtitle: uiText(subtitle),
      selectedTemplateId: selectedTemplateId,
    ),
  );
}

class _TemplatePickerModal extends ConsumerStatefulWidget {
  const _TemplatePickerModal({
    required this.title,
    required this.subtitle,
    required this.selectedTemplateId,
  });

  final String title;
  final String subtitle;
  final String? selectedTemplateId;

  @override
  ConsumerState<_TemplatePickerModal> createState() =>
      _TemplatePickerModalState();
}

class _TemplatePickerModalState extends ConsumerState<_TemplatePickerModal> {
  String? _selectedId;
  List<TemplateRow> _templates = const <TemplateRow>[];

  @override
  void initState() {
    super.initState();
    _selectedId = widget.selectedTemplateId;
  }

  TemplateRow? get _selected {
    for (final TemplateRow template in _templates) {
      if (template.id == _selectedId) return template;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AsyncValue<List<TemplateRow>> asyncTemplates = ref.watch(
      templatesProvider,
    );
    final List<TemplateRow>? templates = asyncTemplates.valueOrNull;
    if (templates != null) {
      _templates = templates;
      if (_selectedId == null && templates.isNotEmpty) {
        _selectedId = templates.first.id;
      }
    }
    final bool ready =
        templates != null && templates.isNotEmpty && _selected != null;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: AppModalSurface(
          title: widget.title,
          subtitle: widget.subtitle,
          onClose: () => Navigator.of(context).pop(),
          actions: <Widget>[
            AppButton(
              label: uiText('Vazgeç'),
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(
              label: uiText('Seç'),
              icon: AppIcons.check,
              onPressed: ready
                  ? () => Navigator.of(context).pop(_selected)
                  : null,
            ),
          ],
          child: asyncTemplates.hasError
              ? AppEmptyState(
                  icon: AppIcons.errorOutline,
                  title: uiText('Şablonlar yüklenemedi'),
                  message: uiText('Şablon listesi okunamadı.'),
                  actionLabel: uiText('Tekrar dene'),
                  onAction: () => ref.invalidate(templatesProvider),
                )
              : templates == null
              ? Semantics(
                  label: uiText('Şablonlar yükleniyor'),
                  liveRegion: true,
                  child: ExcludeSemantics(
                    child: Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.md,
                      children: List<Widget>.generate(
                        6,
                        (int index) => Container(
                          width: AppLayout.templatePreviewWidth,
                          height: AppLayout.templatePreviewHeight,
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : templates.isEmpty
              ? AppEmptyState(
                  icon: AppIcons.layersClear,
                  title: uiText('Şablon yok'),
                  message: uiText(
                    'Kullanılabilir bir sayfa şablonu bulunamadı.',
                  ),
                )
              : TemplateGallery(
                  templates: templates,
                  selectedTemplateId: _selectedId ?? '',
                  onSelected: (TemplateRow template) =>
                      setState(() => _selectedId = template.id),
                  paperColor: p.paper,
                  lineColor: p.paperLine,
                ),
        ),
      ),
    );
  }
}
