import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/widgets/document_tab_bar.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/design_system/app_tokens.dart';
import 'package:x_notebook/design_system/icons/app_icons.dart';
import 'package:x_notebook/features/editor/editor_state.dart';
import 'package:x_notebook/features/editor/editor_toolbar.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Editör ikonları ve sekmeler — $brightness', (tester) async {
      final palette = brightness == Brightness.dark
          ? AppPalette.dark
          : AppPalette.light;
      String active = 'A';
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, extensions: [palette]),
          home: Scaffold(
            body: Column(
              children: [
                StatefulBuilder(
                  builder: (context, update) => DocumentTabBar(
                    tabs: [
                      for (final id in ['A', 'B'])
                        OpenTabView(
                          documentId: id,
                          title: id,
                          position: id == 'A' ? 0 : 1,
                          pageId: null,
                          isActive: id == active,
                          openedAt: 0,
                        ),
                    ],
                    activeDocumentId: active,
                    onSelect: (id) => update(() => active = id),
                    onDocumentMenu: (_, _) {},
                    onClose: (_) {},
                    onHome: () {},
                    onNewTab: () {},
                  ),
                ),
                EditorToolbar(
                  sidebarOpen: true,
                  onToggleSidebar: () {},
                  searchOpen: false,
                  onSearch: () {},
                  showSearch: false,
                  showShare: false,
                  toolbarItems: const [
                    'lasso',
                    'pen',
                    'eraser',
                    'text',
                    'shapes',
                    'laser',
                  ],
                  activeTool: EditorTool.pen,
                  onToolSelected: (_) {},
                  onToolUnavailable: (_) {},
                  onToolOptions: (_, _) {},
                  onAddPage: null,
                  onShare: null,
                  onMore: () {},
                  onToggleFullscreen: () {},
                  addPageKey: const Key('add'),
                  moreKey: const Key('more'),
                  shareKey: const Key('share'),
                ),
              ],
            ),
          ),
        ),
      );
      Finder icon(AppIconId id) =>
          find.byWidgetPredicate((w) => w is AppIcon && w.id == id);
      final arrows = icon(AppIconId.chevronDown);
      await tester.pumpAndSettle();
      expect(arrows, findsNWidgets(3));
      for (int i = 0; i < 3; i++) {
        expect(tester.getSize(arrows.at(i)), const Size.square(18));
      }
      expect(
        tester.getCenter(arrows.at(1)).dy,
        tester.getCenter(arrows.at(2)).dy,
      );
      expect(
        tester.widget<AppIcon>(icon(AppIconId.pen)).color,
        palette.activeText,
      );
      Color? tint(AppIconId id) => IconTheme.of(tester.element(icon(id))).color;
      expect(tint(AppIconId.sidebar), palette.activeText);
      expect(tint(AppIconId.more), palette.chromeMuted);
      expect(
        tint(AppIconId.newPage),
        palette.chromeMuted.withValues(alpha: 0.38),
      );
      for (final width in [390.0, 1100.0]) {
        tester.view.physicalSize = Size(width, 844);
        await tester.pumpAndSettle();
        final next = active == 'A' ? 'B' : 'A';
        await tester.ensureVisible(find.text(next));
        await tester.pumpAndSettle();
        await tester.tap(find.text(next));
        await tester.pumpAndSettle();
        expect(active, next);
        expect(
          tester
              .widget<AppIcon>(icon(AppIconId.closeTab).at(next == 'A' ? 0 : 1))
              .active,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      }
    });
  }
}
