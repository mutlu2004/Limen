import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/widgets/app_feedback.dart';
import '../../app/widgets/app_popover.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/page_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/palette_keys.dart';
import '../../design_system/primitives.dart';
import 'editor_providers.dart';
import 'ink_painter.dart';
import 'paper_painter.dart';
import 'pdf_page_widgets.dart';
import '../../design_system/app_icons.dart';

enum SidebarTab { thumbnails, outline, bookmarks, recordings }

/// S12 — Sayfa gezgini: küçük resimler, ana hatlar, yer imleri ve kayıtlar.
class PageSidebar extends ConsumerStatefulWidget {
  const PageSidebar({
    super.key,
    required this.document,
    required this.pages,
    required this.activePageId,
    required this.onSelectPage,
    required this.onAddPage,
    required this.onOpenPageMenu,
  });

  final DocumentRow document;
  final List<PageRow> pages;
  final String? activePageId;
  final ValueChanged<String> onSelectPage;
  final Future<void> Function(BuildContext anchor, PageAnchor defaultAnchor)
  onAddPage;
  final Future<void> Function(PageRow page, int index, BuildContext anchor)
  onOpenPageMenu;

  @override
  ConsumerState<PageSidebar> createState() => _PageSidebarState();
}

class _PageSidebarState extends ConsumerState<PageSidebar> {
  SidebarTab _tab = SidebarTab.thumbnails;
  final GlobalKey _overflowKey = GlobalKey();

  @override
  void didUpdateWidget(covariant PageSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document.paperColor != widget.document.paperColor) {
      setState(() {});
    }
  }

  Future<void> _openOverflow() async {
    final BuildContext? anchor = _overflowKey.currentContext;
    if (anchor == null) return;
    bool openHelp = false;
    await showAppPopover(
      context,
      anchorContext: anchor,
      width: 260,
      alignEnd: false,
      builder: (BuildContext popContext, VoidCallback dismiss) {
        return AppPopoverSurface(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppMenuRow(
                icon: AppIcons.help,
                label: uiText('Yardım ve geri bildirim'),
                showChevron: true,
                onTap: () {
                  openHelp = true;
                  dismiss();
                },
              ),
            ],
          ),
        );
      },
    );
    if (openHelp && mounted) _showSidebarHelp(context);
  }

  void _showSidebarHelp(BuildContext context) {
    showAppModal<void>(
      context,
      builder: (BuildContext modalContext) {
        final AppPalette p = modalContext.palette;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: AppModalSurface(
              title: uiText('Yardım ve geri bildirim'),
              onClose: () => Navigator.of(modalContext).pop(),
              actions: <Widget>[
                AppButton(
                  label: uiText('Tamam'),
                  onPressed: () => Navigator.of(modalContext).pop(),
                ),
              ],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    '${uiText('Sayfa paneli küçük resimlerle sayfalar arasında gezinmeni sağlar. ')}'
                    '${uiText('Bir sayfanın "…" menüsünden yer imi ekleyebilir, ana hatta ')}'
                    '${uiText('taşıyabilir, şablonunu değiştirebilir veya sayfayı çoğaltabilirsin.')}',
                    style: AppTypography.sm.copyWith(
                      fontWeight: FontWeight.w400,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${uiText('Bu sürümde geri bildirim sunucuya gönderilmez; tüm notların ')}'
                    '${uiText('yalnızca bu cihazda kalır.')}',
                    style: AppTypography.xs.copyWith(
                      fontWeight: FontWeight.w400,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _paperStyleFor(PageRow page) {
    if (page.backgroundKind == 'blank') return 'blank';
    if (page.backgroundKind != 'template') return 'blank';
    final List<TemplateRow> templates =
        ref.read(templatesProvider).valueOrNull ?? const <TemplateRow>[];
    final String templateId =
        page.templateId ?? widget.document.templateId ?? 'kareli';
    for (final TemplateRow template in templates) {
      if (template.id == templateId) return template.paperStyle;
    }
    return 'grid';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AsyncValue<List<OutlineEntryRow>> outlineAsync = ref.watch(
      outlineProvider(widget.document.id),
    );
    final AsyncValue<List<TemplateRow>> templatesAsync = ref.watch(
      templatesProvider,
    );
    // Şablon listesi yüklenince küçük resimler desenle yeniden çizilir.
    templatesAsync.valueOrNull;

    return Material(
      color: p.surfaceRaised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xxs,
              AppSpacing.xs,
            ),
            child: Row(
              children: <Widget>[
                AppIconButton(
                  icon: AppIcons.checkCircle,
                  tooltip: uiText('Sayfa seçimi'),
                  onPressed: () => showAppSnack(
                    context,
                    uiText(
                      'Sayfaları yönetmek için bir sayfanın "…" menüsünü kullan.',
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: AppSegmentedControl<SidebarTab>(
                      semanticLabel: uiText('Sayfa paneli sekmeleri'),
                      expanded: false,
                      segments: <AppSegment<SidebarTab>>[
                        AppSegment<SidebarTab>(
                          value: SidebarTab.thumbnails,
                          label: '',
                          icon: AppIcons.gridView,
                          semanticLabel: uiText('Küçük resimler'),
                        ),
                        AppSegment<SidebarTab>(
                          value: SidebarTab.outline,
                          label: '',
                          icon: AppIcons.listBullets,
                          semanticLabel: uiText('Anahatlar'),
                        ),
                        AppSegment<SidebarTab>(
                          value: SidebarTab.bookmarks,
                          label: '',
                          icon: AppIcons.bookmark,
                          semanticLabel: uiText('Yer imleri'),
                        ),
                        AppSegment<SidebarTab>(
                          value: SidebarTab.recordings,
                          label: '',
                          icon: AppIcons.waveform,
                          semanticLabel: uiText('Kayıtlar'),
                        ),
                      ],
                      selected: _tab,
                      onChanged: (SidebarTab tab) => setState(() => _tab = tab),
                    ),
                  ),
                ),
                AppIconButton(
                  key: _overflowKey,
                  icon: AppIcons.more,
                  tooltip: uiText('Sayfa paneli seçenekleri'),
                  onPressed: _openOverflow,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: p.border),
          Expanded(child: _buildBody(context, outlineAsync)),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncValue<List<OutlineEntryRow>> outlineAsync,
  ) {
    switch (_tab) {
      case SidebarTab.thumbnails:
        return _ThumbnailsTab(
          document: widget.document,
          pages: widget.pages,
          activePageId: widget.activePageId,
          paperStyleFor: _paperStyleFor,
          onSelectPage: widget.onSelectPage,
          onAddPage: widget.onAddPage,
          onOpenPageMenu: widget.onOpenPageMenu,
        );
      case SidebarTab.outline:
        return _OutlineTab(
          documentId: widget.document.id,
          pages: widget.pages,
          outlineAsync: outlineAsync,
          onSelectPage: widget.onSelectPage,
        );
      case SidebarTab.bookmarks:
        return _BookmarksTab(
          document: widget.document,
          pages: widget.pages,
          paperStyleFor: _paperStyleFor,
          onSelectPage: widget.onSelectPage,
        );
      case SidebarTab.recordings:
        return const _RecordingsTab();
    }
  }
}

class _ThumbnailsTab extends StatelessWidget {
  const _ThumbnailsTab({
    required this.document,
    required this.pages,
    required this.activePageId,
    required this.paperStyleFor,
    required this.onSelectPage,
    required this.onAddPage,
    required this.onOpenPageMenu,
  });

  final DocumentRow document;
  final List<PageRow> pages;
  final String? activePageId;
  final String Function(PageRow page) paperStyleFor;
  final ValueChanged<String> onSelectPage;
  final Future<void> Function(BuildContext anchor, PageAnchor defaultAnchor)
  onAddPage;
  final Future<void> Function(PageRow page, int index, BuildContext anchor)
  onOpenPageMenu;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return LayoutBuilder(
      builder: (context, bounds) {
        final columns =
            ((bounds.maxWidth - AppSpacing.sm * 2 + AppSpacing.xs) /
                    (AppLayout.pageThumbWidth + AppSpacing.xs))
                .floor()
                .clamp(1, pages.length + 1);
        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.sm),
          itemCount: (pages.length + columns) ~/ columns,
          itemBuilder: (context, row) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (
                  int i = row * columns;
                  i < (row + 1) * columns && i <= pages.length;
                  i++
                )
                  if (i < pages.length)
                    _ThumbCell(
                      key: ValueKey<String>('page-thumb-${pages[i].id}'),
                      page: pages[i],
                      index: i,
                      selected: pages[i].id == activePageId,
                      paperStyle: paperStyleFor(pages[i]),
                      paperColorKey: document.paperColor,
                      onSelect: () => onSelectPage(pages[i].id),
                      onMenu: (BuildContext anchor) =>
                          onOpenPageMenu(pages[i], i, anchor),
                    )
                  else
                    Builder(
                      builder: (BuildContext anchorContext) {
                        return Semantics(
                          button: true,
                          label: uiText('Sayfa ekle'),
                          child: Material(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              key: const ValueKey<String>('add-page-tile'),
                              onTap: () =>
                                  onAddPage(anchorContext, PageAnchor.append),
                              borderRadius: BorderRadius.circular(AppRadii.md),
                              focusColor: p.focus.withValues(alpha: 0.2),
                              hoverColor: p.text.withValues(
                                alpha: context.isDark ? 0.08 : 0.04,
                              ),
                              child: Container(
                                width: AppLayout.pageThumbWidth,
                                height: AppLayout.pageThumbHeight,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.md,
                                  ),
                                  border: Border.all(color: p.border),
                                ),
                                child: ExcludeSemantics(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      AppIcon(
                                        AppIcons.plus,
                                        size: 28,
                                        color: p.textMuted,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        uiText('Sayfa ekle'),
                                        style: AppTypography.sm.copyWith(
                                          fontWeight: FontWeight.w500,
                                          color: p.text,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ThumbCell extends StatelessWidget {
  const _ThumbCell({
    super.key,
    required this.page,
    required this.index,
    required this.selected,
    required this.paperStyle,
    required this.paperColorKey,
    required this.onSelect,
    required this.onMenu,
  });

  final PageRow page;
  final int index;
  final bool selected;
  final String paperStyle;
  final String paperColorKey;
  final VoidCallback onSelect;
  final ValueChanged<BuildContext> onMenu;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool bookmarked = page.isBookmarked == 1;
    final String label =
        '${isEnglish ? 'Page' : 'Sayfa'} ${index + 1}${bookmarked ? uiText(', yer imli') : ''}${selected ? uiText(', seçili') : ''}';
    return SizedBox(
      width: AppLayout.pageThumbWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            button: true,
            selected: selected,
            label: label,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.md),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onSelect,
                borderRadius: BorderRadius.circular(AppRadii.md),
                focusColor: p.focus.withValues(alpha: 0.2),
                hoverColor: p.text.withValues(
                  alpha: context.isDark ? 0.08 : 0.04,
                ),
                child: Container(
                  width: AppLayout.pageThumbWidth,
                  height: AppLayout.pageThumbHeight,
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(
                      color: selected ? p.accent : p.border,
                      width: selected ? 2 : 1,
                    ),
                    boxShadow: selected ? context.cardShadow : null,
                  ),
                  child: Stack(
                    children: <Widget>[
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xxs),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                            child: _PageMiniature(
                              page: page,
                              paperStyle: paperStyle,
                              paperColorKey: paperColorKey,
                            ),
                          ),
                        ),
                      ),
                      if (bookmarked)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: p.accent,
                              borderRadius: BorderRadius.circular(AppRadii.sm),
                            ),
                            child: AppIcon(
                              AppIcons.bookmarkFilled,
                              size: 14,
                              color: p.onAccent,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: Row(
              children: <Widget>[
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(
                    '${index + 1}',
                    style: AppTypography.sm.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? p.accent : p.text,
                    ),
                  ),
                ),
                Builder(
                  builder: (BuildContext anchorContext) {
                    return AppIconButton(
                      icon: AppIcons.more,
                      tooltip: (isEnglish
                          ? 'Page ${index + 1} options'
                          : 'Sayfa ${index + 1} seçenekleri'),
                      size: 28,
                      onPressed: () => onMenu(anchorContext),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PageMiniature extends ConsumerWidget {
  const _PageMiniature({
    required this.page,
    required this.paperStyle,
    required this.paperColorKey,
  });

  final PageRow page;
  final String paperStyle;
  final String paperColorKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<PageObjectRow> objects =
        ref.watch(pageObjectsProvider(page.id)).valueOrNull ??
        const <PageObjectRow>[];
    final loader = ref.watch(mediaImageLoaderProvider);
    final pdfLoader = ref.watch(pdfPageLoaderProvider);
    final Color paperColor = paperColorForKey(context, paperColorKey);
    final Color lineColor = paperLineColorForKey(context, paperColorKey);
    final bool odd = (page.rotation ~/ 90) % 2 == 1;
    final double displayAspect = odd
        ? page.height / page.width
        : page.width / page.height;
    final Size pageSize = Size(page.width, page.height);
    final bool isPdfPage =
        page.backgroundKind == 'pdf' &&
        page.backgroundMediaId != null &&
        page.pdfPageIndex != null;

    return Center(
      child: AspectRatio(
        aspectRatio: displayAspect,
        child: RotatedBox(
          quarterTurns: (page.rotation ~/ 90) % 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isPdfPage ? context.palette.surfaceRaised : paperColor,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                if (isPdfPage)
                  PdfPageBackground(
                    mediaId: page.backgroundMediaId!,
                    pageIndex: page.pdfPageIndex!,
                    pageWidthPt: page.width,
                    loader: pdfLoader,
                    targetWidth: 280,
                  )
                else
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: PaperPainter(
                        paperStyle: paperStyle,
                        paperColor: paperColor,
                        lineColor: lineColor,
                      ),
                    ),
                  ),
                RepaintBoundary(
                  child: ListenableBuilder(
                    listenable: loader,
                    builder: (BuildContext context, Widget? child) {
                      loader.ensureLoaded(
                        objects
                            .where((PageObjectRow o) => o.kind == 'image')
                            .map((PageObjectRow o) => o.mediaId),
                      );
                      return CustomPaint(
                        painter: CommittedInkPainter(
                          objects: objects,
                          pageSize: pageSize,
                          images: loader.images,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OutlineTab extends ConsumerWidget {
  const _OutlineTab({
    required this.documentId,
    required this.pages,
    required this.outlineAsync,
    required this.onSelectPage,
  });

  final String documentId;
  final List<PageRow> pages;
  final AsyncValue<List<OutlineEntryRow>> outlineAsync;
  final ValueChanged<String> onSelectPage;

  int _pageNumber(String pageId) {
    final int index = pages.indexWhere((PageRow p) => p.id == pageId);
    return index < 0 ? 0 : index + 1;
  }

  Future<void> _move(
    BuildContext context,
    WidgetRef ref,
    List<OutlineEntryRow> entries,
    int index,
    int delta,
  ) async {
    final int target = index + delta;
    if (target < 0 || target >= entries.length) return;
    final List<OutlineEntryRow> reordered = List<OutlineEntryRow>.of(entries);
    final OutlineEntryRow moved = reordered.removeAt(index);
    reordered.insert(target, moved);
    try {
      await ref
          .read(outlineRepositoryProvider)
          .reorder(
            reordered.map((OutlineEntryRow e) => e.id).toList(growable: false),
          );
    } catch (_) {
      if (context.mounted) {
        showAppSnack(
          context,
          uiText('Anahat sırası güncellenemedi.'),
          error: true,
        );
      }
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    OutlineEntryRow entry,
  ) async {
    try {
      await ref.read(outlineRepositoryProvider).remove(entry.id);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(
          context,
          uiText('Anahat girişi kaldırılamadı.'),
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette p = context.palette;
    return outlineAsync.when(
      loading: () => Center(
        child: Text(
          uiText('Anahat yükleniyor…'),
          style: AppTypography.sm.copyWith(color: p.textMuted),
        ),
      ),
      error: (Object error, StackTrace stack) => AppEmptyState(
        icon: AppIcons.errorOutline,
        title: uiText('Anahat okunamadı'),
        message: uiText('Ana hat girişleri yüklenemedi.'),
        actionLabel: uiText('Tekrar dene'),
        onAction: () => ref.invalidate(outlineProvider(documentId)),
      ),
      data: (List<OutlineEntryRow> entries) {
        if (entries.isEmpty) {
          return AppEmptyState(
            icon: AppIcons.listBullets,
            title: uiText('Anahatlar'),
            message: uiText(
              'Başlıkları sayfa sırasına göre burada topla. Sayfa menüsünden "Sayfayı anahata ekle" ile başla.',
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < entries.length; i++)
                _OutlineRow(
                  key: ValueKey<String>('outline-row-${entries[i].id}'),
                  entry: entries[i],
                  pageNumber: _pageNumber(entries[i].pageId),
                  first: i == 0,
                  last: i == entries.length - 1,
                  onSelect: () => onSelectPage(entries[i].pageId),
                  onMoveUp: () => _move(context, ref, entries, i, -1),
                  onMoveDown: () => _move(context, ref, entries, i, 1),
                  onRemove: () => _remove(context, ref, entries[i]),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _OutlineRow extends StatelessWidget {
  const _OutlineRow({
    super.key,
    required this.entry,
    required this.pageNumber,
    required this.first,
    required this.last,
    required this.onSelect,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
  });

  final OutlineEntryRow entry;
  final int pageNumber;
  final bool first;
  final bool last;
  final VoidCallback onSelect;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String title = entry.headingText.trim().isEmpty
        ? (isEnglish ? 'Page $pageNumber' : 'Sayfa $pageNumber')
        : entry.headingText.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: <Widget>[
            Expanded(
              child: InkWell(
                onTap: onSelect,
                focusColor: p.focus.withValues(alpha: 0.2),
                hoverColor: p.text.withValues(
                  alpha: context.isDark ? 0.08 : 0.04,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Row(
                    children: <Widget>[
                      AppIcon(AppIcons.notes, size: 18, color: p.textMuted),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sm.copyWith(
                                fontWeight: FontWeight.w600,
                                color: p.text,
                              ),
                            ),
                            Text(
                              (isEnglish
                                  ? 'Page $pageNumber'
                                  : 'Sayfa $pageNumber'),
                              style: AppTypography.xs.copyWith(
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AppIconButton(
              icon: AppIcons.chevronUp,
              tooltip: uiText('Anahatta yukarı taşı'),
              onPressed: first ? null : onMoveUp,
            ),
            AppIconButton(
              icon: AppIcons.chevronDown,
              tooltip: uiText('Anahatta aşağı taşı'),
              onPressed: last ? null : onMoveDown,
            ),
            AppIconButton(
              icon: AppIcons.close,
              tooltip: uiText('Anahattan çıkar'),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

class _BookmarksTab extends StatelessWidget {
  const _BookmarksTab({
    required this.document,
    required this.pages,
    required this.paperStyleFor,
    required this.onSelectPage,
  });

  final DocumentRow document;
  final List<PageRow> pages;
  final String Function(PageRow page) paperStyleFor;
  final ValueChanged<String> onSelectPage;

  Future<void> _removeBookmark(BuildContext context, PageRow page) async {
    try {
      await ProviderScope.containerOf(
        context,
        listen: false,
      ).read(pageRepositoryProvider).setBookmark(page.id, false);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(context, uiText('Yer imi kaldırılamadı.'), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<(PageRow, int)> bookmarked = <(PageRow, int)>[
      for (int i = 0; i < pages.length; i++)
        if (pages[i].isBookmarked == 1) (pages[i], i),
    ];
    if (bookmarked.isEmpty) {
      return AppEmptyState(
        icon: AppIcons.bookmark,
        title: uiText('Yer imleri'),
        message: uiText(
          'Sayfa menüsünden "Sayfaya yer imi koy" dediğin sayfalar burada görünür.',
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xs),
      children: <Widget>[
        for (final (PageRow page, int index) in bookmarked)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Material(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppRadii.md),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: InkWell(
                      onTap: () => onSelectPage(page.id),
                      focusColor: p.focus.withValues(alpha: 0.2),
                      hoverColor: p.text.withValues(
                        alpha: context.isDark ? 0.08 : 0.04,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        child: Row(
                          children: <Widget>[
                            SizedBox(
                              width: 36,
                              height: 48,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.sm,
                                ),
                                child: _PageMiniature(
                                  page: page,
                                  paperStyle: paperStyleFor(page),
                                  paperColorKey: document.paperColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    (isEnglish
                                        ? 'Page ${index + 1}'
                                        : 'Sayfa ${index + 1}'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.sm.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: p.text,
                                    ),
                                  ),
                                  Text(
                                    uiText('Yer imli sayfa'),
                                    style: AppTypography.xs.copyWith(
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: AppIcons.bookmarkRemove,
                    tooltip: uiText('Yer imini kaldır'),
                    onPressed: () => _removeBookmark(context, page),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RecordingsTab extends StatelessWidget {
  const _RecordingsTab();

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: AppIcons.waveform,
      title: uiText('Kayıtlar'),
      message: uiText(
        'Bu belgeye bağlı bir ses kaydı yok. Ses kaydı özelliği sonraki adımda eklenecek.',
      ),
    );
  }
}
