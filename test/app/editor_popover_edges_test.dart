import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/widgets/app_popover.dart';
import 'package:x_notebook/app/widgets/app_popover_arrow.dart';

void main() {
  testWidgets('SafeArea içindeki uzun menü görev çubuğunun üstünde biter', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 500);
    tester.view.padding = const FakeViewPadding(bottom: 64);
    tester.view.viewPadding = const FakeViewPadding(bottom: 64);
    addTearDown(tester.view.reset);
    const last = Key('last');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => showAppPopover(
                  context,
                  anchorContext: context,
                  direction: AppPopoverDirection.belowAnchor,
                  builder: (_, close) => const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: 700),
                      SizedBox(key: last, height: 48, width: 100),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(last));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.byKey(last)).dy, lessThanOrEqualTo(436));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
  });

  for (final above in [false, true]) {
    testWidgets('Menü kenarda düğmeye bakar ve kapanır (üstte $above)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(210, 280);
      addTearDown(tester.view.reset);
      const card = Key('menu');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: above ? Alignment.bottomRight : Alignment.topLeft,
              child: Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => showAppPopover(
                    context,
                    anchorContext: context,
                    direction: AppPopoverDirection.belowAnchor,
                    showArrow: true,
                    builder: (_, close) =>
                        const SizedBox(key: card, width: 320, height: 160),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final button = find.byType(IconButton);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.byKey(card));
      final anchor = tester.getRect(button);
      final arrow = tester.getRect(find.byType(AppPopoverArrow));
      expect(rect.left, 8);
      expect(rect.right, 202);
      expect(rect.overlaps(anchor), isFalse);
      expect(arrow.center.dx, closeTo(anchor.center.dx, 8));
      expect(
        above ? arrow.bottom : arrow.top,
        closeTo(above ? anchor.top : anchor.bottom, 1),
      );
      if (above) {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      } else {
        await tester.tapAt(const Offset(180, 260));
      }
      await tester.pumpAndSettle();
      expect(find.byKey(card), findsNothing);
    });
  }
}
