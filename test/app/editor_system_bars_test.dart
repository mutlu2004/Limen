import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/editor_system_bars.dart';

void main() {
  test('Sistem çubukları tercihi yeniden açılışta korunur', () async {
    final dir = await Directory.systemTemp.createTemp('x-bars-');
    addTearDown(() => dir.delete(recursive: true));
    final pref = await EditorBarsPreference.open(dir);
    await pref.toggle();
    final again = await EditorBarsPreference.open(dir);
    final container = ProviderContainer(
      overrides: [hideEditorBarsProvider.overrideWith((ref) => again)],
    );
    addTearDown(container.dispose);
    expect(container.read(hideEditorBarsProvider), isTrue);
    await again.toggle();
    expect(container.read(hideEditorBarsProvider), isFalse);
    pref.dispose();
  });

  testWidgets('Editör, klavye kapanışı ve kitaplığa dönüş', (tester) async {
    final modes = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setEnabledSystemUIMode') {
          modes.add(call.arguments as String);
        }
        return null;
      },
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditorSystemBars(child: SizedBox())),
      ),
    );
    expect(modes, isEmpty);
    await container.read(hideEditorBarsProvider.notifier).toggle();
    await tester.pumpAndSettle();
    expect(modes.single, 'SystemUiMode.immersiveSticky');
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    await tester.pump();
    tester.view.resetViewInsets();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(modes.length, 2);
    await tester.pumpWidget(const SizedBox());
    expect(modes.last, 'SystemUiMode.edgeToEdge');
  });
}
