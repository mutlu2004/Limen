import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/widgets/app_popover.dart';
import '../../core/search/search_query.dart';
import '../../data/models/search_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'search_empty_illustration.dart';
import 'search_result_tile.dart';
import '../../design_system/app_icons.dart';

/// Sonuç satırına dokunulunca tuvalin yapacağı eylem.
typedef SearchResultCallback = void Function(
  SearchHit hit,
  List<String> queryTokens,
);

/// S13 — Belge içi arama paneli ("Ara").
///
/// Boş durum, 150 ms gecikmeli yazma, yükleniyor iskeleti, sonuç listesi,
/// sonuç yok, hata ve el yazısı indeksleniyor durumlarını içerir. Kaynak
/// filtresi "Tüm Sonuçlar" / "Yazılan metin" / "PDF metni" / "El yazısı".
class SearchPanel extends ConsumerStatefulWidget {
  const SearchPanel({
    super.key,
    required this.documentId,
    required this.onClose,
    required this.onSelectResult,
    required this.onSearchChanged,
  });

  final String documentId;
  final VoidCallback onClose;
  final SearchResultCallback onSelectResult;

  /// Etkin sorgu veya filtre değiştiğinde tuvaldeki eski vurguyu temizler.
  final VoidCallback onSearchChanged;

  @override
  ConsumerState<SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends ConsumerState<SearchPanel> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode(debugLabel: 'document-search');
  final GlobalKey _filterKey = GlobalKey();
  Timer? _debounce;
  String _query = '';
  SearchSourceFilter _filter = SearchSourceFilter.all;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      final bool hadQuery = _query.isNotEmpty;
      setState(() => _query = '');
      if (hadQuery) widget.onSearchChanged();
      return;
    }
    // Gecikme sırasında boş durum yerine iskelet göster.
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      final String next = _controller.text.trim();
      if (next == _query) {
        setState(() {});
        return;
      }
      setState(() => _query = next);
      widget.onSearchChanged();
    });
  }

  void _onSubmitted(String value) {
    _debounce?.cancel();
    final String trimmed = value.trim();
    if (trimmed == _query) {
      setState(() {});
      return;
    }
    setState(() => _query = trimmed);
    widget.onSearchChanged();
  }

  void _clearQuery() {
    _debounce?.cancel();
    _controller.clear();
    final bool hadQuery = _query.isNotEmpty;
    setState(() => _query = '');
    if (hadQuery) widget.onSearchChanged();
    _focusNode.requestFocus();
  }

  void _setFilter(SearchSourceFilter filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
    widget.onSearchChanged();
  }

  Future<void> _openFilterMenu() async {
    final BuildContext? anchor = _filterKey.currentContext;
    if (anchor == null) return;
    SearchSourceFilter? chosen;
    await showAppPopover(
      context,
      anchorContext: anchor,
      width: 240,
      alignEnd: false,
      barrierLabel: uiText('Kaynak filtresini kapat'),
      builder: (BuildContext popContext, VoidCallback dismiss) {
        return AppPopoverSurface(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final SearchSourceFilter filter in SearchSourceFilter.values)
                AppMenuRow(
                  key: ValueKey<String>('search-filter-${filter.name}'),
                  icon: _filterIcon(filter),
                  label: filter.label,
                  selected: filter == _filter,
                  trailingIcon: filter == _filter ? AppIcons.check : null,
                  onTap: () {
                    chosen = filter;
                    dismiss();
                  },
                ),
            ],
          ),
        );
      },
    );
    if (!mounted || chosen == null) return;
    _setFilter(chosen!);
  }

  IconData _filterIcon(SearchSourceFilter filter) {
    return switch (filter) {
      SearchSourceFilter.all => AppIcons.filter,
      SearchSourceFilter.typed => AppIcons.textFields,
      SearchSourceFilter.pdf => AppIcons.pdf,
      SearchSourceFilter.ocr => AppIcons.scribble,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      key: const ValueKey<String>('search-panel'),
      color: p.surfaceRaised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xxs,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      uiText('Ara'),
                      style: AppTypography.lg.copyWith(color: p.text),
                    ),
                  ),
                ),
                AppIconButton(
                  key: const ValueKey<String>('search-panel-close'),
                  icon: AppIcons.close,
                  tooltip: uiText('Aramayı kapat'),
                  onPressed: widget.onClose,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppSearchField(
              key: const ValueKey<String>('search-field'),
              controller: _controller,
              focusNode: _focusNode,
              autofocus: true,
              hintText: uiText('Ara'),
              semanticLabel: uiText('Belge içinde ara'),
              onChanged: _onChanged,
              onSubmitted: _onSubmitted,
              onClear: () {
                _debounce?.cancel();
                _focusNode.requestFocus();
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: _FilterButton(
              key: _filterKey,
              label: _filter.label,
              onTap: _openFilterMenu,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(height: 1, thickness: 1, color: p.border),
          Expanded(child: _buildBody(context, p)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppPalette p) {
    final String query = _query;
    final String typed = _controller.text.trim();
    if (query.isEmpty) {
      if (typed.isNotEmpty) {
        return const _SearchResultsSkeleton();
      }
      return _CenteredScroll(
        child: _SearchIdle(
          illustration: SearchEmptyIllustration(),
          title: uiText('Aradığın her şey tek yerde'),
          message: uiText(
            'Bu belgedeki yazılı metinleri, el yazısını ve PDF içeriğini tara.',
          ),
        ),
      );
    }

    final CompiledSearchQuery compiled = compileSearchQuery(query);
    final DocumentSearchQuery key = DocumentSearchQuery(
      documentId: widget.documentId,
      query: query,
      filter: _filter,
    );
    final AsyncValue<List<SearchHit>> results = ref.watch(
      documentSearchProvider(key),
    );
    final SearchIndexStatus status =
        ref.watch(searchIndexStatusProvider(widget.documentId)).valueOrNull ??
        const SearchIndexStatus();

    return results.when(
      loading: () => const _SearchResultsSkeleton(),
      error: (Object error, StackTrace stack) => _CenteredScroll(
        child: AppEmptyState(
          icon: AppIcons.errorOutline,
          title: uiText('Arama tamamlanamadı'),
          message: uiText(
            'Bu belgedeki metin taranamadı. Tekrar deneyebilirsin.',
          ),
          actionLabel: uiText('Tekrar dene'),
          onAction: () => ref.invalidate(documentSearchProvider(key)),
        ),
      ),
      data: (List<SearchHit> hits) {
        if (hits.isEmpty) {
          return _buildNoResults(query, status);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        uiText('Sonuçlar'),
                        style: AppTypography.sm.copyWith(
                          fontWeight: FontWeight.w600,
                          color: p.text,
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    liveRegion: true,
                    child: AppBadge(
                      label: (isEnglish
                          ? englishCount(hits.length, 'result')
                          : '${hits.length} sonuç'),
                    ),
                  ),
                ],
              ),
            ),
            if (status.hasPendingOcr)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xxs,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: _IndexingNotice(pendingPages: status.pendingOcrPages),
              ),
            Expanded(
              child: ListView.separated(
                key: const ValueKey<String>('search-results-list'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xxs,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                itemCount: hits.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(height: AppSpacing.xs),
                itemBuilder: (BuildContext context, int index) {
                  final SearchHit hit = hits[index];
                  return SearchResultTile(
                    hit: hit,
                    onTap: () => widget.onSelectResult(hit, compiled.tokens),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNoResults(String query, SearchIndexStatus status) {
    final bool filtered = _filter != SearchSourceFilter.all;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (status.hasPendingOcr)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: _IndexingNotice(pendingPages: status.pendingOcrPages),
          ),
        Expanded(
          child: _CenteredScroll(
            child: Semantics(
              liveRegion: true,
              container: true,
              child: AppEmptyState(
                icon: AppIcons.searchOff,
                title: (isEnglish
                    ? 'No results for "$query"'
                    : '"$query" için sonuç yok'),
                message: filtered
                    ? '${(isEnglish ? 'No matches in ${_filter.label}. ' : '${_filter.label} kaynağında eşleşme bulunamadı. ')}'
                          '${uiText('Tüm kaynaklarda aramayı dene.')}'
                    : uiText('Yazımı kontrol et ya da farklı bir sözcük dene.'),
                actionLabel: filtered
                    ? uiText('Tüm sonuçlarda ara')
                    : uiText('Aramayı temizle'),
                onAction: filtered
                    ? () => _setFilter(SearchSourceFilter.all)
                    : _clearQuery,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Taşan dar panel/yüksekliklerde içeriği ortalayıp kaydırılabilir yapar.
class _CenteredScroll extends StatelessWidget {
  const _CenteredScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - AppSpacing.xxxl).clamp(
                0.0,
                double.infinity,
              ),
            ),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _SearchIdle extends StatelessWidget {
  const _SearchIdle({
    required this.illustration,
    required this.title,
    required this.message,
  });

  final Widget illustration;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          illustration,
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTypography.lg.copyWith(color: p.text),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.sm.copyWith(
              fontWeight: FontWeight.w400,
              color: p.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _IndexingNotice extends StatelessWidget {
  const _IndexingNotice({required this.pendingPages});

  final int pendingPages;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        key: const ValueKey<String>('search-indexing-notice'),
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: p.warningSoft,
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppIcon(AppIcons.hourglass, size: 18, color: p.warning),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    uiText('El yazısı taraması beklemede'),
                    style: AppTypography.xs.copyWith(
                      fontWeight: FontWeight.w600,
                      color: p.warning,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    (isEnglish
                        ? 'Handwriting on ${englishCount(pendingPages, 'page')} is not searchable yet.'
                        : '$pendingPages sayfadaki el yazısı henüz aramaya dahil değil.'),
                    style: AppTypography.xs.copyWith(
                      fontWeight: FontWeight.w400,
                      color: p.text,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        label: uiText('Kaynak filtresi'),
        child: Material(
          color: p.surfaceRaised,
          shape: StadiumBorder(side: BorderSide(color: p.borderInput)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey<String>('search-filter-button'),
            onTap: onTap,
            customBorder: const StadiumBorder(),
            focusColor: p.focus.withValues(alpha: 0.20),
            hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AppIcon(AppIcons.filter, size: 18, color: p.text),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sm.copyWith(
                          fontWeight: FontWeight.w500,
                          color: p.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    AppIcon(AppIcons.expandMore, size: 18, color: p.textMuted),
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

class _SearchResultsSkeleton extends StatelessWidget {
  const _SearchResultsSkeleton();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      key: const ValueKey<String>('search-skeleton'),
      label: uiText('Sonuçlar aranıyor'),
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          physics: const NeverScrollableScrollPhysics(),
          children: <Widget>[
            for (int i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: AppLayout.editorSearchResultMinHeight,
                  ),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: AppLayout.touchTarget,
                        height: AppSpacing.lg,
                        decoration: BoxDecoration(
                          color: p.border,
                          borderRadius: BorderRadius.circular(AppRadii.sm),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              width: 72,
                              height: AppSpacing.xs,
                              decoration: BoxDecoration(
                                color: p.border,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Container(
                              height: AppSpacing.xs,
                              decoration: BoxDecoration(
                                color: p.border,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            FractionallySizedBox(
                              widthFactor: 0.65,
                              child: Container(
                                height: AppSpacing.xs,
                                decoration: BoxDecoration(
                                  color: p.border,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
