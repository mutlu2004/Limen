import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/database/app_database.dart';
import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../settings/settings_drawer.dart';
import 'library_actions.dart';
import 'library_shell.dart';
import 'library_section.dart';
import 'library_widgets.dart';
import 'new_menu.dart';
import '../../design_system/app_icons.dart';

/// S15 — Klasör görünümü: iç içe klasörler ve belgeler.
class FolderScreen extends ConsumerStatefulWidget {
  const FolderScreen({super.key, required this.folderId});

  final String folderId;

  @override
  ConsumerState<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends ConsumerState<FolderScreen> {
  final GlobalKey _newButtonKey = GlobalKey();
  final GlobalKey _moreButtonKey = GlobalKey();
  LibrarySort _sort = LibrarySort.date;

  LibraryFolder _asLibraryFolder(FolderRow row) {
    return LibraryFolder(
      id: row.id,
      title: row.name,
      updatedAt: row.updatedAt,
      isFavorite: row.isFavorite == 1,
      parentId: row.parentId,
      colorKey: row.colorKey,
      coverKey: row.coverKey,
    );
  }

  Future<void> _openNewMenu() async {
    final BuildContext? anchor = _newButtonKey.currentContext;
    if (anchor == null) return;
    final NewMenuAction? action = await showNewMenu(
      context,
      anchorContext: anchor,
      insideFolder: true,
    );
    if (action == null || !mounted) return;
    await handleNewMenuAction(
      context,
      ref,
      action,
      folderId: widget.folderId,
      insideFolder: true,
    );
  }

  Future<void> _openFolderMenu(FolderRow row) async {
    final BuildContext? anchor = _moreButtonKey.currentContext;
    if (anchor == null) return;
    final LibraryFolder item = _asLibraryFolder(row);
    final LibraryCardAction? action = await showFolderCardMenu(
      context,
      anchor,
      item,
    );
    if (action == null || !mounted) return;
    await handleCardMenuAction(
      context,
      ref,
      item,
      action,
      currentFolderId: row.parentId,
      onChanged: () {
        if (action == LibraryCardAction.trash && mounted) {
          Navigator.of(context).maybePop();
        }
      },
    );
  }

  Future<void> _openCardMenu(LibraryItem item, BuildContext anchor) async {
    LibraryCardAction? action;
    if (item is LibraryDocument) {
      action = await showDocumentCardMenu(context, anchor, item);
    } else if (item is LibraryFolder) {
      if (!mounted) return;
      action = await showFolderCardMenu(context, anchor, item);
    }
    if (action == null || !mounted) return;
    await handleCardMenuAction(
      context,
      ref,
      item,
      action,
      currentFolderId: widget.folderId,
    );
  }

  bool get _wide =>
      MediaQuery.sizeOf(context).width >= AppLayout.breakpointExpanded;

  @override
  Widget build(BuildContext context) {
    final AsyncValue<FolderRow?> folderAsync = ref.watch(
      folderProvider(widget.folderId),
    );
    final LibraryQuery query = LibraryQuery(
      folderId: widget.folderId,
      sort: _sort,
    );
    final AsyncValue<List<LibraryItem>> library = ref.watch(
      libraryQueryProvider(query),
    );
    final List<FolderRow> breadcrumb =
        ref.watch(folderBreadcrumbProvider(widget.folderId)).valueOrNull ??
        const <FolderRow>[];
    final FolderRow? folder = folderAsync.valueOrNull;
    final bool active = folder != null && folder.deletedAt == null;
    final bool wide = _wide;

    final String parentLabel = breadcrumb.length <= 1
        ? uiText('Kitaplık')
        : (isEnglish
              ? 'Library / ${breadcrumb.take(breadcrumb.length - 1).map((FolderRow f) => f.name).join(' / ')}'
              : 'Kitaplık / ${breadcrumb.take(breadcrumb.length - 1).map((FolderRow f) => f.name).join(' / ')}');

    return LibraryShell(
      section: LibrarySection.documents,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.libraryPaddingStart,
          AppSpacing.xl,
          AppLayout.libraryPaddingEnd,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (folderAsync.isLoading)
              const SizedBox(height: 64)
            else if (!active)
              Expanded(
                child: AppEmptyState(
                  icon: AppIcons.folderOff,
                  title: uiText('Klasör bulunamadı'),
                  message: uiText(
                    'Bu klasör silinmiş ya da taşınmış olabilir. Kitaplığa dönüp tekrar deneyebilirsin.',
                  ),
                  actionLabel: uiText('Kitaplığa dön'),
                  onAction: () =>
                      Navigator.of(context)
                          .popUntil((Route<dynamic> r) => r.isFirst),
                ),
              )
            else ...<Widget>[
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    AppIconButton(
                      key: ValueKey<String>('folder-back-${widget.folderId}'),
                      icon: AppIcons.arrowLeft,
                      tooltip: uiText('Geri'),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Expanded(
                      child: _FolderTitle(
                        title: folder.name,
                        breadcrumb: parentLabel,
                        wide: true,
                      ),
                    ),
                    AppIconButton(
                      icon: folder.isFavorite == 1
                          ? AppIcons.starFilled
                          : AppIcons.star,
                      tooltip: folder.isFavorite == 1
                          ? uiText('Favorilerden çıkar')
                          : uiText('Favorilere ekle'),
                      selected: folder.isFavorite == 1,
                      onPressed: () => toggleFavoriteItem(
                        context,
                        ref,
                        _asLibraryFolder(folder),
                      ),
                    ),
                    AppIconButton(
                      key: _moreButtonKey,
                      icon: AppIcons.more,
                      tooltip: uiText('Klasör seçenekleri'),
                      onPressed: () => _openFolderMenu(folder),
                    ),
                    AppIconButton(
                      icon: AppIcons.settings,
                      tooltip: uiText('Ayarları aç'),
                      onPressed: () => showSettingsDrawer(context),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    AppButton(
                      key: _newButtonKey,
                      label: uiText('Yeni'),
                      icon: AppIcons.plus,
                      trailingIcon: AppIcons.expandMore,
                      onPressed: _openNewMenu,
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        AppIconButton(
                          icon: AppIcons.menu,
                          tooltip: uiText('Gezinme menüsünü aç'),
                          onPressed: () => Scaffold.of(context).openDrawer(),
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Expanded(
                          child: _FolderTitle(
                            title: folder.name,
                            breadcrumb: parentLabel,
                            wide: false,
                          ),
                        ),
                        AppIconButton(
                          icon: folder.isFavorite == 1
                              ? AppIcons.starFilled
                              : AppIcons.star,
                          tooltip: folder.isFavorite == 1
                              ? uiText('Favorilerden çıkar')
                              : uiText('Favorilere ekle'),
                          selected: folder.isFavorite == 1,
                          onPressed: () => toggleFavoriteItem(
                            context,
                            ref,
                            _asLibraryFolder(folder),
                          ),
                        ),
                        AppIconButton(
                          key: _moreButtonKey,
                          icon: AppIcons.more,
                          tooltip: uiText('Klasör seçenekleri'),
                          onPressed: () => _openFolderMenu(folder),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: <Widget>[
                        AppIconButton(
                          key: ValueKey<String>(
                            'folder-back-${widget.folderId}',
                          ),
                          icon: AppIcons.arrowLeft,
                          tooltip: uiText('Geri'),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        const Spacer(),
                        AppIconButton(
                          icon: AppIcons.settings,
                          tooltip: uiText('Ayarları aç'),
                          onPressed: () => showSettingsDrawer(context),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        AppButton(
                          key: _newButtonKey,
                          label: uiText('Yeni'),
                          icon: AppIcons.plus,
                          trailingIcon: AppIcons.expandMore,
                          onPressed: _openNewMenu,
                        ),
                      ],
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: <Widget>[
                  SortMenuButton(
                    value: _sort,
                    onChanged: (LibrarySort value) =>
                        setState(() => _sort = value),
                  ),
                  const Spacer(),
                  AppBadge(
                    label: (isEnglish
                        ? englishCount(library.valueOrNull?.length ?? 0, 'item')
                        : '${library.valueOrNull?.length ?? 0} öğe'),
                  ),
                ],
              ),
              const SizedBox(
                height: AppLayout.libraryGridTopGap - AppSpacing.md,
              ),
              Expanded(
                child: library.when(
                  loading: () => const LibraryGridSkeleton(count: 3),
                  error: (Object error, StackTrace stack) => AppEmptyState(
                    icon: AppIcons.errorOutline,
                    title: uiText('Klasör içeriği açılamadı'),
                    message: uiText(
                      'Bu klasördeki öğeler okunamadı. Tekrar deneyebilirsin.',
                    ),
                    actionLabel: uiText('Tekrar dene'),
                    onAction: () => ref.invalidate(libraryQueryProvider(query)),
                  ),
                  data: (List<LibraryItem> data) {
                    if (data.isEmpty) {
                      return AppEmptyState(
                        icon: AppIcons.folderOpen,
                        title: uiText('Bu klasör boş'),
                        message: uiText(
                          'Yeni bir defter ya da alt klasör ekleyerek başla.',
                        ),
                        actionLabel: uiText('Yeni ekle'),
                        onAction: _openNewMenu,
                      );
                    }
                    return LibraryItemGrid(
                      items: data,
                      onOpen: (LibraryItem item) =>
                          openLibraryItem(context, ref, item),
                      onFavorite: (LibraryItem item) =>
                          toggleFavoriteItem(context, ref, item),
                      onMenu: (LibraryItem item, BuildContext anchor) =>
                          _openCardMenu(item, anchor),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FolderTitle extends StatelessWidget {
  const _FolderTitle({
    required this.title,
    required this.breadcrumb,
    required this.wide,
  });

  final String title;
  final String breadcrumb;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          breadcrumb,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.xs.copyWith(
            fontWeight: FontWeight.w500,
            color: p.textMuted,
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: (wide ? AppTypography.display : AppTypography.xl).copyWith(
              color: p.text,
            ),
          ),
        ),
      ],
    );
  }
}
