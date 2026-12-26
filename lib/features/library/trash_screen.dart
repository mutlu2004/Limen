import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../../app/widgets/app_popover.dart';
import '../settings/settings_drawer.dart';
import 'library_actions.dart';
import 'library_dialogs.dart';
import 'library_shell.dart';
import 'library_section.dart';
import 'library_widgets.dart';
import '../../design_system/app_icons.dart';

/// S06 — Çöp: dolu/boş durum, filtre, sıralama, seçim, geri al, kalıcı sil, boşalt.
class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  LibrarySort _sort = LibrarySort.date;
  TrashFilter _filter = TrashFilter.any;
  bool _selectionMode = false;
  bool _busy = false;
  final Set<String> _selectedIds = <String>{};

  void _toggleSelection(String id) {
    setState(() {
      if (!_selectedIds.add(id)) _selectedIds.remove(id);
    });
  }

  Future<void> _openItemMenu(TrashItem item, BuildContext anchor) async {
    if (_selectionMode) {
      _toggleSelection(item.id);
      return;
    }
    final TrashCardAction? action = await showTrashCardMenu(
      context,
      anchor,
      item,
    );
    if (action == null || !mounted) return;
    switch (action) {
      case TrashCardAction.restore:
        await _restoreItems(<TrashItem>[item]);
      case TrashCardAction.deleteForever:
        await _purgeItems(<TrashItem>[item]);
    }
  }

  Future<void> _restoreItems(List<TrashItem> items) async {
    if (items.isEmpty || _busy) return;
    try {
      for (final TrashItem item in items) {
        await ref.read(trashRepositoryProvider).restoreItem(item);
      }
      if (!mounted) return;
      setState(() {
        _selectedIds.clear();
        _selectionMode = false;
      });
      showLibrarySnack(
        context,
        items.length == 1
            ? (isEnglish
                  ? '${items.single.title} restored.'
                  : '${items.single.title} geri alındı.')
            : (isEnglish
                  ? '${englishCount(items.length, 'item')} restored.'
                  : '${items.length} öğe geri alındı.'),
      );
    } catch (_) {
      if (mounted) {
        showLibrarySnack(
          context,
          uiText('Öğeler geri alınamadı. Tekrar dene.'),
          error: true,
        );
      }
    }
  }

  Future<void> _purgeItems(List<TrashItem> items) async {
    if (items.isEmpty || _busy) return;
    final bool confirmed = await showConfirmDialog(
      context,
      title: items.length == 1
          ? uiText('Kalıcı olarak silinsin mi?')
          : (isEnglish
                ? 'Permanently delete ${englishCount(items.length, 'item')}?'
                : '${items.length} öğe kalıcı olarak silinsin mi?'),
      message: items.length == 1
          ? (isEnglish
                ? '"${items.single.title}" will be permanently deleted. This cannot be undone.'
                : '"${items.single.title}" kalıcı olarak silinecek. Bu işlem geri alınamaz.')
          : uiText(
              'Seçilen öğeler kalıcı olarak silinecek. Bu işlem geri alınamaz.',
            ),
      confirmLabel: uiText('Kalıcı sil'),
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      for (final TrashItem item in items) {
        await ref.read(trashRepositoryProvider).purgeItem(item);
      }
      await ref.read(cleanupWorkerProvider).run();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _selectedIds.clear();
        _selectionMode = false;
      });
      showLibrarySnack(context, uiText('Kalıcı olarak silindi.'));
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showLibrarySnack(
        context,
        uiText('Kalıcı silinemedi. Tekrar dene.'),
        error: true,
      );
    }
  }

  Future<void> _emptyTrash(int count) async {
    if (count == 0 || _busy) return;
    final bool confirmed = await showConfirmDialog(
      context,
      title: uiText('Çöpü boşalt'),
      message: (isEnglish
          ? '${englishCount(count, 'item')} will be permanently deleted. This cannot be undone.'
          : '$count öğe kalıcı olarak silinecek. Bu işlem geri alınamaz.'),
      confirmLabel: uiText('Boşalt'),
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(trashRepositoryProvider).emptyTrash();
      await ref.read(cleanupWorkerProvider).run();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _selectedIds.clear();
        _selectionMode = false;
      });
      showLibrarySnack(context, uiText('Çöp boşaltıldı.'));
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showLibrarySnack(
        context,
        uiText('Çöp boşaltılamadı. Tekrar dene.'),
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final TrashQuery query = TrashQuery(filter: _filter, sort: _sort);
    final AsyncValue<List<TrashItem>> trash = ref.watch(trashProvider(query));
    final List<TrashItem> items = trash.valueOrNull ?? const <TrashItem>[];
    final List<TrashItem> selectedItems = items
        .where((TrashItem i) => _selectedIds.contains(i.id))
        .toList(growable: false);
    final bool wide =
        MediaQuery.sizeOf(context).width >= AppLayout.breakpointExpanded;

    return LibraryShell(
      section: LibrarySection.trash,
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
            Row(
              children: <Widget>[
                if (!wide)
                  AppIconButton(
                    icon: AppIcons.menu,
                    tooltip: uiText('Gezinme menüsünü aç'),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                if (!wide) const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            uiText('Çöp'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                (wide
                                        ? AppTypography.display
                                        : AppTypography.xl)
                                    .copyWith(color: p.text),
                          ),
                        ),
                        if (items.isNotEmpty) ...<Widget>[
                          const SizedBox(width: AppSpacing.sm),
                          AppBadge(
                            label: (isEnglish
                                ? englishCount(items.length, 'item')
                                : '${items.length} öğe'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                AppIconButton(
                  icon: AppIcons.settings,
                  tooltip: uiText('Ayarları aç'),
                  onPressed: () => showSettingsDrawer(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _buildToolbar(context, items.length, selectedItems, wide),
            const SizedBox(height: AppLayout.libraryGridTopGap - AppSpacing.md),
            Expanded(
              child: trash.when(
                loading: () => const LibraryGridSkeleton(count: 4),
                error: (Object error, StackTrace stack) => AppEmptyState(
                  icon: AppIcons.errorOutline,
                  title: uiText('Çöp açılamadı'),
                  message: uiText(
                    'Silinen öğeler okunamadı. Tekrar deneyebilirsin.',
                  ),
                  actionLabel: uiText('Tekrar dene'),
                  onAction: () => ref.invalidate(trashProvider(query)),
                ),
                data: (List<TrashItem> data) {
                  if (data.isEmpty) {
                    return AppEmptyState(
                      icon: AppIcons.delete,
                      title: uiText('Çöp boş'),
                      message: uiText(
                        'Çöpe attığın defterler ve klasörler burada bekler. 30 günü geçenler otomatik temizlenir.',
                      ),
                      actionLabel: uiText('Kitaplığa dön'),
                      onAction: () =>
                          Navigator.of(context)
                              .popUntil((Route<dynamic> r) => r.isFirst),
                    );
                  }
                  return TrashItemGrid(
                    items: data,
                    selectedIds: _selectedIds,
                    onOpen: (TrashItem item, BuildContext anchor) {
                      if (_selectionMode) {
                        _toggleSelection(item.id);
                      } else {
                        _openItemMenu(item, anchor);
                      }
                    },
                    onMenu: (TrashItem item, BuildContext anchor) {
                      if (_selectionMode) {
                        _toggleSelection(item.id);
                      } else {
                        _openItemMenu(item, anchor);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(
    BuildContext context,
    int totalCount,
    List<TrashItem> selectedItems,
    bool wide,
  ) {
    final bool compact = !wide || MediaQuery.sizeOf(context).width < 620;
    if (_selectionMode) {
      final Widget count = Semantics(
        liveRegion: true,
        child: Text(
          (isEnglish
              ? '${selectedItems.length} selected'
              : '${selectedItems.length} seçildi'),
          style: AppTypography.sm.copyWith(
            fontWeight: FontWeight.w600,
            color: context.palette.text,
          ),
        ),
      );
      final Widget restore = AppButton(
        label: uiText('Geri al'),
        icon: AppIcons.restore,
        variant: AppButtonVariant.secondary,
        onPressed: selectedItems.isEmpty || _busy
            ? null
            : () => _restoreItems(selectedItems),
      );
      final Widget purge = AppButton(
        label: uiText('Kalıcı sil'),
        icon: AppIcons.deleteForever,
        variant: AppButtonVariant.danger,
        onPressed: selectedItems.isEmpty || _busy
            ? null
            : () => _purgeItems(selectedItems),
      );
      final Widget cancel = AppIconButton(
        icon: AppIcons.close,
        tooltip: uiText('Seçimi bırak'),
        onPressed: () => setState(() {
          _selectionMode = false;
          _selectedIds.clear();
        }),
      );
      if (compact) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(children: <Widget>[count, const Spacer(), cancel]),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: <Widget>[restore, purge],
            ),
          ],
        );
      }
      return Row(
        children: <Widget>[
          count,
          const Spacer(),
          restore,
          const SizedBox(width: AppSpacing.xs),
          purge,
          const SizedBox(width: AppSpacing.xs),
          cancel,
        ],
      );
    }

    final Widget emptyButton = AppButton(
      label: uiText('Boşalt'),
      icon: AppIcons.deleteSweep,
      variant: AppButtonVariant.dangerGhost,
      loading: _busy,
      onPressed: totalCount == 0 || _busy
          ? null
          : () => _emptyTrash(totalCount),
    );
    final Widget filterButton = _TrashFilterButton(
      value: _filter,
      onChanged: (TrashFilter value) => setState(() {
        _filter = value;
        _selectedIds.clear();
      }),
    );
    final Widget sortButton = SortMenuButton(
      value: _sort,
      onChanged: (LibrarySort value) => setState(() => _sort = value),
    );
    final Widget selectButton = AppIconButton(
      icon: AppIcons.checkCircle,
      tooltip: uiText('Seç'),
      selected: _selectionMode,
      onPressed: totalCount == 0
          ? null
          : () => setState(() {
              _selectionMode = true;
              _selectedIds.clear();
            }),
    );

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(children: <Widget>[emptyButton, const Spacer(), selectButton]),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: <Widget>[
              Expanded(child: filterButton),
              const SizedBox(width: AppSpacing.xs),
              sortButton,
            ],
          ),
        ],
      );
    }

    return Row(
      children: <Widget>[
        emptyButton,
        const Spacer(),
        filterButton,
        const SizedBox(width: AppSpacing.xs),
        sortButton,
        const SizedBox(width: AppSpacing.xs),
        selectButton,
      ],
    );
  }
}

class _TrashFilterButton extends StatefulWidget {
  const _TrashFilterButton({required this.value, required this.onChanged});

  final TrashFilter value;
  final ValueChanged<TrashFilter> onChanged;

  @override
  State<_TrashFilterButton> createState() => _TrashFilterButtonState();
}

class _TrashFilterButtonState extends State<_TrashFilterButton> {
  final GlobalKey _anchorKey = GlobalKey();

  Future<void> _open() async {
    final BuildContext? anchor = _anchorKey.currentContext;
    if (anchor == null) return;
    TrashFilter? selected;
    await showAppPopover(
      context,
      anchorContext: anchor,
      width: 232,
      builder: (BuildContext popContext, VoidCallback dismiss) {
        return AppPopoverSurface(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppMenuSectionLabel(uiText('Türe göre süz')),
              for (final TrashFilter filter in TrashFilter.values)
                AppMenuRow(
                  label: filter.label,
                  selected: filter == widget.value,
                  trailingIcon: filter == widget.value ? AppIcons.check : null,
                  onTap: () {
                    selected = filter;
                    dismiss();
                  },
                ),
            ],
          ),
        );
      },
    );
    if (selected != null && selected != widget.value) {
      widget.onChanged(selected!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppButton(
      key: _anchorKey,
      label: widget.value.label,
      icon: AppIcons.filterList,
      trailingIcon: AppIcons.expandMore,
      variant: AppButtonVariant.secondary,
      onPressed: _open,
      semanticLabel: (isEnglish
          ? 'Type filter: ${widget.value.label}'
          : 'Tür filtresi: ${widget.value.label}'),
    );
  }
}
