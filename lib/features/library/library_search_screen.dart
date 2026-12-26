import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';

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

/// S24 — Kitaplık genel araması: başlıklar (belge + klasör), boş/sonuç yok/gecikme.
class LibrarySearchScreen extends ConsumerStatefulWidget {
  const LibrarySearchScreen({super.key});

  @override
  ConsumerState<LibrarySearchScreen> createState() =>
      _LibrarySearchScreenState();
}

class _LibrarySearchScreenState extends ConsumerState<LibrarySearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode(debugLabel: 'library-search');
  Timer? _debounce;
  String _query = '';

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
      setState(() => _query = '');
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      setState(() => _query = trimmed);
    });
  }

  void _clear() {
    _debounce?.cancel();
    _controller.clear();
    setState(() => _query = '');
    _focusNode.requestFocus();
  }

  Future<void> _openMenu(LibraryItem item, BuildContext anchor) async {
    LibraryCardAction? action;
    if (item is LibraryDocument) {
      action = await showDocumentCardMenu(context, anchor, item);
    } else if (item is LibraryFolder) {
      if (!mounted) return;
      action = await showFolderCardMenu(context, anchor, item);
    }
    if (action == null || !mounted) return;
    await handleCardMenuAction(context, ref, item, action);
    if (!mounted) return;
    ref.invalidate(librarySearchProvider(_query));
  }

  Future<void> _toggleFavorite(LibraryItem item) async {
    await toggleFavoriteItem(context, ref, item);
    if (!mounted) return;
    ref.invalidate(librarySearchProvider(_query));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String query = _query;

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
            Row(
              children: <Widget>[
                AppIconButton(
                  icon: AppIcons.arrowLeft,
                  tooltip: uiText('Geri'),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: AppSearchField(
                    controller: _controller,
                    focusNode: _focusNode,
                    autofocus: true,
                    hintText: uiText('Defter ve klasör başlıklarında ara'),
                    semanticLabel: uiText('Kitaplıkta ara'),
                    onChanged: _onChanged,
                    onSubmitted: (String value) {
                      _debounce?.cancel();
                      setState(() => _query = value.trim());
                    },
                    onClear: () {
                      _debounce?.cancel();
                      setState(() => _query = '');
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppIconButton(
                  icon: AppIcons.settings,
                  tooltip: uiText('Ayarları aç'),
                  onPressed: () => showSettingsDrawer(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Expanded(child: _buildBody(context, query, p)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, String query, AppPalette p) {
    if (query.isEmpty) {
      return AppEmptyState(
        icon: AppIcons.search,
        title: uiText('Aramaya hazır'),
        message: uiText(
          'Defter ve klasör adlarında tek seferde ara. Başlığın bir bölümünü yazman yeterli.',
        ),
      );
    }

    final AsyncValue<List<LibraryHit>> results = ref.watch(
      librarySearchProvider(query),
    );
    return results.when(
      loading: () => const LibraryGridSkeleton(count: 3),
      error: (Object error, StackTrace stack) => AppEmptyState(
        icon: AppIcons.errorOutline,
        title: uiText('Arama tamamlanamadı'),
        message: uiText('Başlıklar taranamadı. Tekrar deneyebilirsin.'),
        actionLabel: uiText('Tekrar dene'),
        onAction: () => ref.invalidate(librarySearchProvider(query)),
      ),
      data: (List<LibraryHit> data) {
        if (data.isEmpty) {
          return AppEmptyState(
            icon: AppIcons.searchOff,
            title: uiText('Sonuç bulunamadı'),
            message: (isEnglish
                ? 'No notebooks or folders match "$query".'
                : '"$query" ile eşleşen bir defter ya da klasör yok.'),
            actionLabel: uiText('Aramayı temizle'),
            onAction: _clear,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    uiText('Başlıklar'),
                    style: AppTypography.xl.copyWith(color: p.text),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Semantics(
                  liveRegion: true,
                  child: AppBadge(
                    label: (isEnglish
                        ? englishCount(data.length, 'result')
                        : '${data.length} sonuç'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Expanded(
              child: LibraryItemGrid(
                items: data,
                onOpen: (LibraryItem item) =>
                    openLibraryItem(context, ref, item),
                onFavorite: _toggleFavorite,
                onMenu: (LibraryItem item, BuildContext anchor) =>
                    _openMenu(item, anchor),
              ),
            ),
          ],
        );
      },
    );
  }
}
