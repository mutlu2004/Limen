/// Drift tablo tanımları — `replica/schema.sql` ile birebir aynı ad ve sütunlar.
///
/// Şemayı oluşturan DDL yine `schema.sql`'dir (bkz. `AppDatabase.migration`);
/// bu sınıflar tip güvenli sorgular ve veri sınıfları için eşlemeyi sağlar.
library;

import 'package:drift/drift.dart';

@DataClassName('TemplateRow')
class Templates extends Table {
  @override
  String get tableName => 'templates';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get paperStyle => text()();
  TextColumn get paperSize => text().withDefault(const Constant('a4'))();
  TextColumn get paperColor => text().withDefault(const Constant('white'))();
  TextColumn get language => text().withDefault(const Constant('tr'))();
  TextColumn get orientation =>
      text().withDefault(const Constant('portrait'))();
  TextColumn get coverKey =>
      text().withDefault(const Constant('plain_brown'))();
  IntColumn get sortOrder => integer()();
  IntColumn get isBuiltin => integer().withDefault(const Constant(1))();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('MediaFileRow')
class MediaFiles extends Table {
  @override
  String get tableName => 'media_files';

  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get storagePath => text()();
  TextColumn get mimeType => text()();
  IntColumn get byteSize => integer()();
  TextColumn get sha256 => text().nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  IntColumn get durationMs => integer().nullable()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('FolderRow')
class Folders extends Table {
  @override
  String get tableName => 'folders';

  TextColumn get id => text()();
  TextColumn get parentId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get nameFolded => text()();
  TextColumn get colorKey => text().nullable()();
  TextColumn get coverKey => text().nullable()();
  IntColumn get isFavorite => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('DocumentRow')
class Documents extends Table {
  @override
  String get tableName => 'documents';

  TextColumn get id => text()();
  TextColumn get folderId => text().nullable()();
  TextColumn get type => text()();
  TextColumn get title => text()();
  TextColumn get titleFolded => text()();
  TextColumn get templateId => text().nullable()();
  TextColumn get coverKey =>
      text().withDefault(const Constant('plain_brown'))();
  TextColumn get paperColor => text().withDefault(const Constant('yellow'))();
  TextColumn get orientation =>
      text().withDefault(const Constant('portrait'))();
  TextColumn get language => text().withDefault(const Constant('tr'))();
  TextColumn get scrollDirection =>
      text().withDefault(const Constant('vertical'))();
  TextColumn get sourceMediaId => text().nullable()();
  IntColumn get isFavorite => integer().withDefault(const Constant(0))();
  IntColumn get lastOpenedAt => integer().nullable()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('PageRow')
class Pages extends Table {
  @override
  String get tableName => 'pages';

  TextColumn get id => text()();
  TextColumn get documentId => text()();
  IntColumn get position => integer()();
  TextColumn get backgroundKind =>
      text().withDefault(const Constant('template'))();
  TextColumn get templateId => text().nullable()();
  TextColumn get backgroundMediaId => text().nullable()();
  IntColumn get pdfPageIndex => integer().nullable()();
  RealColumn get width => real()();
  RealColumn get height => real()();
  IntColumn get rotation => integer().withDefault(const Constant(0))();
  IntColumn get isInfinite => integer().withDefault(const Constant(0))();
  IntColumn get isBookmarked => integer().withDefault(const Constant(0))();
  TextColumn get ocrState => text().withDefault(const Constant('pending'))();
  IntColumn get ocrUpdatedAt => integer().nullable()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('PageObjectRow')
class PageObjects extends Table {
  @override
  String get tableName => 'page_objects';

  TextColumn get id => text()();
  TextColumn get pageId => text()();
  TextColumn get parentId => text().nullable()();
  TextColumn get kind => text()();
  IntColumn get zIndex => integer()();
  RealColumn get x => real().withDefault(const Constant(0))();
  RealColumn get y => real().withDefault(const Constant(0))();
  RealColumn get width => real().withDefault(const Constant(0))();
  RealColumn get height => real().withDefault(const Constant(0))();
  RealColumn get rotation => real().withDefault(const Constant(0))();
  TextColumn get mediaId => text().nullable()();
  BlobColumn get ink => blob().nullable()();
  TextColumn get props => text().withDefault(const Constant('{}'))();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('OutlineEntryRow')
class OutlineEntries extends Table {
  @override
  String get tableName => 'outline_entries';

  TextColumn get id => text()();
  TextColumn get documentId => text()();
  TextColumn get pageId => text()();
  TextColumn get headingText => text().withDefault(const Constant(''))();
  IntColumn get position => integer()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('RecordingRow')
class Recordings extends Table {
  @override
  String get tableName => 'recordings';

  TextColumn get id => text()();
  TextColumn get documentId => text()();
  TextColumn get pageId => text().nullable()();
  TextColumn get mediaId => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  IntColumn get durationMs => integer()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('OpenTabRow')
class OpenTabs extends Table {
  @override
  String get tableName => 'open_tabs';

  TextColumn get documentId => text()();
  IntColumn get position => integer()();
  TextColumn get pageId => text().nullable()();
  RealColumn get scrollOffset => real().withDefault(const Constant(0))();
  IntColumn get isActive => integer().withDefault(const Constant(0))();
  IntColumn get openedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{documentId};
}

@DataClassName('AppSettingsRow')
class AppSettings extends Table {
  @override
  String get tableName => 'app_settings';

  IntColumn get id => integer()();
  TextColumn get displayName =>
      text().withDefault(const Constant('Yerel Kullanıcı'))();
  TextColumn get avatarInitial => text().nullable()();
  TextColumn get theme => text().withDefault(const Constant('system'))();
  TextColumn get locale => text().withDefault(const Constant('tr'))();
  IntColumn get quickResume => integer().withDefault(const Constant(1))();
  IntColumn get openAsTabs => integer().withDefault(const Constant(0))();
  IntColumn get alignObjects => integer().withDefault(const Constant(1))();
  TextColumn get toolbarItems => text()();
  TextColumn get toolStyles => text()();
  TextColumn get lassoFilter => text()();
  TextColumn get defaultTemplateId => text().nullable()();
  TextColumn get defaultCoverKey =>
      text().withDefault(const Constant('plain_brown'))();
  TextColumn get defaultPaperColor =>
      text().withDefault(const Constant('yellow'))();
  TextColumn get defaultLanguage => text().withDefault(const Constant('tr'))();
  TextColumn get defaultOrientation =>
      text().withDefault(const Constant('portrait'))();
  TextColumn get lastOpenedDocumentId => text().nullable()();
  TextColumn get lastOpenedPageId => text().nullable()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
