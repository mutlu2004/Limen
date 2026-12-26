import 'dart:io';

import 'package:x_notebook/data/database/app_database.dart';

String loadSchemaSql() => File('replica/schema.sql').readAsStringSync();

AppDatabase createMemoryDatabase({String? schemaSql}) {
  return AppDatabase(
    AppDatabase.memoryExecutor(),
    schemaSql: schemaSql ?? loadSchemaSql(),
  );
}
