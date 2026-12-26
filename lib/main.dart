import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'app/ui_font.dart';
import 'app/limen_theme.dart';
import 'app/editor_system_bars.dart';
import 'core/jobs/cleanup_worker.dart';
import 'core/perf/frame_stats.dart';
import 'data/database/app_database.dart';
import 'data/repositories/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode) {
    FrameStatsCollector().start();
  }
  final String schemaSql = await rootBundle.loadString('replica/schema.sql');
  final Directory documents = await getApplicationDocumentsDirectory();
  final bars = await EditorBarsPreference.open(documents);
  final fonts = await UiFonts.open(documents);
  final colors = await LimenThemes.open(documents);
  final File dbFile = File(p.join(documents.path, 'x_notebook.sqlite'));
  final Directory mediaRoot = Directory(p.join(documents.path, 'media'));
  final Directory exportRoot = Directory(p.join(documents.path, 'exports'));
  final AppDatabase database = AppDatabase(
    AppDatabase.fileExecutor(dbFile),
    schemaSql: schemaSql,
    initialLocale:
        WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'tr'
        ? 'tr'
        : 'en',
  );
  // Açılış temizliği: 30 günü geçen çöp, yetim medya ve arama satırları.
  // Hata uygulamayı açmaktan alıkoymaz.
  try {
    await CleanupWorker(database, mediaRoot: mediaRoot).run();
  } catch (error) {
    debugPrint('Açılış temizliği atlandı: $error');
  }
  final settings = await SettingsRepository(database).get();
  runApp(
    ProviderScope(
      overrides: <Override>[
        hideEditorBarsProvider.overrideWith((ref) => bars),
        uiFontsProvider.overrideWith((ref) => fonts),
        limenThemeProvider.overrideWith((ref) => colors),
        appDatabaseProvider.overrideWithValue(database),
        mediaRootProvider.overrideWithValue(mediaRoot),
        exportRootProvider.overrideWithValue(exportRoot),
      ],
      child: XNotebookApp(initialLocale: settings.locale),
    ),
  );
}
