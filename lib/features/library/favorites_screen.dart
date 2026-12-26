import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../settings/settings_drawer.dart';
import 'library_actions.dart';
import 'library_shell.dart';
import 'library_section.dart';
import 'library_widgets.dart';
import '../../design_system/app_icons.dart';

/// S03 — Sık kullanılanlar: yıldızlı belge ve klasörler.
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  Future<void> _openMenu(
    BuildContext context,
    WidgetRef ref,
    LibraryItem item,
    BuildContext anchor,
  ) async {
    LibraryCardAction? action;
    if (item is LibraryDocument) {
      action = await showDocumentCardMenu(context, anchor, item);
    } else if (item is LibraryFolder) {
      if (!context.mounted) return;
      action = await showFolderCardMenu(context, anchor, item);
    }
    if (action == null || !context.mounted) return;
    await handleCardMenuAction(context, ref, item, action);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette p = context.palette;
    const LibraryQuery query = LibraryQuery(
      favoritesOnly: true,
      allFolders: true,
    );
    final AsyncValue<List<LibraryItem>> favorites = ref.watch(
      libraryQueryProvider(query),
    );
    final List<LibraryItem> items =
        favorites.valueOrNull ?? const <LibraryItem>[];

    return LibraryShell(
      section: LibrarySection.favorites,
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
                if (MediaQuery.sizeOf(context).width <
                    AppLayout.breakpointExpanded) ...<Widget>[
                  AppIconButton(
                    icon: AppIcons.menu,
                    tooltip: uiText('Gezinme menüsünü aç'),
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                ],
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      uiText('Sık kullanılanlar'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.xl.copyWith(color: p.text),
                    ),
                  ),
                ),
                if (items.isNotEmpty) ...<Widget>[
                  Semantics(
                    liveRegion: true,
                    child: AppBadge(
                      label: (isEnglish
                          ? englishCount(items.length, 'item')
                          : '${items.length} öğe'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                AppIconButton(
                  icon: AppIcons.settings,
                  tooltip: uiText('Ayarları aç'),
                  onPressed: () => showSettingsDrawer(context),
                ),
              ],
            ),
            const SizedBox(height: AppLayout.libraryGridTopGap),
            Expanded(
              child: favorites.when(
                loading: () => const LibraryGridSkeleton(count: 3),
                error: (Object error, StackTrace stack) => AppEmptyState(
                  icon: AppIcons.errorOutline,
                  title: uiText('Sık kullanılanlar açılamadı'),
                  message: uiText(
                    'Yıldızlı öğeler okunamadı. Tekrar deneyebilirsin.',
                  ),
                  actionLabel: uiText('Tekrar dene'),
                  onAction: () => ref.invalidate(libraryQueryProvider(query)),
                ),
                data: (List<LibraryItem> data) {
                  if (data.isEmpty) {
                    return AppEmptyState(
                      icon: AppIcons.star,
                      title: uiText('Henüz favorin yok'),
                      message: uiText(
                        'Bir defterin ya da klasörün yıldızına dokun; burada hemen görünsün.',
                      ),
                      actionLabel: uiText('Kitaplığa göz at'),
                      onAction: () =>
                          Navigator.of(context)
                              .popUntil((Route<dynamic> r) => r.isFirst),
                    );
                  }
                  return LibraryItemGrid(
                    items: data,
                    onOpen: (LibraryItem item) =>
                        openLibraryItem(context, ref, item),
                    onFavorite: (LibraryItem item) =>
                        toggleFavoriteItem(context, ref, item),
                    onMenu: (LibraryItem item, BuildContext anchor) =>
                        _openMenu(context, ref, item, anchor),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
