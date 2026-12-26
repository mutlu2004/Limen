import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../app/widgets/app_popover.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/page_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/palette_keys.dart';
import '../../design_system/primitives.dart';
import '../templates/template_gallery.dart';
import '../../design_system/app_icons.dart';

enum AddPageChoice { template, moreTemplates, image, photo, import }

/// S23 popover'ının sonucu: seçilen ekleme konumu ve kaynak.
class AddPageRequest {
  const AddPageRequest({
    required this.anchor,
    required this.choice,
    this.templateId,
  });

  final PageAnchor anchor;
  final AddPageChoice choice;
  final String? templateId;
}

/// S23 — "Sayfa ekle" açılır menüsü. Seçim yapılmadan kapanırsa `null` döner.
Future<AddPageRequest?> showAddPagePopover(
  BuildContext context, {
  required BuildContext anchorContext,
  required PageAnchor defaultAnchor,
  TemplateRow? recentTemplate,
  bool hasPages = true,
  String paperColorKey = 'yellow',
}) async {
  AddPageRequest? request;
  await showAppPopover(
    context,
    anchorContext: anchorContext,
    width: AppLayout.editorPopoverWidth,
    direction: AppPopoverDirection.belowAnchor,
    showArrow: true,
    builder: (BuildContext popContext, VoidCallback dismiss) {
      return _AddPagePopoverContent(
        defaultAnchor: defaultAnchor,
        hasPages: hasPages,
        recentTemplate: recentTemplate,
        paperColorKey: paperColorKey,
        onPick: (AddPageRequest value) {
          request = value;
          dismiss();
        },
      );
    },
  );
  return request;
}

class _AddPagePopoverContent extends StatefulWidget {
  const _AddPagePopoverContent({
    required this.defaultAnchor,
    required this.hasPages,
    required this.recentTemplate,
    required this.paperColorKey,
    required this.onPick,
  });

  final PageAnchor defaultAnchor;
  final bool hasPages;
  final TemplateRow? recentTemplate;
  final String paperColorKey;
  final ValueChanged<AddPageRequest> onPick;

  @override
  State<_AddPagePopoverContent> createState() => _AddPagePopoverContentState();
}

class _AddPagePopoverContentState extends State<_AddPagePopoverContent> {
  late PageAnchor _anchor = widget.hasPages
      ? widget.defaultAnchor
      : PageAnchor.append;

  void _pick(AddPageChoice choice, {String? templateId}) {
    widget.onPick(
      AddPageRequest(
        anchor: widget.hasPages ? _anchor : PageAnchor.append,
        choice: choice,
        templateId: templateId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String recentName = uiText(
      widget.recentTemplate?.name ?? 'Kareli kağıt',
    );
    final String recentStyle = widget.recentTemplate?.paperStyle ?? 'grid';
    final Color paperColor = paperColorForKey(context, widget.paperColorKey);
    final Color lineColor = paperLineColorForKey(context, widget.paperColorKey);

    return AppPopoverSurface(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              uiText('Sayfa ekle'),
              style: AppTypography.lg.copyWith(color: p.text),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSegmentedControl<PageAnchor>(
            semanticLabel: uiText('Sayfa ekleme konumu'),
            segments: <AppSegment<PageAnchor>>[
              if (widget.hasPages) ...<AppSegment<PageAnchor>>[
                AppSegment<PageAnchor>(
                  value: PageAnchor.before,
                  label: uiText('Önce'),
                ),
                AppSegment<PageAnchor>(
                  value: PageAnchor.after,
                  label: uiText('Sonra'),
                ),
              ],
              AppSegment<PageAnchor>(
                value: PageAnchor.append,
                label: uiText('Son sayfa'),
              ),
            ],
            selected: _anchor,
            onChanged: widget.hasPages
                ? (PageAnchor value) => setState(() => _anchor = value)
                : (_) {},
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            uiText('Son kullanılan şablonlar'),
            style: AppTypography.sm.copyWith(
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            uiText(
              'Buradaki şablonlar, açık sayfanın kâğıt ve yön özelliklerini olabildiğince devralır.',
            ),
            style: AppTypography.xs.copyWith(
              fontWeight: FontWeight.w400,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: (isEnglish
                  ? 'Current template: $recentName'
                  : 'Mevcut şablon: $recentName'),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.md),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey<String>('add-page-current-template'),
                  onTap: () => _pick(
                    AddPageChoice.template,
                    templateId: widget.recentTemplate?.id,
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  focusColor: p.focus.withValues(alpha: 0.2),
                  hoverColor: p.text.withValues(
                    alpha: context.isDark ? 0.08 : 0.04,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: ExcludeSemantics(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          PaperPreview(
                            paperStyle: recentStyle,
                            paperColor: paperColor,
                            lineColor: lineColor,
                            width: 56,
                            height: 74,
                            borderRadius: AppRadii.sm,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            uiText('Mevcut şablon'),
                            style: AppTypography.xs.copyWith(
                              fontWeight: FontWeight.w500,
                              color: p.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            recentName,
                            style: AppTypography.xs.copyWith(
                              fontWeight: FontWeight.w500,
                              color: p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(height: 1, color: p.border),
          const SizedBox(height: AppSpacing.xs),
          AppMenuRow(
            icon: AppIcons.layers,
            label: uiText('Daha Fazla Şablon...'),
            onTap: () => _pick(AddPageChoice.moreTemplates),
          ),
          AppMenuRow(
            icon: AppIcons.image,
            label: uiText('Resim'),
            onTap: () => _pick(AddPageChoice.image),
          ),
          AppMenuRow(
            icon: AppIcons.camera,
            label: uiText('Fotoğraf çek'),
            onTap: () => _pick(AddPageChoice.photo),
          ),
          AppMenuRow(
            icon: AppIcons.download,
            label: uiText('İçe aktar'),
            onTap: () => _pick(AddPageChoice.import),
          ),
        ],
      ),
    );
  }
}
