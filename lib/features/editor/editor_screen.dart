import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/open_document.dart';
import '../../app/providers.dart';
import '../../app/editor_system_bars.dart';
import '../../app/routes.dart';
import '../../app/widgets/app_popover.dart';
import '../../app/widgets/document_tab_bar.dart';
import '../../data/database/app_database.dart';
import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../pdf/share_export_popover.dart';
import 'document_settings_drawer.dart';
import 'editor_providers.dart';
import 'editor_workspace.dart';
import 'fullscreen_chrome.dart';
import '../../design_system/app_icons.dart' as legacy;
import '../../design_system/icons/app_icons.dart';

/// S10 — Belge görünümü: üst sekme çubuğu + araç çubuğu + sayfa çalışma alanı.
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key, required this.documentId});

  final String documentId;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  ProviderSubscription<AsyncValue<List<PageRow>>>? _pagesSubscription;
  String? _activePageId;
  String? _pendingPageId;
  bool _initialResolved = false;
  bool _resolvingInitial = false;
  bool _searchOpen = false;

  /// Tek tık tam ekran (odak modu): üst çubuklar ve sağ dikey araç kapsülü
  /// ekrandan çıkar; yalnızca kâğıt, teker tetikleyicisi ve çıkış düğmesi kalır.
  bool isFullscreenMode = false;

  void _setFullscreenMode(bool value) {
    if (isFullscreenMode == value) return;
    setState(() {
      isFullscreenMode = value;
      if (value) _searchOpen = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _pagesSubscription = ref.listenManual<AsyncValue<List<PageRow>>>(
      pagesProvider(widget.documentId),
      (AsyncValue<List<PageRow>>? previous, AsyncValue<List<PageRow>> next) {
        final List<PageRow>? pages = next.valueOrNull;
        if (pages == null) return;
        _onPagesChanged(pages);
      },
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _pagesSubscription?.close();
    super.dispose();
  }

  Future<void> _markOpened(String pageId) async {
    try {
      await ref
          .read(documentRepositoryProvider)
          .touchOpened(widget.documentId, pageId: pageId);
    } catch (_) {
      // Sekme/son sayfa kaydı başarısız olsa da düzenleme devam eder.
    }
  }

  void _onPagesChanged(List<PageRow> pages) {
    if (!mounted) return;
    if (!_initialResolved) {
      unawaited(_resolveInitial(pages));
      return;
    }
    final String? pending = _pendingPageId;
    if (pending != null && pages.any((PageRow p) => p.id == pending)) {
      _pendingPageId = null;
      if (_activePageId != pending) {
        setState(() => _activePageId = pending);
      }
      unawaited(_markOpened(pending));
      return;
    }
    if (pages.isEmpty) {
      if (_activePageId != null) {
        setState(() => _activePageId = null);
      }
      return;
    }
    final String? active = _activePageId;
    if (active == null) {
      final String first = pages.first.id;
      setState(() => _activePageId = first);
      unawaited(_markOpened(first));
      return;
    }
    if (!pages.any((PageRow p) => p.id == active) && pending == null) {
      final String first = pages.first.id;
      setState(() => _activePageId = first);
      unawaited(_markOpened(first));
    }
  }

  Future<void> _resolveInitial(List<PageRow> pages) async {
    if (_resolvingInitial) return;
    _resolvingInitial = true;
    String? tabPageId;
    try {
      tabPageId =
          (await ref.read(tabRepositoryProvider).getTab(widget.documentId))
              ?.pageId;
    } catch (_) {
      tabPageId = null;
    }
    if (!mounted) return;
    _resolvingInitial = false;
    _initialResolved = true;
    String? chosen;
    final String? pending = _pendingPageId;
    if (pending != null && pages.any((PageRow p) => p.id == pending)) {
      chosen = pending;
      _pendingPageId = null;
    } else if (tabPageId != null &&
        pages.any((PageRow p) => p.id == tabPageId)) {
      chosen = tabPageId;
    } else if (pages.isNotEmpty) {
      chosen = pages.first.id;
    }
    if (chosen != null) {
      setState(() => _activePageId = chosen);
      unawaited(_markOpened(chosen));
    } else if (_activePageId != null) {
      setState(() => _activePageId = null);
    }
  }

  void _selectPage(String? pageId) {
    if (!mounted) return;
    if (pageId == null) {
      setState(() {
        _activePageId = null;
        _pendingPageId = null;
      });
      return;
    }
    final List<PageRow>? pages = ref
        .read(pagesProvider(widget.documentId))
        .valueOrNull;
    final bool exists = pages?.any((PageRow p) => p.id == pageId) ?? false;
    setState(() {
      _activePageId = pageId;
      _pendingPageId = exists ? null : pageId;
    });
    if (exists) unawaited(_markOpened(pageId));
  }

  void _goHome() {
    Navigator.of(context).popUntil(
      (Route<dynamic> route) =>
          route.isFirst || route.settings.name == AppRoutes.library,
    );
  }

  Future<void> _selectTab(String documentId) async {
    if (documentId == widget.documentId) return;
    await ref.read(tabRepositoryProvider).activate(documentId);
    if (!mounted) return;
    await Navigator.of(context)
        .pushReplacementNamed(AppRoutes.editor(documentId));
  }

  Future<void> _closeTab(String documentId) async {
    await ref.read(tabRepositoryProvider).close(documentId);
    if (!mounted) return;
    if (documentId == widget.documentId) _goHome();
  }

  Future<void> _newTab() async {
    final DocumentRow? created = await Navigator.of(context)
        .pushNamed<DocumentRow>(AppRoutes.templates);
    if (created == null || !mounted) return;
    await openDocumentInEditor(context, ref, created.id, replace: true);
  }

  Future<void> _openDocumentMenu(String documentId, BuildContext anchor) async {
    bool openSettings = false;
    bool goHome = false;
    bool toggleReadOnly = false;
    bool shareExport = false;
    bool openSearch = false;
    final bool readOnly = ref.read(editorReadOnlyProvider);
    await showAppPopover(
      context,
      anchorContext: anchor,
      width: 252,
      direction: AppPopoverDirection.belowAnchor,
      showArrow: true,
      builder: (BuildContext popContext, VoidCallback dismiss) {
        return AppPopoverSurface(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppMenuRow(
                key: const ValueKey<String>('document-search'),
                appIcon: AppIconId.search,
                label: uiText('Belgede ara'),
                onTap: () {
                  openSearch = true;
                  dismiss();
                },
              ),
              AppMenuRow(
                icon: legacy.AppIcons.settings,
                label: uiText('Belge ayarları'),
                showChevron: true,
                onTap: () {
                  openSettings = true;
                  dismiss();
                },
              ),
              AppMenuRow(
                key: const ValueKey<String>('document-readonly-toggle'),
                icon: readOnly ? legacy.AppIcons.edit : legacy.AppIcons.lock,
                label: readOnly
                    ? uiText('Düzenlemeye dön')
                    : uiText('Salt okunur görünüm'),
                onTap: () {
                  toggleReadOnly = true;
                  dismiss();
                },
              ),
              AppMenuRow(
                key: const ValueKey<String>('document-share-export'),
                appIcon: AppIconId.share,
                label: uiText('Paylaş ve dışa aktar'),
                onTap: () {
                  shareExport = true;
                  dismiss();
                },
              ),
              AppMenuRow(
                appIcon: AppIconId.home,
                label: uiText('Kitaplığa dön'),
                onTap: () {
                  goHome = true;
                  dismiss();
                },
              ),
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    if (openSearch) {
      setState(() => _searchOpen = true);
    } else if (toggleReadOnly) {
      ref.read(editorReadOnlyProvider.notifier).state = !ref.read(
        editorReadOnlyProvider,
      );
    } else if (openSettings) {
      await showDocumentSettingsDrawer(context);
    } else if (shareExport) {
      final DocumentRow? document = await ref
          .read(documentRepositoryProvider)
          .getDocument(documentId);
      if (document != null && mounted && anchor.mounted) {
        await showShareExportPopover(
          context,
          ref,
          document: document,
          anchorContext: anchor,
        );
      }
    } else if (goHome) {
      _goHome();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AsyncValue<DocumentRow?> docAsync = ref.watch(
      documentProvider(widget.documentId),
    );
    final AsyncValue<List<PageRow>> pagesAsync = ref.watch(
      pagesProvider(widget.documentId),
    );
    final List<OpenTabView> tabs =
        ref.watch(openTabsProvider).valueOrNull ?? const <OpenTabView>[];

    final DocumentRow? document = docAsync.valueOrNull;
    final List<PageRow>? pages = pagesAsync.valueOrNull;
    final bool failed =
        docAsync.hasError ||
        pagesAsync.hasError ||
        (!docAsync.isLoading && document == null) ||
        (document != null && document.deletedAt != null);
    final bool ready = !failed && document != null && pages != null;

    return EditorSystemBars(
      child: Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              FullscreenTopBarSlot(
                key: const ValueKey<String>('fullscreen-tab-bar-slot'),
                visible: !isFullscreenMode,
                child: DocumentTabBar(
                  tabs: tabs,
                  activeDocumentId: widget.documentId,
                  onHome: _goHome,
                  onSelect: _selectTab,
                  onClose: _closeTab,
                  onNewTab: _newTab,
                  onDocumentMenu: _openDocumentMenu,
                ),
              ),
              Expanded(
                child: failed
                    ? AppEmptyState(
                        icon: legacy.AppIcons.book,
                        title: uiText('Defter açılamadı'),
                        message: uiText(
                          'Bu defter bulunamadı ya da kaldırılmış olabilir.',
                        ),
                        actionLabel: uiText('Kitaplığa dön'),
                        onAction: _goHome,
                      )
                    : ready
                    ? EditorWorkspace(
                        document: document,
                        pages: pages,
                        activePageId: _activePageId,
                        onSelectPage: _selectPage,
                        searchOpen: _searchOpen,
                        onSearchOpenChanged: (bool open) {
                          if (!mounted) return;
                          setState(() => _searchOpen = open);
                        },
                        isFullscreenMode: isFullscreenMode,
                        onToggleFullscreen: () =>
                            _setFullscreenMode(!isFullscreenMode),
                      )
                    : const _EditorSkeleton(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorSkeleton extends StatelessWidget {
  const _EditorSkeleton();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      label: uiText('Belge yükleniyor'),
      liveRegion: true,
      child: ExcludeSemantics(
        child: Column(
          children: <Widget>[
            Container(height: AppLayout.toolbarHeight, color: p.chrome),
            Expanded(
              child: Container(
                color: p.canvas,
                alignment: Alignment.topCenter,
                padding: const EdgeInsets.only(top: AppSpacing.huge),
                child: Container(
                  width: 420,
                  height: 560,
                  decoration: BoxDecoration(
                    color: p.paper,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    boxShadow: context.cardShadow,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
