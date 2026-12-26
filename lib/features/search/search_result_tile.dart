import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../data/models/search_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/app_icons.dart';

/// S13 sonuç satırı: sayfa numarası rozeti, kaynak etiketi ve vurgulu snippet.
class SearchResultTile extends StatelessWidget {
  const SearchResultTile({super.key, required this.hit, required this.onTap});

  final SearchHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      label: (isEnglish
          ? 'Page ${hit.pageNumber}, ${hit.sourceLabel}, match: ${hit.snippetText}'
          : 'Sayfa ${hit.pageNumber}, ${hit.sourceLabel}, eşleşme: ${hit.snippetText}'),
      hint: uiText('Sayfaya git'),
      child: ExcludeSemantics(
        child: Material(
          key: ValueKey<String>('search-result-${hit.pageId}-${hit.source}'),
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadii.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.md),
            focusColor: p.focus.withValues(alpha: 0.20),
            hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppLayout.editorSearchResultMinHeight,
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: p.border),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _PageBadge(number: hit.pageNumber),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            hit.sourceLabel,
                            style: AppTypography.xs.copyWith(
                              fontWeight: FontWeight.w600,
                              color: p.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text.rich(
                            TextSpan(
                              children: <InlineSpan>[
                                for (final SearchTextPart part in hit.parts)
                                  TextSpan(
                                    text: part.text,
                                    style: part.matched
                                        ? TextStyle(
                                            backgroundColor: p.accentSoft,
                                            color: p.accent,
                                            fontWeight: FontWeight.w700,
                                          )
                                        : null,
                                  ),
                              ],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sm.copyWith(
                              fontWeight: FontWeight.w400,
                              color: p.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xxs),
                      child: AppIcon(
                        AppIcons.chevronRight,
                        size: 20,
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
    );
  }
}

class _PageBadge extends StatelessWidget {
  const _PageBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      constraints: const BoxConstraints(minWidth: AppLayout.touchTarget),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Text(
        (isEnglish ? 'Page $number' : 'Sayfa $number'),
        textAlign: TextAlign.center,
        style: AppTypography.xs.copyWith(
          color: p.accent,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
