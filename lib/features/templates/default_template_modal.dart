import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/settings_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'template_design_form.dart';
import '../../design_system/app_icons.dart';

/// S08 (varsayılan mod) — S19'dan açılan "Varsayılan defter şablonu" modalı.
///
/// Kaydet, `app_settings.default_*` alanlarını günceller; mevcut belgeler
/// etkilenmez.
Future<AppSettingsRow?> showDefaultTemplateModal(BuildContext context) {
  return showAppModal<AppSettingsRow>(
    context,
    builder: (BuildContext modalContext) => const _DefaultTemplateModal(),
  );
}

class _DefaultTemplateModal extends ConsumerStatefulWidget {
  const _DefaultTemplateModal();

  @override
  ConsumerState<_DefaultTemplateModal> createState() =>
      _DefaultTemplateModalState();
}

class _DefaultTemplateModalState extends ConsumerState<_DefaultTemplateModal> {
  bool _initialized = false;
  bool _saving = false;
  String? _error;

  String _templateId = 'kareli';
  String _coverKey = 'plain_brown';
  String _paperColor = 'yellow';
  String _language = 'tr';
  String _orientation = 'portrait';

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final AppSettingsRow updated = await ref
          .read(settingsRepositoryProvider)
          .updateDefaults(
            AppSettingsPatch(
              defaultTemplateId: _templateId,
              defaultCoverKey: _coverKey,
              defaultPaperColor: _paperColor,
              defaultLanguage: _language,
              defaultOrientation: _orientation,
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = uiText('Varsayılan şablon kaydedilemedi. Tekrar dene.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AsyncValue<AppSettingsRow> settingsAsync = ref.watch(
      settingsProvider,
    );
    final AsyncValue<List<TemplateRow>> templatesAsync = ref.watch(
      templatesProvider,
    );
    final bool failed = settingsAsync.hasError || templatesAsync.hasError;
    final AppSettingsRow? settings = settingsAsync.valueOrNull;
    final List<TemplateRow>? templates = templatesAsync.valueOrNull;
    final bool loading = settings == null || templates == null;

    if (!loading && !_initialized) {
      _initialized = true;
      _templateId = settings.defaultTemplateId ?? 'kareli';
      if (!templates.any((TemplateRow t) => t.id == _templateId) &&
          templates.isNotEmpty) {
        _templateId = templates.first.id;
      }
      _coverKey = settings.defaultCoverKey;
      _paperColor = settings.defaultPaperColor;
      _language = settings.defaultLanguage;
      _orientation = settings.defaultOrientation;
    }
    final bool canSave = !loading && !failed && templates.isNotEmpty;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.modalMaxWidth),
        child: AppModalSurface(
          title: uiText('Varsayılan defter şablonu'),
          subtitle: uiText(
            'Yeni not defterleri bu kapak, kâğıt ve düzenle başlar.',
          ),
          onClose: () {
            if (!_saving) Navigator.of(context).pop();
          },
          actions: <Widget>[
            AppButton(
              label: uiText('İptal'),
              variant: AppButtonVariant.secondary,
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
            ),
            AppButton(
              label: uiText('Kaydet'),
              icon: AppIcons.check,
              loading: _saving,
              onPressed: canSave ? _save : null,
            ),
          ],
          child: failed
              ? AppEmptyState(
                  icon: AppIcons.errorOutline,
                  title: uiText('Şablonlar yüklenemedi'),
                  message: uiText('Varsayılan defter seçenekleri okunamadı.'),
                  actionLabel: uiText('Tekrar dene'),
                  onAction: () {
                    ref.invalidate(settingsProvider);
                    ref.invalidate(templatesProvider);
                  },
                )
              : loading
              ? const _DefaultSkeleton()
              : TemplateDesignForm(
                  templates: templates,
                  templateId: _templateId,
                  coverKey: _coverKey,
                  paperColorKey: _paperColor,
                  language: _language,
                  orientation: _orientation,
                  onTemplateChanged: (TemplateRow template) =>
                      setState(() => _templateId = template.id),
                  onCoverChanged: (String value) =>
                      setState(() => _coverKey = value),
                  onPaperColorChanged: (String value) =>
                      setState(() => _paperColor = value),
                  onLanguageChanged: (String value) =>
                      setState(() => _language = value),
                  onOrientationChanged: (String value) =>
                      setState(() => _orientation = value),
                  header: _error == null
                      ? null
                      : Semantics(
                          liveRegion: true,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              AppIcon(
                                AppIcons.errorOutline,
                                size: 18,
                                color: p.danger,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: AppTypography.sm.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: p.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
        ),
      ),
    );
  }
}

class _DefaultSkeleton extends StatelessWidget {
  const _DefaultSkeleton();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    Widget block(double height, {double? width}) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
    );
    return Semantics(
      label: uiText('Varsayılan şablon yükleniyor'),
      liveRegion: true,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                block(40, width: 112),
                block(40, width: 140),
                block(40, width: 120),
                block(40, width: 170),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            block(128, width: AppLayout.templatePreviewWidth),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.md,
              children: List<Widget>.generate(
                5,
                (int index) =>
                    block(128, width: AppLayout.templatePreviewWidth),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
