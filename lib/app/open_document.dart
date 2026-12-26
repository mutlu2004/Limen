import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/app_database.dart';
import 'providers.dart';
import 'routes.dart';

/// Belgeyi sekme politikasına göre açıp editöre gider.
///
/// `app_settings.open_as_tabs = 1` ise belge yeni/mevcut sekmesinde açılır,
/// diğer sekmeler korunur. Kapalıysa diğer sekmeler kapanır ve belge tek etkin
/// sekme olur. `initialPageId` verilirse sekmenin son sayfası olarak yazılır.
Future<void> openDocumentInEditor(
  BuildContext context,
  WidgetRef ref,
  String documentId, {
  String? initialPageId,
  bool replace = false,
}) async {
  AppSettingsRow? settings;
  try {
    settings = await ref.read(settingsRepositoryProvider).get();
  } catch (_) {
    settings = null;
  }
  final tabs = ref.read(tabRepositoryProvider);
  if ((settings?.openAsTabs ?? 0) == 1) {
    await tabs.open(documentId, pageId: initialPageId);
  } else {
    await tabs.openExclusive(documentId, pageId: initialPageId);
  }
  if (!context.mounted) return;
  if (replace) {
    await Navigator.of(context)
        .pushReplacementNamed(AppRoutes.editor(documentId));
  } else {
    await Navigator.of(context).pushNamed(AppRoutes.editor(documentId));
  }
}
