import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/limen_theme.dart';

import '../../app/widgets/app_popover.dart';
import '../../core/time/turkish_date_format.dart';
import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'folder_cover.dart';
import '../../design_system/app_icons.dart';

typedef LibraryMenuCallback = void Function(
  LibraryItem item,
  BuildContext anchor,
);
typedef TrashMenuCallback = void Function(TrashItem item, BuildContext anchor);

/// Sıralama düğmesi: `Tarih / Ad / Tür` popover'ı.
class SortMenuButton extends StatefulWidget {
  const SortMenuButton({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final LibrarySort value;
  final ValueChanged<LibrarySort> onChanged;
  final bool enabled;

  @override
  State<SortMenuButton> createState() => SortMenuButtonState();
}

class SortMenuButtonState extends State<SortMenuButton> {
  final GlobalKey _anchorKey = GlobalKey();

  Future<void> _open() async {
    final BuildContext? anchor = _anchorKey.currentContext;
    if (anchor == null) return;
    LibrarySort? selected;
    await showAppPopover(
      context,
      anchorContext: anchor,
      width: 216,
      builder: (BuildContext popContext, VoidCallback dismiss) {
        return AppPopoverSurface(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppMenuSectionLabel(uiText('Sırala')),
              for (final LibrarySort sort in LibrarySort.values)
                AppMenuRow(
                  label: sort.label,
                  selected: sort == widget.value,
                  trailingIcon: sort == widget.value ? AppIcons.check : null,
                  onTap: () {
                    selected = sort;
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
      icon: AppIcons.swapVertical,
      trailingIcon: AppIcons.expandMore,
      variant: AppButtonVariant.secondary,
      onPressed: widget.enabled ? _open : null,
      semanticLabel: (isEnglish
          ? 'Sort by: ${widget.value.label}'
          : 'Sıralama: ${widget.value.label}'),
    );
  }
}

/// Belge/klasör kart ızgarası. Kart menüsü tetikleyicinin bağlamını iletilir.
class LibraryItemGrid extends ConsumerWidget {
  const LibraryItemGrid({
    super.key,
    required this.items,
    required this.onOpen,
    this.onFavorite,
    this.onMenu,
    this.selectedIds = const <String>{},
  });

  final List<LibraryItem> items;
  final ValueChanged<LibraryItem> onOpen;
  final ValueChanged<LibraryItem>? onFavorite;
  final LibraryMenuCallback? onMenu;
  final Set<String> selectedIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tinted = ref.watch(limenThemeProvider) != LimenTheme.classic;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppLayout.libraryPaddingBottom),
      child: Wrap(
        spacing: AppSpacing.xl,
        runSpacing: AppSpacing.xxl,
        children: <Widget>[
          for (final LibraryItem item in items)
            SizedBox(
              width: AppLayout.docCardWidth,
              child: Builder(
                builder: (BuildContext anchorContext) {
                  final bool selected = selectedIds.contains(item.id);
                  switch (item) {
                    case LibraryDocument():
                      return AppDocumentCard(
                        tinted: tinted,
                        key: ValueKey<String>('doc-card-${item.id}'),
                        title: item.title,
                        timestamp: formatTurkishTimestamp(item.updatedAt),
                        favorite: item.isFavorite,
                        selected: selected,
                        cover: DocumentCover(
                          type: item.type,
                          coverKey: item.coverKey,
                        ),
                        onTap: () => onOpen(item),
                        onMenu: onMenu == null
                            ? null
                            : () => onMenu!(item, anchorContext),
                        onFavorite: onFavorite == null
                            ? null
                            : () => onFavorite!(item),
                      );
                    case LibraryFolder():
                      return AppDocumentCard(
                        tinted: tinted,
                        key: ValueKey<String>('folder-card-${item.id}'),
                        title: item.title,
                        timestamp: formatTurkishTimestamp(item.updatedAt),
                        favorite: item.isFavorite,
                        selected: selected,
                        cover: FolderCover(colorKey: item.colorKey),
                        onTap: () => onOpen(item),
                        onMenu: onMenu == null
                            ? null
                            : () => onMenu!(item, anchorContext),
                        onFavorite: onFavorite == null
                            ? null
                            : () => onFavorite!(item),
                        menuTooltip: uiText('Klasör seçenekleri'),
                      );
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Çöp kart ızgarası: soluk kapağa tıklayınca geri al / kalıcı sil seçenekleri.
class TrashItemGrid extends StatelessWidget {
  const TrashItemGrid({
    super.key,
    required this.items,
    required this.onOpen,
    required this.onMenu,
    this.selectedIds = const <String>{},
  });

  final List<TrashItem> items;
  final TrashMenuCallback onOpen;
  final TrashMenuCallback onMenu;
  final Set<String> selectedIds;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppLayout.libraryPaddingBottom),
      child: Wrap(
        spacing: AppSpacing.xl,
        runSpacing: AppSpacing.xxl,
        children: <Widget>[
          for (final TrashItem item in items)
            SizedBox(
              width: AppLayout.docCardWidth,
              child: Builder(
                builder: (BuildContext anchorContext) {
                  final bool selected = selectedIds.contains(item.id);
                  final Widget cover = item.isFolder
                      ? FolderCover(colorKey: item.colorKey)
                      : DocumentCover(
                          type: item.type ?? 'notebook',
                          coverKey: item.coverKey,
                        );
                  return AppDocumentCard(
                    key: ValueKey<String>('trash-card-${item.id}'),
                    title: item.title,
                    timestamp: formatTurkishTimestamp(item.deletedAt),
                    favorite: false,
                    selected: selected,
                    cover: Opacity(opacity: 0.72, child: cover),
                    onTap: () => onOpen(item, anchorContext),
                    onMenu: () => onMenu(item, anchorContext),
                    menuTooltip: uiText('Çöp seçenekleri'),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class LibraryGridSkeleton extends StatelessWidget {
  const LibraryGridSkeleton({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      label: uiText('Kitaplık yükleniyor'),
      liveRegion: true,
      child: ExcludeSemantics(
        child: Wrap(
          spacing: AppSpacing.xl,
          runSpacing: AppSpacing.xxl,
          children: List<Widget>.generate(count, (int index) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: AppLayout.docCardCoverWidth,
                  height: AppLayout.docCardCoverHeight,
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: 84,
                  height: 12,
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  width: 64,
                  height: 10,
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
