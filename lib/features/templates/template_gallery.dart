import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../data/database/app_database.dart';
import '../../design_system/app_tokens.dart';
import '../editor/paper_painter.dart';
import 'template_options.dart';
import '../../design_system/app_icons.dart';

/// Küçük kâğıt önizlemesi (şablon galerisi ve sayfa önizlemeleri).
class PaperPreview extends StatelessWidget {
  const PaperPreview({
    super.key,
    required this.paperStyle,
    required this.paperColor,
    required this.lineColor,
    this.width = AppLayout.templatePreviewWidth,
    this.height = AppLayout.templatePreviewHeight,
    this.selected = false,
    this.borderRadius = AppRadii.sm,
  });

  final String paperStyle;
  final Color paperColor;
  final Color lineColor;
  final double width;
  final double height;
  final bool selected;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: selected ? p.accent : p.border,
          width: selected ? 2 : 1,
        ),
        boxShadow: context.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: CustomPaint(
          painter: PaperPainter(
            paperStyle: paperStyle,
            paperColor: paperColor,
            lineColor: lineColor,
          ),
        ),
      ),
    );
  }
}

/// Kategorilere ayrılmış, açılıp kapanabilen 18 şablonluk galeri (S08).
class TemplateGallery extends StatefulWidget {
  const TemplateGallery({
    super.key,
    required this.templates,
    required this.selectedTemplateId,
    required this.onSelected,
    required this.paperColor,
    required this.lineColor,
  });

  final List<TemplateRow> templates;
  final String selectedTemplateId;
  final ValueChanged<TemplateRow> onSelected;
  final Color paperColor;
  final Color lineColor;

  @override
  State<TemplateGallery> createState() => _TemplateGalleryState();
}

class _TemplateGalleryState extends State<TemplateGallery> {
  late final Set<String> _expanded = <String>{...templateCategoryOrder};

  void _toggle(String category) {
    setState(() {
      if (!_expanded.add(category)) _expanded.remove(category);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Map<String, List<TemplateRow>> grouped =
        groupTemplatesByCategory<TemplateRow>(
          widget.templates,
          (TemplateRow t) => t.category,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final String category in templateCategoryOrder)
          if ((grouped[category] ?? const <TemplateRow>[]).isNotEmpty)
            _GallerySection(
              category: category,
              expanded: _expanded.contains(category),
              onToggle: () => _toggle(category),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.md,
                children: <Widget>[
                  for (final TemplateRow template
                      in grouped[category] ?? const <TemplateRow>[])
                    _TemplateTile(
                      template: template,
                      selected: template.id == widget.selectedTemplateId,
                      paperColor: widget.paperColor,
                      lineColor: widget.lineColor,
                      onTap: () => widget.onSelected(template),
                    ),
                ],
              ),
            ),
        if (grouped.values.every((List<TemplateRow> list) => list.isEmpty))
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              uiText('Şablon bulunamadı.'),
              textAlign: TextAlign.center,
              style: AppTypography.sm.copyWith(color: p.textMuted),
            ),
          ),
      ],
    );
  }
}

class _GallerySection extends StatelessWidget {
  const _GallerySection({
    required this.category,
    required this.expanded,
    required this.onToggle,
    required this.child,
  });

  final String category;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String label = templateCategoryLabel(category);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            button: true,
            expanded: expanded,
            label: (isEnglish ? '$label section' : '$label bölümü'),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                focusColor: p.focus.withValues(alpha: 0.2),
                hoverColor: p.text.withValues(
                  alpha: context.isDark ? 0.08 : 0.04,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    children: <Widget>[
                      AppIcon(
                        expanded ? AppIcons.caretDown : AppIcons.chevronRight,
                        size: 24,
                        color: p.text,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Expanded(
                        child: Text(
                          label,
                          style: AppTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: p.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (expanded) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            child,
          ],
        ],
      ),
    );
  }
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({
    required this.template,
    required this.selected,
    required this.paperColor,
    required this.lineColor,
    required this.onTap,
  });

  final TemplateRow template;
  final bool selected;
  final Color paperColor;
  final Color lineColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String name = templateDisplayName(template.name);
    return SizedBox(
      width: AppLayout.templateTileWidth,
      child: Semantics(
        button: true,
        selected: selected,
        label: '$name, ${paperStyleLabel(template.paperStyle)}',
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey<String>('template-tile-${template.id}'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.md),
            focusColor: p.focus.withValues(alpha: 0.2),
            hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxs,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Stack(
                      children: [
                        PaperPreview(
                          paperStyle: template.paperStyle,
                          paperColor: paperColor,
                          lineColor: lineColor,
                          selected: selected,
                        ),
                        if (selected)
                          Positioned(
                            top: AppSpacing.xxs,
                            right: AppSpacing.xxs,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: p.accent,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: AppIcon(
                                  AppIcons.check,
                                  size: 16,
                                  color: p.onAccent,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTypography.xs.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: selected ? p.accent : p.textMuted,
                      ),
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
}
