import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/data/database/app_database.dart';
import 'package:x_notebook/data/models/library_models.dart';
import 'package:x_notebook/data/repositories/document_repository.dart';
import 'package:x_notebook/data/repositories/page_repository.dart';
import 'package:x_notebook/features/editor/editor_controller.dart';
import 'package:x_notebook/features/editor/editor_providers.dart';

import 'app_pump.dart';

void configureMotionTestDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
}

/// İki sayfalı bir defter açar ve ilk sayfayı döndürür.
Future<PageRow> seedTwoPageNotebook(AppDatabase db, String title) async {
  final DocumentRepository docs = DocumentRepository(db, clock: () => testNowMs);
  final PageRepository pages = PageRepository(db, clock: () => testNowMs);
  final DocumentRow doc = await docs.createNotebook(
    CreateNotebookInput(title: title),
  );
  final PageRow first = (await pages.getPages(doc.id)).single;
  await pages.insertPage(doc.id, anchor: PageAnchor.append);
  return first;
}

Future<void> openEditorFromCard(WidgetTester tester, String docId) async {
  await tester.tap(find.byKey(ValueKey<String>('doc-card-$docId')));
  await pumpUntil(
    tester,
    () async =>
        find.byKey(const ValueKey<String>('canvas-view-transform')).evaluate().isNotEmpty,
    reason: 'editör açılmadı',
  );
  await tester.pumpAndSettle();
}

EditorController controllerFor(WidgetTester tester, String pageId) {
  final BuildContext context = tester.element(
    find.byKey(const ValueKey<String>('canvas-view-transform')),
  );
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  return container.read(
    editorControllerProvider(EditorArgs(pageId: pageId)).notifier,
  );
}
