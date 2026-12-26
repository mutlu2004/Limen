import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../settings/settings_drawer.dart';
import 'library_actions.dart';
import 'library_dialogs.dart';
import 'library_shell.dart';
import 'library_section.dart';
import 'library_widgets.dart';
import 'new_menu.dart';
import '../../design_system/app_icons.dart';

/// S02 — Kitaplık (Belgeler): ray, arama, sıralama, seçim, kart menüsü, yıldız.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final GlobalKey _newButtonKey = GlobalKey();
  LibrarySort _sort = LibrarySort.date;
  bool _selectionMode = false;
  final Set<String> _selectedIds = <String>{};

  Future<void> _openNewMenu() async {
    final BuildContext? anchor = _newButtonKey.currentContext;
    if (anchor == null) return;
    final NewMenuAction? action = await showNewMenu(
      context,
      anchorContext: anchor,
    );
    if (action == null || !mounted) return;
    await handleNewMenuAction(context, ref, action);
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
    await handleCardMenuAction(context, ref, item, action);
  }

  void _toggleSelection(String id) {
    setState(() {
      if (!_selectedIds.add(id)) _selectedIds.remove(id);
    });
  }

  void _toggleFavorite(LibraryItem item) {
    toggleFavoriteItem(context, ref, item);
  }

  Future<void> _openItem(LibraryItem item) async {
    if (_selectionMode) {
      _toggleSelection(item.id);
      return;
    }
    await openLibraryItem(context, ref, item);
  }

  Future<void> _trashSelected(List<LibraryItem> items) async {
    final List<LibraryItem> selected = items
        .where((LibraryItem item) => _selectedIds.contains(item.id))
        .toList(growable: false);
    if (selected.isEmpty) return;
    final List<String> docIds = selected
        .whereType<LibraryDocument>()
        .map((LibraryDocument d) => d.id)
        .toList(growable: false);
    final List<String> folderIds = selected
        .whereType<LibraryFolder>()
        .map((LibraryFolder f) => f.id)
        .toList(growable: false);
    try {
      if (docIds.isNotEmpty) {
        await ref.read(documentRepositoryProvider).trash(docIds);
      }
      for (final String id in folderIds) {
        await ref.read(folderRepositoryProvider).trash(id);
      }
      if (!mounted) return;
      setState(() {
        _selectedIds.clear();
        _selectionMode = false;
      });
      showUndoTrashSnack(
        context,
        (isEnglish
            ? '${englishCount(selected.length, 'item')} moved to trash'
            : '${selected.length} öğe çöpe taşındı'),
        () async {
          if (docIds.isNotEmpty) {
            await ref.read(documentRepositoryProvider).restore(docIds);
          }
          for (final String id in folderIds) {
            await ref.read(folderRepositoryProvider).restore(id);
          }
        },
      );
    } catch (_) {
      if (mounted) {
        showLibrarySnack(
          context,
          uiText('Seçilenler çöpe taşınamadı.'),
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final LibraryQuery query = LibraryQuery(sort: _sort);
    final AsyncValue<List<LibraryItem>> library = ref.watch(
      libraryQueryProvider(query),
    );

    return LibraryShell(
      section: LibrarySection.documents,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool wide =
              constraints.maxWidth >= AppLayout.breakpointExpanded;
          final List<LibraryItem> items =
              library.valueOrNull ?? const <LibraryItem>[];
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.libraryPaddingStart,
              AppSpacing.xl,
              AppLayout.libraryPaddingEnd,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Header(
                  wide: wide,
                  newButtonKey: _newButtonKey,
                  onNew: _openNewMenu,
                  onSearch: () =>
                      Navigator.of(context).pushNamed(AppRoutes.search),
                  onSettings: () => showSettingsDrawer(context),
                ),
                const SizedBox(height: AppSpacing.md),
                _Toolbar(
                  sort: _sort,
                  onSortChanged: (LibrarySort value) =>
                      setState(() => _sort = value),
                  selectionMode: _selectionMode,
                  selectedCount: _selectedIds.length,
                  canSelect: items.isNotEmpty,
                  onToggleSelectionMode: () => setState(() {
                    _selectionMode = !_selectionMode;
                    _selectedIds.clear();
                  }),
                  onTrashSelected: () => _trashSelected(items),
                ),
                const SizedBox(
                  height: AppLayout.libraryGridTopGap - AppSpacing.md,
                ),
                Expanded(
                  child: library.when(
                    loading: () => const LibraryGridSkeleton(count: 4),
                    error: (Object error, StackTrace stack) => AppEmptyState(
                      icon: AppIcons.errorOutline,
                      title: uiText('Kitaplık açılamadı'),
                      message: uiText(
                        'Kayıtlı defterler okunamadı. Tekrar deneyebilirsin.',
                      ),
                      actionLabel: uiText('Tekrar dene'),
                      onAction: () =>
                          ref.invalidate(libraryQueryProvider(query)),
                    ),
                    data: (List<LibraryItem> data) {
                      if (data.isEmpty) {
                        return AppEmptyState(
                          icon: AppIcons.book,
                          title: uiText('İlk defterin hazır'),
                          message: uiText(
                            'Bir not defteri oluştur, kareli sayfayla başla.',
                          ),
                          actionLabel: uiText('Yeni not'),
                          onAction: _openNewMenu,
                        );
                      }
                      return LibraryItemGrid(
                        items: data,
                        selectedIds: _selectedIds,
                        onOpen: _openItem,
                        onFavorite: _selectionMode ? null : _toggleFavorite,
                        onMenu: _selectionMode
                            ? null
                            : (LibraryItem item, BuildContext anchor) =>
                                  _openCardMenu(item, anchor),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.wide,
    required this.newButtonKey,
    required this.onNew,
    required this.onSearch,
    required this.onSettings,
  });

  final bool wide;
  final GlobalKey newButtonKey;
  final VoidCallback onNew;
  final VoidCallback onSearch;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Widget title = Semantics(
      header: true,
      child: Text(
        uiText('Belgeler'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: (wide ? AppTypography.display : AppTypography.xl).copyWith(
          color: p.text,
        ),
      ),
    );
    final Widget newButton = AppButton(
      key: newButtonKey,
      label: uiText('Yeni'),
      icon: AppIcons.plus,
      trailingIcon: AppIcons.expandMore,
      onPressed: onNew,
    );

    if (wide) {
      return Row(
        children: <Widget>[
          Expanded(child: title),
          AppIconButton(
            icon: AppIcons.search,
            tooltip: uiText('Kitaplıkta ara'),
            onPressed: onSearch,
          ),
          AppIconButton(
            icon: AppIcons.settings,
            tooltip: uiText('Ayarları aç'),
            onPressed: onSettings,
          ),
          const SizedBox(width: AppSpacing.xs),
          newButton,
        ],
      );
    }

    return Column(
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
            Expanded(child: title),
            AppIconButton(
              icon: AppIcons.search,
              tooltip: uiText('Kitaplıkta ara'),
              onPressed: onSearch,
            ),
            AppIconButton(
              icon: AppIcons.settings,
              tooltip: uiText('Ayarları aç'),
              onPressed: onSettings,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Align(alignment: Alignment.centerRight, child: newButton),
      ],
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.sort,
    required this.onSortChanged,
    required this.selectionMode,
    required this.selectedCount,
    required this.canSelect,
    required this.onToggleSelectionMode,
    required this.onTrashSelected,
  });

  final LibrarySort sort;
  final ValueChanged<LibrarySort> onSortChanged;
  final bool selectionMode;
  final int selectedCount;
  final bool canSelect;
  final VoidCallback onToggleSelectionMode;
  final VoidCallback onTrashSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (selectionMode) {
      return Row(
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              (isEnglish
                  ? '$selectedCount selected'
                  : '$selectedCount seçildi'),
              style: AppTypography.sm.copyWith(
                fontWeight: FontWeight.w600,
                color: p.text,
              ),
            ),
          ),
          const Spacer(),
          AppButton(
            label: uiText('Vazgeç'),
            variant: AppButtonVariant.ghost,
            onPressed: onToggleSelectionMode,
          ),
          const SizedBox(width: AppSpacing.xs),
          AppButton(
            label: uiText('Çöpe taşı'),
            icon: AppIcons.delete,
            variant: AppButtonVariant.danger,
            onPressed: selectedCount == 0 ? null : onTrashSelected,
          ),
        ],
      );
    }

    return Row(
      children: <Widget>[
        SortMenuButton(value: sort, onChanged: onSortChanged),
        const Spacer(),
        AppIconButton(
          icon: AppIcons.checkCircle,
          tooltip: uiText('Seç'),
          selected: selectionMode,
          onPressed: canSelect ? onToggleSelectionMode : null,
        ),
      ],
    );
  }
}
