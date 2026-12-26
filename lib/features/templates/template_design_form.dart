import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../app/widgets/app_popover.dart';
import '../../data/database/app_database.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/palette_keys.dart';
import '../../design_system/primitives.dart';
import 'template_gallery.dart';
import '../../design_system/app_icons.dart';

/// S08 — Hem yeni defter oluşturma hem varsayılan şablon düzenleme formunun
/// ortak gövdesi: kapak/kâğıt önizlemesi, seçim kontrolleri ve 18 şablon galerisi.
class TemplateDesignForm extends StatelessWidget {
  const TemplateDesignForm({
    super.key,
    required this.templates,
    required this.templateId,
    required this.coverKey,
    required this.paperColorKey,
    required this.language,
    required this.orientation,
    required this.onTemplateChanged,
    required this.onCoverChanged,
    required this.onPaperColorChanged,
    required this.onLanguageChanged,
    required this.onOrientationChanged,
    this.header,
  });

  final List<TemplateRow> templates;
  final String templateId;
  final String coverKey;
  final String paperColorKey;
  final String language;
  final String orientation;
  final ValueChanged<TemplateRow> onTemplateChanged;
  final ValueChanged<String> onCoverChanged;
  final ValueChanged<String> onPaperColorChanged;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<String> onOrientationChanged;
  final Widget? header;

  TemplateRow? get _selectedTemplate {
    for (final TemplateRow template in templates) {
      if (template.id == templateId) return template;
    }
    return templates.isEmpty ? null : templates.first;
  }

  @override
  Widget build(BuildContext context) {
    final TemplateRow? template = _selectedTemplate;
    if (template == null) return const SizedBox.shrink();
    final Color paperColor = paperColorForKey(context, paperColorKey);
    final Color lineColor = paperLineColorForKey(context, paperColorKey);

    final Widget previews = _PreviewColumn(
      template: template,
      coverKey: coverKey,
      paperColor: paperColor,
      lineColor: lineColor,
    );

    final Widget controls = Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        _ChoiceButton<String>(
          key: const ValueKey<String>('template-cover-choice'),
          icon: AppIcons.book,
          semanticLabel: (isEnglish
              ? 'Cover: ${coverLabelForKey(coverKey)}'
              : 'Kapak: ${coverLabelForKey(coverKey)}'),
          value: coverKey,
          options: <_ChoiceOption<String>>[
            for (final CoverChoice choice in coverChoices)
              _ChoiceOption<String>(choice.key, choice.label),
          ],
          onChanged: onCoverChanged,
        ),
        _ChoiceButton<String>(
          key: const ValueKey<String>('template-paper-choice'),
          icon: AppIcons.description,
          semanticLabel: (isEnglish
              ? 'Paper color: ${paperColorLabelForKey(paperColorKey)}'
              : 'Kâğıt rengi: ${paperColorLabelForKey(paperColorKey)}'),
          value: paperColorKey,
          options: <_ChoiceOption<String>>[
            for (final PaperColorChoice choice in paperColorChoices)
              _ChoiceOption<String>(choice.key, choice.label),
          ],
          onChanged: onPaperColorChanged,
        ),
        _ChoiceButton<String>(
          key: const ValueKey<String>('template-language-choice'),
          icon: AppIcons.translate,
          semanticLabel: (isEnglish
              ? 'Template language: ${templateLanguageLabel(language)}'
              : 'Şablon dili: ${templateLanguageLabel(language)}'),
          value: language,
          options: <_ChoiceOption<String>>[
            for (final MapEntry<String, String> entry
                in templateLanguageLabels.entries)
              _ChoiceOption<String>(entry.key, entry.value),
          ],
          onChanged: onLanguageChanged,
        ),
        Semantics(
          label: (isEnglish
              ? 'Page orientation: ${orientationLabel(orientation)}'
              : 'Sayfa yönü: ${orientationLabel(orientation)}'),
          container: true,
          child: AppSegmentedControl<String>(
            semanticLabel: uiText('Sayfa yönü'),
            expanded: false,
            segments: <AppSegment<String>>[
              AppSegment<String>(
                value: 'portrait',
                label: orientationLabels['portrait']!,
                icon: AppIcons.portrait,
              ),
              AppSegment<String>(
                value: 'landscape',
                label: orientationLabels['landscape']!,
                icon: AppIcons.landscape,
              ),
            ],
            selected: orientation,
            onChanged: onOrientationChanged,
          ),
        ),
      ],
    );

    final Widget fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (header != null) ...<Widget>[
          header!,
          const SizedBox(height: AppSpacing.md),
        ],
        controls,
        const SizedBox(height: AppSpacing.lg),
        TemplateGallery(
          templates: templates,
          selectedTemplateId: template.id,
          onSelected: onTemplateChanged,
          paperColor: paperColor,
          lineColor: lineColor,
        ),
      ],
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 720;
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              previews,
              const SizedBox(width: AppSpacing.xxl),
              Expanded(child: fields),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Center(child: previews),
            const SizedBox(height: AppSpacing.xl),
            fields,
          ],
        );
      },
    );
  }
}

class _PreviewColumn extends StatelessWidget {
  const _PreviewColumn({
    required this.template,
    required this.coverKey,
    required this.paperColor,
    required this.lineColor,
  });

  final TemplateRow template;
  final String coverKey;
  final Color paperColor;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Widget cover = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            uiText('Kapak'),
            style: AppTypography.sm.copyWith(
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ExcludeSemantics(
          child: AppCoverPreview(
            color: coverColorForKey(context, coverKey),
            width: AppLayout.templatePreviewWidth,
            height: AppLayout.templatePreviewHeight,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          coverLabelForKey(coverKey),
          style: AppTypography.xs.copyWith(color: p.textMuted),
        ),
      ],
    );

    final Widget paper = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            uiText('Kâğıt'),
            style: AppTypography.sm.copyWith(
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          image: true,
          label: (isEnglish
              ? '${uiText(template.name)} preview'
              : '${template.name} önizlemesi'),
          child: ExcludeSemantics(
            child: PaperPreview(
              paperStyle: template.paperStyle,
              paperColor: paperColor,
              lineColor: lineColor,
              selected: true,
              borderRadius: AppRadii.md,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          uiText(template.name),
          style: AppTypography.xs.copyWith(
            color: p.accent,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        cover,
        const SizedBox(width: AppSpacing.lg),
        paper,
      ],
    );
  }
}

class _ChoiceOption<T> {
  const _ChoiceOption(this.value, this.label);
  final T value;
  final String label;
}

class _ChoiceButton<T> extends StatefulWidget {
  const _ChoiceButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final IconData icon;
  final String semanticLabel;
  final T value;
  final List<_ChoiceOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  State<_ChoiceButton<T>> createState() => _ChoiceButtonState<T>();
}

class _ChoiceButtonState<T> extends State<_ChoiceButton<T>> {
  final GlobalKey _anchorKey = GlobalKey();

  String _labelFor(T value) {
    for (final _ChoiceOption<T> option in widget.options) {
      if (option.value == value) return option.label;
    }
    return '';
  }

  Future<void> _open() async {
    final BuildContext? anchor = _anchorKey.currentContext;
    if (anchor == null) return;
    T? picked;
    await showAppPopover(
      context,
      anchorContext: anchor,
      width: 240,
      builder: (BuildContext popContext, VoidCallback dismiss) {
        return AppPopoverSurface(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final _ChoiceOption<T> option in widget.options)
                AppMenuRow(
                  label: option.label,
                  selected: option.value == widget.value,
                  trailingIcon: option.value == widget.value
                      ? AppIcons.check
                      : null,
                  onTap: () {
                    picked = option.value;
                    dismiss();
                  },
                ),
            ],
          ),
        );
      },
    );
    if (picked != null && mounted) widget.onChanged(picked as T);
  }

  @override
  Widget build(BuildContext context) {
    return AppButton(
      key: _anchorKey,
      label: _labelFor(widget.value),
      icon: widget.icon,
      trailingIcon: AppIcons.expandMore,
      variant: AppButtonVariant.secondary,
      onPressed: _open,
      semanticLabel: widget.semanticLabel,
    );
  }
}
