/// Çevrimdışı SQLite veritabanı (Drift) — şema `replica/schema.sql`'den gelir.
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'schema_splitter.dart';
import 'tables.dart';

export 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: <Type>[
    Templates,
    MediaFiles,
    Folders,
    Documents,
    Pages,
    PageObjects,
    OutlineEntries,
    Recordings,
    OpenTabs,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e, {required this.schemaSql, this.initialLocale = 'tr'});

  /// Uygulama açılışında `rootBundle` ile okunan DDL ve tohum verileri.
  final String schemaSql;
  final String initialLocale;

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      for (final String statement in splitSqlStatements(schemaSql)) {
        await customStatement(statement);
      }
      if (initialLocale == 'en') {
        await customStatement(
          "UPDATE app_settings SET locale = 'en', display_name = 'Local User' WHERE id = 1",
        );
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Dosya tabanlı bağlantı: WAL, NORMAL senkronizasyon, 5 sn kilit bekleme.
  static QueryExecutor fileExecutor(File file) {
    return NativeDatabase(
      file,
      setup: (db) {
        db.execute('PRAGMA foreign_keys = ON');
        db.execute('PRAGMA journal_mode = WAL');
        db.execute('PRAGMA synchronous = NORMAL');
        db.execute('PRAGMA busy_timeout = 5000');
      },
    );
  }

  /// Testler için bellek içi bağlantı (aynı PRAGMA'lar).
  static QueryExecutor memoryExecutor() {
    return NativeDatabase.memory(
      setup: (db) {
        db.execute('PRAGMA foreign_keys = ON');
        db.execute('PRAGMA journal_mode = WAL');
        db.execute('PRAGMA synchronous = NORMAL');
        db.execute('PRAGMA busy_timeout = 5000');
      },
    );
  }
}
