import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/app/app.dart';
import 'package:x_notebook/app/providers.dart';
import 'package:x_notebook/data/database/app_database.dart';

import 'test_database.dart';
import 'test_fonts.dart';

final int testNowMs = DateTime(2026, 12, 23, 22, 41).millisecondsSinceEpoch;

Future<void> pumpLibraryApp(
  WidgetTester tester,
  AppDatabase db, {
  Size size = const Size(1440, 900),
  List<Override> overrides = const <Override>[],
  int Function()? clock,
  bool resumeOnLaunch = false,
}) async {
  await loadTestFonts();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock ?? () => testNowMs),
        ...overrides,
      ],
      child: XNotebookApp(resumeOnLaunch: resumeOnLaunch),
    ),
  );
  await pumpUi(tester);
}

Future<void> disposeLibraryApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await db.close();
  await tester.pump(const Duration(milliseconds: 10));
}

Future<void> pumpUi(WidgetTester tester, {int frames = 8}) async {
  for (int i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 25));
  }
}

Future<void> pumpUntil(
  WidgetTester tester,
  Future<bool> Function() condition, {
  int maxFrames = 120,
  String reason = 'koşul sağlanmadı',
}) async {
  for (int i = 0; i < maxFrames; i++) {
    if (await condition()) {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      return;
    }
    await tester.pump(const Duration(milliseconds: 25));
  }
  fail('Zaman aşımı: $reason');
}

AppDatabase newTestDatabase() => createMemoryDatabase();
