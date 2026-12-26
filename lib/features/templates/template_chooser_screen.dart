import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/widgets/app_text_field.dart';
import '../../data/database/app_database.dart';
import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'template_design_form.dart';
import '../../design_system/app_icons.dart';

/// S08 — Yeni not defteri oluşturma: ad, kapak, kâğıt, dil, yön ve 18 şablon.
class TemplateChooserScreen extends ConsumerStatefulWidget {
  const TemplateChooserScreen({super.key, this.folderId});

  final String? folderId;

  @override
  ConsumerState<TemplateChooserScreen> createState() =>
      _TemplateChooserScreenState();
}

class _TemplateChooserScreenState extends ConsumerState<TemplateChooserScreen> {
  final TextEditingController _titleController = TextEditingController();
  bool _initialized = false;
  bool _creating = false;
  String? _error;

  String _templateId = 'kareli';
  String _coverKey = 'plain_brown';
  String _paperColor = 'yellow';
  String _language = 'tr';
  String _orientation = 'portrait';

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_creating) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final DocumentRow doc = await ref
          .read(documentRepositoryProvider)
          .createNotebook(
            CreateNotebookInput(
              title: _titleController.text,
              folderId: widget.folderId,
              templateId: _templateId,
              coverKey: _coverKey,
              paperColor: _paperColor,
              orientation: _orientation,
              language: _language,
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop<DocumentRow>(doc);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error = uiText('Defter oluşturulamadı. Tekrar dene.');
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
    final bool canCreate = !loading && !failed && templates.isNotEmpty;

    return Scaffold(
      backgroundColor: p.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: AppModalSurface(
              title: uiText('Yeni not defteri'),
              subtitle: uiText(
                'Bir ad ver; kapak, kâğıt ve sayfa düzenini seç.',
              ),
              onClose: () {
                if (!_creating) Navigator.of(context).pop();
              },
              actions: <Widget>[
                AppButton(
                  label: uiText('İptal'),
                  variant: AppButtonVariant.secondary,
                  onPressed: _creating
                      ? null
                      : () => Navigator.of(context).pop(),
                ),
                AppButton(
                  label: uiText('Oluştur'),
                  icon: AppIcons.check,
                  loading: _creating,
                  onPressed: canCreate ? _create : null,
                ),
              ],
              child: failed
                  ? AppEmptyState(
                      icon: AppIcons.errorOutline,
                      title: uiText('Şablonlar yüklenemedi'),
                      message: uiText(
                        'Defter seçenekleri okunamadı. Tekrar deneyebilirsin.',
                      ),
                      actionLabel: uiText('Tekrar dene'),
                      onAction: () {
                        ref.invalidate(settingsProvider);
                        ref.invalidate(templatesProvider);
                      },
                    )
                  : loading
                  ? const _ChooserSkeleton()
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
                      header: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          AppTextField(
                            key: const ValueKey<String>('notebook-title-field'),
                            label: uiText('Defter adı'),
                            hintText: uiText('İsimsiz Defter'),
                            controller: _titleController,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) {
                              if (!_creating && canCreate) _create();
                            },
                          ),
                          if (_error != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.md),
                            Semantics(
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
                          ],
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChooserSkeleton extends StatelessWidget {
  const _ChooserSkeleton();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    Widget bar(double height, {double? width}) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
    );
    return Semantics(
      label: uiText('Şablonlar yükleniyor'),
      liveRegion: true,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            bar(48),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                bar(40, width: 112),
                bar(40, width: 140),
                bar(40, width: 120),
                bar(40, width: 170),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            bar(128, width: AppLayout.templatePreviewWidth),
            const SizedBox(height: AppSpacing.md),
            bar(12, width: 180),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.md,
              children: List<Widget>.generate(
                5,
                (int index) => bar(128, width: AppLayout.templatePreviewWidth),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
