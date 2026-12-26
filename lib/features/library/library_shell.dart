import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/limen_theme.dart';
import '../../app/routes.dart';
import '../../app/widgets/document_tab_bar.dart';
import '../../data/database/app_database.dart';
import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import 'library_rail.dart';
import 'library_section.dart';

/// S02/S03/S06/S15/S24 ortak kabuğu: üst sekme çubuğu, geniş ray ve dar
/// düzende çekmece. İçerik ekran tarafından verilir.
class LibraryShell extends ConsumerWidget {
  const LibraryShell({
    super.key,
    required this.section,
    required this.child,
    this.activeRail = true,
  });

  final LibrarySection section;
  final Widget child;
  final bool activeRail;

  Future<void> openDocument(
    BuildContext context,
    WidgetRef ref,
    String documentId, {
    String? pageId,
  }) async {
    await ref.read(tabRepositoryProvider).open(documentId, pageId: pageId);
    if (!context.mounted) return;
    await Navigator.of(context).pushNamed(AppRoutes.editor(documentId));
  }

  Future<void> _selectTab(
    BuildContext context,
    WidgetRef ref,
    String documentId,
  ) async {
    await ref.read(tabRepositoryProvider).activate(documentId);
    if (!context.mounted) return;
    await Navigator.of(context).pushNamed(AppRoutes.editor(documentId));
  }

  Future<void> _closeTab(WidgetRef ref, String documentId) async {
    await ref.read(tabRepositoryProvider).close(documentId);
  }

  Future<void> _createNotebookAndOpen(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final DocumentRow? created = await Navigator.of(context)
        .pushNamed<DocumentRow>(AppRoutes.templates);
    if (created == null || !context.mounted) return;
    await Navigator.of(context).pushNamed(AppRoutes.editor(created.id));
  }

  void _goHome(BuildContext context) {
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette p = context.palette;
    final classic = ref.watch(limenThemeProvider) == LimenTheme.classic;
    final List<OpenTabView> tabs =
        ref.watch(openTabsProvider).valueOrNull ?? const <OpenTabView>[];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= AppLayout.breakpointExpanded;
        return Scaffold(
          backgroundColor: p.bg,
          drawer: wide || !activeRail
              ? null
              : Drawer(
                  width: 280,
                  backgroundColor: p.surface,
                  child: SafeArea(child: LibraryRail(selected: section)),
                ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                DocumentTabBar(
                  tabs: tabs,
                  libraryContext: classic,
                  onHome: () => _goHome(context),
                  onSelect: (String id) => _selectTab(context, ref, id),
                  onClose: (String id) => _closeTab(ref, id),
                  onNewTab: () => _createNotebookAndOpen(context, ref),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (wide && activeRail) ...<Widget>[
                        SizedBox(
                          width: AppLayout.railWidth,
                          child: LibraryRail(selected: section),
                        ),
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: p.border,
                        ),
                      ],
                      Expanded(child: child),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
