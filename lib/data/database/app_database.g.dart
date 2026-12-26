// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $TemplatesTable extends Templates
    with TableInfo<$TemplatesTable, TemplateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paperStyleMeta = const VerificationMeta(
    'paperStyle',
  );
  @override
  late final GeneratedColumn<String> paperStyle = GeneratedColumn<String>(
    'paper_style',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paperSizeMeta = const VerificationMeta(
    'paperSize',
  );
  @override
  late final GeneratedColumn<String> paperSize = GeneratedColumn<String>(
    'paper_size',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('a4'),
  );
  static const VerificationMeta _paperColorMeta = const VerificationMeta(
    'paperColor',
  );
  @override
  late final GeneratedColumn<String> paperColor = GeneratedColumn<String>(
    'paper_color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('white'),
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('tr'),
  );
  static const VerificationMeta _orientationMeta = const VerificationMeta(
    'orientation',
  );
  @override
  late final GeneratedColumn<String> orientation = GeneratedColumn<String>(
    'orientation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('portrait'),
  );
  static const VerificationMeta _coverKeyMeta = const VerificationMeta(
    'coverKey',
  );
  @override
  late final GeneratedColumn<String> coverKey = GeneratedColumn<String>(
    'cover_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('plain_brown'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isBuiltinMeta = const VerificationMeta(
    'isBuiltin',
  );
  @override
  late final GeneratedColumn<int> isBuiltin = GeneratedColumn<int>(
    'is_builtin',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    category,
    paperStyle,
    paperSize,
    paperColor,
    language,
    orientation,
    coverKey,
    sortOrder,
    isBuiltin,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<TemplateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('paper_style')) {
      context.handle(
        _paperStyleMeta,
        paperStyle.isAcceptableOrUnknown(data['paper_style']!, _paperStyleMeta),
      );
    } else if (isInserting) {
      context.missing(_paperStyleMeta);
    }
    if (data.containsKey('paper_size')) {
      context.handle(
        _paperSizeMeta,
        paperSize.isAcceptableOrUnknown(data['paper_size']!, _paperSizeMeta),
      );
    }
    if (data.containsKey('paper_color')) {
      context.handle(
        _paperColorMeta,
        paperColor.isAcceptableOrUnknown(data['paper_color']!, _paperColorMeta),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('orientation')) {
      context.handle(
        _orientationMeta,
        orientation.isAcceptableOrUnknown(
          data['orientation']!,
          _orientationMeta,
        ),
      );
    }
    if (data.containsKey('cover_key')) {
      context.handle(
        _coverKeyMeta,
        coverKey.isAcceptableOrUnknown(data['cover_key']!, _coverKeyMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('is_builtin')) {
      context.handle(
        _isBuiltinMeta,
        isBuiltin.isAcceptableOrUnknown(data['is_builtin']!, _isBuiltinMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TemplateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TemplateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      paperStyle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paper_style'],
      )!,
      paperSize: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paper_size'],
      )!,
      paperColor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paper_color'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      orientation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}orientation'],
      )!,
      coverKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_key'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isBuiltin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_builtin'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TemplatesTable createAlias(String alias) {
    return $TemplatesTable(attachedDatabase, alias);
  }
}

class TemplateRow extends DataClass implements Insertable<TemplateRow> {
  final String id;
  final String name;
  final String category;
  final String paperStyle;
  final String paperSize;
  final String paperColor;
  final String language;
  final String orientation;
  final String coverKey;
  final int sortOrder;
  final int isBuiltin;
  final int createdAt;
  final int updatedAt;
  const TemplateRow({
    required this.id,
    required this.name,
    required this.category,
    required this.paperStyle,
    required this.paperSize,
    required this.paperColor,
    required this.language,
    required this.orientation,
    required this.coverKey,
    required this.sortOrder,
    required this.isBuiltin,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['paper_style'] = Variable<String>(paperStyle);
    map['paper_size'] = Variable<String>(paperSize);
    map['paper_color'] = Variable<String>(paperColor);
    map['language'] = Variable<String>(language);
    map['orientation'] = Variable<String>(orientation);
    map['cover_key'] = Variable<String>(coverKey);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_builtin'] = Variable<int>(isBuiltin);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TemplatesCompanion toCompanion(bool nullToAbsent) {
    return TemplatesCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(category),
      paperStyle: Value(paperStyle),
      paperSize: Value(paperSize),
      paperColor: Value(paperColor),
      language: Value(language),
      orientation: Value(orientation),
      coverKey: Value(coverKey),
      sortOrder: Value(sortOrder),
      isBuiltin: Value(isBuiltin),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory TemplateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TemplateRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      paperStyle: serializer.fromJson<String>(json['paperStyle']),
      paperSize: serializer.fromJson<String>(json['paperSize']),
      paperColor: serializer.fromJson<String>(json['paperColor']),
      language: serializer.fromJson<String>(json['language']),
      orientation: serializer.fromJson<String>(json['orientation']),
      coverKey: serializer.fromJson<String>(json['coverKey']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isBuiltin: serializer.fromJson<int>(json['isBuiltin']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'paperStyle': serializer.toJson<String>(paperStyle),
      'paperSize': serializer.toJson<String>(paperSize),
      'paperColor': serializer.toJson<String>(paperColor),
      'language': serializer.toJson<String>(language),
      'orientation': serializer.toJson<String>(orientation),
      'coverKey': serializer.toJson<String>(coverKey),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isBuiltin': serializer.toJson<int>(isBuiltin),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  TemplateRow copyWith({
    String? id,
    String? name,
    String? category,
    String? paperStyle,
    String? paperSize,
    String? paperColor,
    String? language,
    String? orientation,
    String? coverKey,
    int? sortOrder,
    int? isBuiltin,
    int? createdAt,
    int? updatedAt,
  }) => TemplateRow(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    paperStyle: paperStyle ?? this.paperStyle,
    paperSize: paperSize ?? this.paperSize,
    paperColor: paperColor ?? this.paperColor,
    language: language ?? this.language,
    orientation: orientation ?? this.orientation,
    coverKey: coverKey ?? this.coverKey,
    sortOrder: sortOrder ?? this.sortOrder,
    isBuiltin: isBuiltin ?? this.isBuiltin,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  TemplateRow copyWithCompanion(TemplatesCompanion data) {
    return TemplateRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      paperStyle: data.paperStyle.present
          ? data.paperStyle.value
          : this.paperStyle,
      paperSize: data.paperSize.present ? data.paperSize.value : this.paperSize,
      paperColor: data.paperColor.present
          ? data.paperColor.value
          : this.paperColor,
      language: data.language.present ? data.language.value : this.language,
      orientation: data.orientation.present
          ? data.orientation.value
          : this.orientation,
      coverKey: data.coverKey.present ? data.coverKey.value : this.coverKey,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isBuiltin: data.isBuiltin.present ? data.isBuiltin.value : this.isBuiltin,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TemplateRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('paperStyle: $paperStyle, ')
          ..write('paperSize: $paperSize, ')
          ..write('paperColor: $paperColor, ')
          ..write('language: $language, ')
          ..write('orientation: $orientation, ')
          ..write('coverKey: $coverKey, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isBuiltin: $isBuiltin, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    category,
    paperStyle,
    paperSize,
    paperColor,
    language,
    orientation,
    coverKey,
    sortOrder,
    isBuiltin,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TemplateRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.category == this.category &&
          other.paperStyle == this.paperStyle &&
          other.paperSize == this.paperSize &&
          other.paperColor == this.paperColor &&
          other.language == this.language &&
          other.orientation == this.orientation &&
          other.coverKey == this.coverKey &&
          other.sortOrder == this.sortOrder &&
          other.isBuiltin == this.isBuiltin &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TemplatesCompanion extends UpdateCompanion<TemplateRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> category;
  final Value<String> paperStyle;
  final Value<String> paperSize;
  final Value<String> paperColor;
  final Value<String> language;
  final Value<String> orientation;
  final Value<String> coverKey;
  final Value<int> sortOrder;
  final Value<int> isBuiltin;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.paperStyle = const Value.absent(),
    this.paperSize = const Value.absent(),
    this.paperColor = const Value.absent(),
    this.language = const Value.absent(),
    this.orientation = const Value.absent(),
    this.coverKey = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isBuiltin = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TemplatesCompanion.insert({
    required String id,
    required String name,
    required String category,
    required String paperStyle,
    this.paperSize = const Value.absent(),
    this.paperColor = const Value.absent(),
    this.language = const Value.absent(),
    this.orientation = const Value.absent(),
    this.coverKey = const Value.absent(),
    required int sortOrder,
    this.isBuiltin = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       category = Value(category),
       paperStyle = Value(paperStyle),
       sortOrder = Value(sortOrder);
  static Insertable<TemplateRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? paperStyle,
    Expression<String>? paperSize,
    Expression<String>? paperColor,
    Expression<String>? language,
    Expression<String>? orientation,
    Expression<String>? coverKey,
    Expression<int>? sortOrder,
    Expression<int>? isBuiltin,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (paperStyle != null) 'paper_style': paperStyle,
      if (paperSize != null) 'paper_size': paperSize,
      if (paperColor != null) 'paper_color': paperColor,
      if (language != null) 'language': language,
      if (orientation != null) 'orientation': orientation,
      if (coverKey != null) 'cover_key': coverKey,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isBuiltin != null) 'is_builtin': isBuiltin,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TemplatesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? category,
    Value<String>? paperStyle,
    Value<String>? paperSize,
    Value<String>? paperColor,
    Value<String>? language,
    Value<String>? orientation,
    Value<String>? coverKey,
    Value<int>? sortOrder,
    Value<int>? isBuiltin,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return TemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      paperStyle: paperStyle ?? this.paperStyle,
      paperSize: paperSize ?? this.paperSize,
      paperColor: paperColor ?? this.paperColor,
      language: language ?? this.language,
      orientation: orientation ?? this.orientation,
      coverKey: coverKey ?? this.coverKey,
      sortOrder: sortOrder ?? this.sortOrder,
      isBuiltin: isBuiltin ?? this.isBuiltin,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (paperStyle.present) {
      map['paper_style'] = Variable<String>(paperStyle.value);
    }
    if (paperSize.present) {
      map['paper_size'] = Variable<String>(paperSize.value);
    }
    if (paperColor.present) {
      map['paper_color'] = Variable<String>(paperColor.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (orientation.present) {
      map['orientation'] = Variable<String>(orientation.value);
    }
    if (coverKey.present) {
      map['cover_key'] = Variable<String>(coverKey.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isBuiltin.present) {
      map['is_builtin'] = Variable<int>(isBuiltin.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TemplatesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('paperStyle: $paperStyle, ')
          ..write('paperSize: $paperSize, ')
          ..write('paperColor: $paperColor, ')
          ..write('language: $language, ')
          ..write('orientation: $orientation, ')
          ..write('coverKey: $coverKey, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isBuiltin: $isBuiltin, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaFilesTable extends MediaFiles
    with TableInfo<$MediaFilesTable, MediaFileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaFilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storagePathMeta = const VerificationMeta(
    'storagePath',
  );
  @override
  late final GeneratedColumn<String> storagePath = GeneratedColumn<String>(
    'storage_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _byteSizeMeta = const VerificationMeta(
    'byteSize',
  );
  @override
  late final GeneratedColumn<int> byteSize = GeneratedColumn<int>(
    'byte_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    storagePath,
    mimeType,
    byteSize,
    sha256,
    width,
    height,
    durationMs,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_files';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaFileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('storage_path')) {
      context.handle(
        _storagePathMeta,
        storagePath.isAcceptableOrUnknown(
          data['storage_path']!,
          _storagePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_storagePathMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('byte_size')) {
      context.handle(
        _byteSizeMeta,
        byteSize.isAcceptableOrUnknown(data['byte_size']!, _byteSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_byteSizeMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaFileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaFileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      storagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}storage_path'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      byteSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}byte_size'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      ),
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MediaFilesTable createAlias(String alias) {
    return $MediaFilesTable(attachedDatabase, alias);
  }
}

class MediaFileRow extends DataClass implements Insertable<MediaFileRow> {
  final String id;
  final String kind;
  final String storagePath;
  final String mimeType;
  final int byteSize;
  final String? sha256;
  final int? width;
  final int? height;
  final int? durationMs;
  final int createdAt;
  final int updatedAt;
  const MediaFileRow({
    required this.id,
    required this.kind,
    required this.storagePath,
    required this.mimeType,
    required this.byteSize,
    this.sha256,
    this.width,
    this.height,
    this.durationMs,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['storage_path'] = Variable<String>(storagePath);
    map['mime_type'] = Variable<String>(mimeType);
    map['byte_size'] = Variable<int>(byteSize);
    if (!nullToAbsent || sha256 != null) {
      map['sha256'] = Variable<String>(sha256);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  MediaFilesCompanion toCompanion(bool nullToAbsent) {
    return MediaFilesCompanion(
      id: Value(id),
      kind: Value(kind),
      storagePath: Value(storagePath),
      mimeType: Value(mimeType),
      byteSize: Value(byteSize),
      sha256: sha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(sha256),
      width: width == null && nullToAbsent
          ? const Value.absent()
          : Value(width),
      height: height == null && nullToAbsent
          ? const Value.absent()
          : Value(height),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory MediaFileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaFileRow(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      storagePath: serializer.fromJson<String>(json['storagePath']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      byteSize: serializer.fromJson<int>(json['byteSize']),
      sha256: serializer.fromJson<String?>(json['sha256']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'storagePath': serializer.toJson<String>(storagePath),
      'mimeType': serializer.toJson<String>(mimeType),
      'byteSize': serializer.toJson<int>(byteSize),
      'sha256': serializer.toJson<String?>(sha256),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'durationMs': serializer.toJson<int?>(durationMs),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  MediaFileRow copyWith({
    String? id,
    String? kind,
    String? storagePath,
    String? mimeType,
    int? byteSize,
    Value<String?> sha256 = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => MediaFileRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    storagePath: storagePath ?? this.storagePath,
    mimeType: mimeType ?? this.mimeType,
    byteSize: byteSize ?? this.byteSize,
    sha256: sha256.present ? sha256.value : this.sha256,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MediaFileRow copyWithCompanion(MediaFilesCompanion data) {
    return MediaFileRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      storagePath: data.storagePath.present
          ? data.storagePath.value
          : this.storagePath,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      byteSize: data.byteSize.present ? data.byteSize.value : this.byteSize,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaFileRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('storagePath: $storagePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('byteSize: $byteSize, ')
          ..write('sha256: $sha256, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationMs: $durationMs, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    storagePath,
    mimeType,
    byteSize,
    sha256,
    width,
    height,
    durationMs,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaFileRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.storagePath == this.storagePath &&
          other.mimeType == this.mimeType &&
          other.byteSize == this.byteSize &&
          other.sha256 == this.sha256 &&
          other.width == this.width &&
          other.height == this.height &&
          other.durationMs == this.durationMs &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MediaFilesCompanion extends UpdateCompanion<MediaFileRow> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> storagePath;
  final Value<String> mimeType;
  final Value<int> byteSize;
  final Value<String?> sha256;
  final Value<int?> width;
  final Value<int?> height;
  final Value<int?> durationMs;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const MediaFilesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.storagePath = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.byteSize = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaFilesCompanion.insert({
    required String id,
    required String kind,
    required String storagePath,
    required String mimeType,
    required int byteSize,
    this.sha256 = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       storagePath = Value(storagePath),
       mimeType = Value(mimeType),
       byteSize = Value(byteSize);
  static Insertable<MediaFileRow> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? storagePath,
    Expression<String>? mimeType,
    Expression<int>? byteSize,
    Expression<String>? sha256,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? durationMs,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (storagePath != null) 'storage_path': storagePath,
      if (mimeType != null) 'mime_type': mimeType,
      if (byteSize != null) 'byte_size': byteSize,
      if (sha256 != null) 'sha256': sha256,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (durationMs != null) 'duration_ms': durationMs,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaFilesCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String>? storagePath,
    Value<String>? mimeType,
    Value<int>? byteSize,
    Value<String?>? sha256,
    Value<int?>? width,
    Value<int?>? height,
    Value<int?>? durationMs,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return MediaFilesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      storagePath: storagePath ?? this.storagePath,
      mimeType: mimeType ?? this.mimeType,
      byteSize: byteSize ?? this.byteSize,
      sha256: sha256 ?? this.sha256,
      width: width ?? this.width,
      height: height ?? this.height,
      durationMs: durationMs ?? this.durationMs,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (storagePath.present) {
      map['storage_path'] = Variable<String>(storagePath.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (byteSize.present) {
      map['byte_size'] = Variable<int>(byteSize.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaFilesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('storagePath: $storagePath, ')
          ..write('mimeType: $mimeType, ')
          ..write('byteSize: $byteSize, ')
          ..write('sha256: $sha256, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationMs: $durationMs, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FoldersTable extends Folders with TableInfo<$FoldersTable, FolderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FoldersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameFoldedMeta = const VerificationMeta(
    'nameFolded',
  );
  @override
  late final GeneratedColumn<String> nameFolded = GeneratedColumn<String>(
    'name_folded',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorKeyMeta = const VerificationMeta(
    'colorKey',
  );
  @override
  late final GeneratedColumn<String> colorKey = GeneratedColumn<String>(
    'color_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverKeyMeta = const VerificationMeta(
    'coverKey',
  );
  @override
  late final GeneratedColumn<String> coverKey = GeneratedColumn<String>(
    'cover_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<int> isFavorite = GeneratedColumn<int>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    parentId,
    name,
    nameFolded,
    colorKey,
    coverKey,
    isFavorite,
    deletedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'folders';
  @override
  VerificationContext validateIntegrity(
    Insertable<FolderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('name_folded')) {
      context.handle(
        _nameFoldedMeta,
        nameFolded.isAcceptableOrUnknown(data['name_folded']!, _nameFoldedMeta),
      );
    } else if (isInserting) {
      context.missing(_nameFoldedMeta);
    }
    if (data.containsKey('color_key')) {
      context.handle(
        _colorKeyMeta,
        colorKey.isAcceptableOrUnknown(data['color_key']!, _colorKeyMeta),
      );
    }
    if (data.containsKey('cover_key')) {
      context.handle(
        _coverKeyMeta,
        coverKey.isAcceptableOrUnknown(data['cover_key']!, _coverKeyMeta),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FolderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FolderRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      nameFolded: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_folded'],
      )!,
      colorKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_key'],
      ),
      coverKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_key'],
      ),
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_favorite'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FoldersTable createAlias(String alias) {
    return $FoldersTable(attachedDatabase, alias);
  }
}

class FolderRow extends DataClass implements Insertable<FolderRow> {
  final String id;
  final String? parentId;
  final String name;
  final String nameFolded;
  final String? colorKey;
  final String? coverKey;
  final int isFavorite;
  final int? deletedAt;
  final int createdAt;
  final int updatedAt;
  const FolderRow({
    required this.id,
    this.parentId,
    required this.name,
    required this.nameFolded,
    this.colorKey,
    this.coverKey,
    required this.isFavorite,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['name'] = Variable<String>(name);
    map['name_folded'] = Variable<String>(nameFolded);
    if (!nullToAbsent || colorKey != null) {
      map['color_key'] = Variable<String>(colorKey);
    }
    if (!nullToAbsent || coverKey != null) {
      map['cover_key'] = Variable<String>(coverKey);
    }
    map['is_favorite'] = Variable<int>(isFavorite);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  FoldersCompanion toCompanion(bool nullToAbsent) {
    return FoldersCompanion(
      id: Value(id),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      name: Value(name),
      nameFolded: Value(nameFolded),
      colorKey: colorKey == null && nullToAbsent
          ? const Value.absent()
          : Value(colorKey),
      coverKey: coverKey == null && nullToAbsent
          ? const Value.absent()
          : Value(coverKey),
      isFavorite: Value(isFavorite),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory FolderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FolderRow(
      id: serializer.fromJson<String>(json['id']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      name: serializer.fromJson<String>(json['name']),
      nameFolded: serializer.fromJson<String>(json['nameFolded']),
      colorKey: serializer.fromJson<String?>(json['colorKey']),
      coverKey: serializer.fromJson<String?>(json['coverKey']),
      isFavorite: serializer.fromJson<int>(json['isFavorite']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'parentId': serializer.toJson<String?>(parentId),
      'name': serializer.toJson<String>(name),
      'nameFolded': serializer.toJson<String>(nameFolded),
      'colorKey': serializer.toJson<String?>(colorKey),
      'coverKey': serializer.toJson<String?>(coverKey),
      'isFavorite': serializer.toJson<int>(isFavorite),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  FolderRow copyWith({
    String? id,
    Value<String?> parentId = const Value.absent(),
    String? name,
    String? nameFolded,
    Value<String?> colorKey = const Value.absent(),
    Value<String?> coverKey = const Value.absent(),
    int? isFavorite,
    Value<int?> deletedAt = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => FolderRow(
    id: id ?? this.id,
    parentId: parentId.present ? parentId.value : this.parentId,
    name: name ?? this.name,
    nameFolded: nameFolded ?? this.nameFolded,
    colorKey: colorKey.present ? colorKey.value : this.colorKey,
    coverKey: coverKey.present ? coverKey.value : this.coverKey,
    isFavorite: isFavorite ?? this.isFavorite,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  FolderRow copyWithCompanion(FoldersCompanion data) {
    return FolderRow(
      id: data.id.present ? data.id.value : this.id,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      name: data.name.present ? data.name.value : this.name,
      nameFolded: data.nameFolded.present
          ? data.nameFolded.value
          : this.nameFolded,
      colorKey: data.colorKey.present ? data.colorKey.value : this.colorKey,
      coverKey: data.coverKey.present ? data.coverKey.value : this.coverKey,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FolderRow(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('name: $name, ')
          ..write('nameFolded: $nameFolded, ')
          ..write('colorKey: $colorKey, ')
          ..write('coverKey: $coverKey, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    parentId,
    name,
    nameFolded,
    colorKey,
    coverKey,
    isFavorite,
    deletedAt,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FolderRow &&
          other.id == this.id &&
          other.parentId == this.parentId &&
          other.name == this.name &&
          other.nameFolded == this.nameFolded &&
          other.colorKey == this.colorKey &&
          other.coverKey == this.coverKey &&
          other.isFavorite == this.isFavorite &&
          other.deletedAt == this.deletedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class FoldersCompanion extends UpdateCompanion<FolderRow> {
  final Value<String> id;
  final Value<String?> parentId;
  final Value<String> name;
  final Value<String> nameFolded;
  final Value<String?> colorKey;
  final Value<String?> coverKey;
  final Value<int> isFavorite;
  final Value<int?> deletedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const FoldersCompanion({
    this.id = const Value.absent(),
    this.parentId = const Value.absent(),
    this.name = const Value.absent(),
    this.nameFolded = const Value.absent(),
    this.colorKey = const Value.absent(),
    this.coverKey = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FoldersCompanion.insert({
    required String id,
    this.parentId = const Value.absent(),
    required String name,
    required String nameFolded,
    this.colorKey = const Value.absent(),
    this.coverKey = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       nameFolded = Value(nameFolded);
  static Insertable<FolderRow> custom({
    Expression<String>? id,
    Expression<String>? parentId,
    Expression<String>? name,
    Expression<String>? nameFolded,
    Expression<String>? colorKey,
    Expression<String>? coverKey,
    Expression<int>? isFavorite,
    Expression<int>? deletedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentId != null) 'parent_id': parentId,
      if (name != null) 'name': name,
      if (nameFolded != null) 'name_folded': nameFolded,
      if (colorKey != null) 'color_key': colorKey,
      if (coverKey != null) 'cover_key': coverKey,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FoldersCompanion copyWith({
    Value<String>? id,
    Value<String?>? parentId,
    Value<String>? name,
    Value<String>? nameFolded,
    Value<String?>? colorKey,
    Value<String?>? coverKey,
    Value<int>? isFavorite,
    Value<int?>? deletedAt,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return FoldersCompanion(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      name: name ?? this.name,
      nameFolded: nameFolded ?? this.nameFolded,
      colorKey: colorKey ?? this.colorKey,
      coverKey: coverKey ?? this.coverKey,
      isFavorite: isFavorite ?? this.isFavorite,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameFolded.present) {
      map['name_folded'] = Variable<String>(nameFolded.value);
    }
    if (colorKey.present) {
      map['color_key'] = Variable<String>(colorKey.value);
    }
    if (coverKey.present) {
      map['cover_key'] = Variable<String>(coverKey.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<int>(isFavorite.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FoldersCompanion(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('name: $name, ')
          ..write('nameFolded: $nameFolded, ')
          ..write('colorKey: $colorKey, ')
          ..write('coverKey: $coverKey, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DocumentsTable extends Documents
    with TableInfo<$DocumentsTable, DocumentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DocumentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _folderIdMeta = const VerificationMeta(
    'folderId',
  );
  @override
  late final GeneratedColumn<String> folderId = GeneratedColumn<String>(
    'folder_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleFoldedMeta = const VerificationMeta(
    'titleFolded',
  );
  @override
  late final GeneratedColumn<String> titleFolded = GeneratedColumn<String>(
    'title_folded',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverKeyMeta = const VerificationMeta(
    'coverKey',
  );
  @override
  late final GeneratedColumn<String> coverKey = GeneratedColumn<String>(
    'cover_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('plain_brown'),
  );
  static const VerificationMeta _paperColorMeta = const VerificationMeta(
    'paperColor',
  );
  @override
  late final GeneratedColumn<String> paperColor = GeneratedColumn<String>(
    'paper_color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('yellow'),
  );
  static const VerificationMeta _orientationMeta = const VerificationMeta(
    'orientation',
  );
  @override
  late final GeneratedColumn<String> orientation = GeneratedColumn<String>(
    'orientation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('portrait'),
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('tr'),
  );
  static const VerificationMeta _scrollDirectionMeta = const VerificationMeta(
    'scrollDirection',
  );
  @override
  late final GeneratedColumn<String> scrollDirection = GeneratedColumn<String>(
    'scroll_direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('vertical'),
  );
  static const VerificationMeta _sourceMediaIdMeta = const VerificationMeta(
    'sourceMediaId',
  );
  @override
  late final GeneratedColumn<String> sourceMediaId = GeneratedColumn<String>(
    'source_media_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<int> isFavorite = GeneratedColumn<int>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastOpenedAtMeta = const VerificationMeta(
    'lastOpenedAt',
  );
  @override
  late final GeneratedColumn<int> lastOpenedAt = GeneratedColumn<int>(
    'last_opened_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    folderId,
    type,
    title,
    titleFolded,
    templateId,
    coverKey,
    paperColor,
    orientation,
    language,
    scrollDirection,
    sourceMediaId,
    isFavorite,
    lastOpenedAt,
    deletedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'documents';
  @override
  VerificationContext validateIntegrity(
    Insertable<DocumentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('folder_id')) {
      context.handle(
        _folderIdMeta,
        folderId.isAcceptableOrUnknown(data['folder_id']!, _folderIdMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('title_folded')) {
      context.handle(
        _titleFoldedMeta,
        titleFolded.isAcceptableOrUnknown(
          data['title_folded']!,
          _titleFoldedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_titleFoldedMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('cover_key')) {
      context.handle(
        _coverKeyMeta,
        coverKey.isAcceptableOrUnknown(data['cover_key']!, _coverKeyMeta),
      );
    }
    if (data.containsKey('paper_color')) {
      context.handle(
        _paperColorMeta,
        paperColor.isAcceptableOrUnknown(data['paper_color']!, _paperColorMeta),
      );
    }
    if (data.containsKey('orientation')) {
      context.handle(
        _orientationMeta,
        orientation.isAcceptableOrUnknown(
          data['orientation']!,
          _orientationMeta,
        ),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('scroll_direction')) {
      context.handle(
        _scrollDirectionMeta,
        scrollDirection.isAcceptableOrUnknown(
          data['scroll_direction']!,
          _scrollDirectionMeta,
        ),
      );
    }
    if (data.containsKey('source_media_id')) {
      context.handle(
        _sourceMediaIdMeta,
        sourceMediaId.isAcceptableOrUnknown(
          data['source_media_id']!,
          _sourceMediaIdMeta,
        ),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('last_opened_at')) {
      context.handle(
        _lastOpenedAtMeta,
        lastOpenedAt.isAcceptableOrUnknown(
          data['last_opened_at']!,
          _lastOpenedAtMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DocumentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DocumentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      folderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_id'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      titleFolded: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_folded'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      coverKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_key'],
      )!,
      paperColor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paper_color'],
      )!,
      orientation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}orientation'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      scrollDirection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scroll_direction'],
      )!,
      sourceMediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_media_id'],
      ),
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_favorite'],
      )!,
      lastOpenedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_opened_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DocumentsTable createAlias(String alias) {
    return $DocumentsTable(attachedDatabase, alias);
  }
}

class DocumentRow extends DataClass implements Insertable<DocumentRow> {
  final String id;
  final String? folderId;
  final String type;
  final String title;
  final String titleFolded;
  final String? templateId;
  final String coverKey;
  final String paperColor;
  final String orientation;
  final String language;
  final String scrollDirection;
  final String? sourceMediaId;
  final int isFavorite;
  final int? lastOpenedAt;
  final int? deletedAt;
  final int createdAt;
  final int updatedAt;
  const DocumentRow({
    required this.id,
    this.folderId,
    required this.type,
    required this.title,
    required this.titleFolded,
    this.templateId,
    required this.coverKey,
    required this.paperColor,
    required this.orientation,
    required this.language,
    required this.scrollDirection,
    this.sourceMediaId,
    required this.isFavorite,
    this.lastOpenedAt,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || folderId != null) {
      map['folder_id'] = Variable<String>(folderId);
    }
    map['type'] = Variable<String>(type);
    map['title'] = Variable<String>(title);
    map['title_folded'] = Variable<String>(titleFolded);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    map['cover_key'] = Variable<String>(coverKey);
    map['paper_color'] = Variable<String>(paperColor);
    map['orientation'] = Variable<String>(orientation);
    map['language'] = Variable<String>(language);
    map['scroll_direction'] = Variable<String>(scrollDirection);
    if (!nullToAbsent || sourceMediaId != null) {
      map['source_media_id'] = Variable<String>(sourceMediaId);
    }
    map['is_favorite'] = Variable<int>(isFavorite);
    if (!nullToAbsent || lastOpenedAt != null) {
      map['last_opened_at'] = Variable<int>(lastOpenedAt);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  DocumentsCompanion toCompanion(bool nullToAbsent) {
    return DocumentsCompanion(
      id: Value(id),
      folderId: folderId == null && nullToAbsent
          ? const Value.absent()
          : Value(folderId),
      type: Value(type),
      title: Value(title),
      titleFolded: Value(titleFolded),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      coverKey: Value(coverKey),
      paperColor: Value(paperColor),
      orientation: Value(orientation),
      language: Value(language),
      scrollDirection: Value(scrollDirection),
      sourceMediaId: sourceMediaId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceMediaId),
      isFavorite: Value(isFavorite),
      lastOpenedAt: lastOpenedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOpenedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory DocumentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DocumentRow(
      id: serializer.fromJson<String>(json['id']),
      folderId: serializer.fromJson<String?>(json['folderId']),
      type: serializer.fromJson<String>(json['type']),
      title: serializer.fromJson<String>(json['title']),
      titleFolded: serializer.fromJson<String>(json['titleFolded']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      coverKey: serializer.fromJson<String>(json['coverKey']),
      paperColor: serializer.fromJson<String>(json['paperColor']),
      orientation: serializer.fromJson<String>(json['orientation']),
      language: serializer.fromJson<String>(json['language']),
      scrollDirection: serializer.fromJson<String>(json['scrollDirection']),
      sourceMediaId: serializer.fromJson<String?>(json['sourceMediaId']),
      isFavorite: serializer.fromJson<int>(json['isFavorite']),
      lastOpenedAt: serializer.fromJson<int?>(json['lastOpenedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'folderId': serializer.toJson<String?>(folderId),
      'type': serializer.toJson<String>(type),
      'title': serializer.toJson<String>(title),
      'titleFolded': serializer.toJson<String>(titleFolded),
      'templateId': serializer.toJson<String?>(templateId),
      'coverKey': serializer.toJson<String>(coverKey),
      'paperColor': serializer.toJson<String>(paperColor),
      'orientation': serializer.toJson<String>(orientation),
      'language': serializer.toJson<String>(language),
      'scrollDirection': serializer.toJson<String>(scrollDirection),
      'sourceMediaId': serializer.toJson<String?>(sourceMediaId),
      'isFavorite': serializer.toJson<int>(isFavorite),
      'lastOpenedAt': serializer.toJson<int?>(lastOpenedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  DocumentRow copyWith({
    String? id,
    Value<String?> folderId = const Value.absent(),
    String? type,
    String? title,
    String? titleFolded,
    Value<String?> templateId = const Value.absent(),
    String? coverKey,
    String? paperColor,
    String? orientation,
    String? language,
    String? scrollDirection,
    Value<String?> sourceMediaId = const Value.absent(),
    int? isFavorite,
    Value<int?> lastOpenedAt = const Value.absent(),
    Value<int?> deletedAt = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => DocumentRow(
    id: id ?? this.id,
    folderId: folderId.present ? folderId.value : this.folderId,
    type: type ?? this.type,
    title: title ?? this.title,
    titleFolded: titleFolded ?? this.titleFolded,
    templateId: templateId.present ? templateId.value : this.templateId,
    coverKey: coverKey ?? this.coverKey,
    paperColor: paperColor ?? this.paperColor,
    orientation: orientation ?? this.orientation,
    language: language ?? this.language,
    scrollDirection: scrollDirection ?? this.scrollDirection,
    sourceMediaId: sourceMediaId.present
        ? sourceMediaId.value
        : this.sourceMediaId,
    isFavorite: isFavorite ?? this.isFavorite,
    lastOpenedAt: lastOpenedAt.present ? lastOpenedAt.value : this.lastOpenedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DocumentRow copyWithCompanion(DocumentsCompanion data) {
    return DocumentRow(
      id: data.id.present ? data.id.value : this.id,
      folderId: data.folderId.present ? data.folderId.value : this.folderId,
      type: data.type.present ? data.type.value : this.type,
      title: data.title.present ? data.title.value : this.title,
      titleFolded: data.titleFolded.present
          ? data.titleFolded.value
          : this.titleFolded,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      coverKey: data.coverKey.present ? data.coverKey.value : this.coverKey,
      paperColor: data.paperColor.present
          ? data.paperColor.value
          : this.paperColor,
      orientation: data.orientation.present
          ? data.orientation.value
          : this.orientation,
      language: data.language.present ? data.language.value : this.language,
      scrollDirection: data.scrollDirection.present
          ? data.scrollDirection.value
          : this.scrollDirection,
      sourceMediaId: data.sourceMediaId.present
          ? data.sourceMediaId.value
          : this.sourceMediaId,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      lastOpenedAt: data.lastOpenedAt.present
          ? data.lastOpenedAt.value
          : this.lastOpenedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DocumentRow(')
          ..write('id: $id, ')
          ..write('folderId: $folderId, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('titleFolded: $titleFolded, ')
          ..write('templateId: $templateId, ')
          ..write('coverKey: $coverKey, ')
          ..write('paperColor: $paperColor, ')
          ..write('orientation: $orientation, ')
          ..write('language: $language, ')
          ..write('scrollDirection: $scrollDirection, ')
          ..write('sourceMediaId: $sourceMediaId, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('lastOpenedAt: $lastOpenedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    folderId,
    type,
    title,
    titleFolded,
    templateId,
    coverKey,
    paperColor,
    orientation,
    language,
    scrollDirection,
    sourceMediaId,
    isFavorite,
    lastOpenedAt,
    deletedAt,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DocumentRow &&
          other.id == this.id &&
          other.folderId == this.folderId &&
          other.type == this.type &&
          other.title == this.title &&
          other.titleFolded == this.titleFolded &&
          other.templateId == this.templateId &&
          other.coverKey == this.coverKey &&
          other.paperColor == this.paperColor &&
          other.orientation == this.orientation &&
          other.language == this.language &&
          other.scrollDirection == this.scrollDirection &&
          other.sourceMediaId == this.sourceMediaId &&
          other.isFavorite == this.isFavorite &&
          other.lastOpenedAt == this.lastOpenedAt &&
          other.deletedAt == this.deletedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DocumentsCompanion extends UpdateCompanion<DocumentRow> {
  final Value<String> id;
  final Value<String?> folderId;
  final Value<String> type;
  final Value<String> title;
  final Value<String> titleFolded;
  final Value<String?> templateId;
  final Value<String> coverKey;
  final Value<String> paperColor;
  final Value<String> orientation;
  final Value<String> language;
  final Value<String> scrollDirection;
  final Value<String?> sourceMediaId;
  final Value<int> isFavorite;
  final Value<int?> lastOpenedAt;
  final Value<int?> deletedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const DocumentsCompanion({
    this.id = const Value.absent(),
    this.folderId = const Value.absent(),
    this.type = const Value.absent(),
    this.title = const Value.absent(),
    this.titleFolded = const Value.absent(),
    this.templateId = const Value.absent(),
    this.coverKey = const Value.absent(),
    this.paperColor = const Value.absent(),
    this.orientation = const Value.absent(),
    this.language = const Value.absent(),
    this.scrollDirection = const Value.absent(),
    this.sourceMediaId = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.lastOpenedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DocumentsCompanion.insert({
    required String id,
    this.folderId = const Value.absent(),
    required String type,
    required String title,
    required String titleFolded,
    this.templateId = const Value.absent(),
    this.coverKey = const Value.absent(),
    this.paperColor = const Value.absent(),
    this.orientation = const Value.absent(),
    this.language = const Value.absent(),
    this.scrollDirection = const Value.absent(),
    this.sourceMediaId = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.lastOpenedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       title = Value(title),
       titleFolded = Value(titleFolded);
  static Insertable<DocumentRow> custom({
    Expression<String>? id,
    Expression<String>? folderId,
    Expression<String>? type,
    Expression<String>? title,
    Expression<String>? titleFolded,
    Expression<String>? templateId,
    Expression<String>? coverKey,
    Expression<String>? paperColor,
    Expression<String>? orientation,
    Expression<String>? language,
    Expression<String>? scrollDirection,
    Expression<String>? sourceMediaId,
    Expression<int>? isFavorite,
    Expression<int>? lastOpenedAt,
    Expression<int>? deletedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (folderId != null) 'folder_id': folderId,
      if (type != null) 'type': type,
      if (title != null) 'title': title,
      if (titleFolded != null) 'title_folded': titleFolded,
      if (templateId != null) 'template_id': templateId,
      if (coverKey != null) 'cover_key': coverKey,
      if (paperColor != null) 'paper_color': paperColor,
      if (orientation != null) 'orientation': orientation,
      if (language != null) 'language': language,
      if (scrollDirection != null) 'scroll_direction': scrollDirection,
      if (sourceMediaId != null) 'source_media_id': sourceMediaId,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (lastOpenedAt != null) 'last_opened_at': lastOpenedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DocumentsCompanion copyWith({
    Value<String>? id,
    Value<String?>? folderId,
    Value<String>? type,
    Value<String>? title,
    Value<String>? titleFolded,
    Value<String?>? templateId,
    Value<String>? coverKey,
    Value<String>? paperColor,
    Value<String>? orientation,
    Value<String>? language,
    Value<String>? scrollDirection,
    Value<String?>? sourceMediaId,
    Value<int>? isFavorite,
    Value<int?>? lastOpenedAt,
    Value<int?>? deletedAt,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return DocumentsCompanion(
      id: id ?? this.id,
      folderId: folderId ?? this.folderId,
      type: type ?? this.type,
      title: title ?? this.title,
      titleFolded: titleFolded ?? this.titleFolded,
      templateId: templateId ?? this.templateId,
      coverKey: coverKey ?? this.coverKey,
      paperColor: paperColor ?? this.paperColor,
      orientation: orientation ?? this.orientation,
      language: language ?? this.language,
      scrollDirection: scrollDirection ?? this.scrollDirection,
      sourceMediaId: sourceMediaId ?? this.sourceMediaId,
      isFavorite: isFavorite ?? this.isFavorite,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (folderId.present) {
      map['folder_id'] = Variable<String>(folderId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleFolded.present) {
      map['title_folded'] = Variable<String>(titleFolded.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (coverKey.present) {
      map['cover_key'] = Variable<String>(coverKey.value);
    }
    if (paperColor.present) {
      map['paper_color'] = Variable<String>(paperColor.value);
    }
    if (orientation.present) {
      map['orientation'] = Variable<String>(orientation.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (scrollDirection.present) {
      map['scroll_direction'] = Variable<String>(scrollDirection.value);
    }
    if (sourceMediaId.present) {
      map['source_media_id'] = Variable<String>(sourceMediaId.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<int>(isFavorite.value);
    }
    if (lastOpenedAt.present) {
      map['last_opened_at'] = Variable<int>(lastOpenedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DocumentsCompanion(')
          ..write('id: $id, ')
          ..write('folderId: $folderId, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('titleFolded: $titleFolded, ')
          ..write('templateId: $templateId, ')
          ..write('coverKey: $coverKey, ')
          ..write('paperColor: $paperColor, ')
          ..write('orientation: $orientation, ')
          ..write('language: $language, ')
          ..write('scrollDirection: $scrollDirection, ')
          ..write('sourceMediaId: $sourceMediaId, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('lastOpenedAt: $lastOpenedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PagesTable extends Pages with TableInfo<$PagesTable, PageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<String> documentId = GeneratedColumn<String>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _backgroundKindMeta = const VerificationMeta(
    'backgroundKind',
  );
  @override
  late final GeneratedColumn<String> backgroundKind = GeneratedColumn<String>(
    'background_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('template'),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _backgroundMediaIdMeta = const VerificationMeta(
    'backgroundMediaId',
  );
  @override
  late final GeneratedColumn<String> backgroundMediaId =
      GeneratedColumn<String>(
        'background_media_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _pdfPageIndexMeta = const VerificationMeta(
    'pdfPageIndex',
  );
  @override
  late final GeneratedColumn<int> pdfPageIndex = GeneratedColumn<int>(
    'pdf_page_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<double> width = GeneratedColumn<double>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<double> height = GeneratedColumn<double>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rotationMeta = const VerificationMeta(
    'rotation',
  );
  @override
  late final GeneratedColumn<int> rotation = GeneratedColumn<int>(
    'rotation',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isInfiniteMeta = const VerificationMeta(
    'isInfinite',
  );
  @override
  late final GeneratedColumn<int> isInfinite = GeneratedColumn<int>(
    'is_infinite',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isBookmarkedMeta = const VerificationMeta(
    'isBookmarked',
  );
  @override
  late final GeneratedColumn<int> isBookmarked = GeneratedColumn<int>(
    'is_bookmarked',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ocrStateMeta = const VerificationMeta(
    'ocrState',
  );
  @override
  late final GeneratedColumn<String> ocrState = GeneratedColumn<String>(
    'ocr_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _ocrUpdatedAtMeta = const VerificationMeta(
    'ocrUpdatedAt',
  );
  @override
  late final GeneratedColumn<int> ocrUpdatedAt = GeneratedColumn<int>(
    'ocr_updated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    position,
    backgroundKind,
    templateId,
    backgroundMediaId,
    pdfPageIndex,
    width,
    height,
    rotation,
    isInfinite,
    isBookmarked,
    ocrState,
    ocrUpdatedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<PageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('background_kind')) {
      context.handle(
        _backgroundKindMeta,
        backgroundKind.isAcceptableOrUnknown(
          data['background_kind']!,
          _backgroundKindMeta,
        ),
      );
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('background_media_id')) {
      context.handle(
        _backgroundMediaIdMeta,
        backgroundMediaId.isAcceptableOrUnknown(
          data['background_media_id']!,
          _backgroundMediaIdMeta,
        ),
      );
    }
    if (data.containsKey('pdf_page_index')) {
      context.handle(
        _pdfPageIndexMeta,
        pdfPageIndex.isAcceptableOrUnknown(
          data['pdf_page_index']!,
          _pdfPageIndexMeta,
        ),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('rotation')) {
      context.handle(
        _rotationMeta,
        rotation.isAcceptableOrUnknown(data['rotation']!, _rotationMeta),
      );
    }
    if (data.containsKey('is_infinite')) {
      context.handle(
        _isInfiniteMeta,
        isInfinite.isAcceptableOrUnknown(data['is_infinite']!, _isInfiniteMeta),
      );
    }
    if (data.containsKey('is_bookmarked')) {
      context.handle(
        _isBookmarkedMeta,
        isBookmarked.isAcceptableOrUnknown(
          data['is_bookmarked']!,
          _isBookmarkedMeta,
        ),
      );
    }
    if (data.containsKey('ocr_state')) {
      context.handle(
        _ocrStateMeta,
        ocrState.isAcceptableOrUnknown(data['ocr_state']!, _ocrStateMeta),
      );
    }
    if (data.containsKey('ocr_updated_at')) {
      context.handle(
        _ocrUpdatedAtMeta,
        ocrUpdatedAt.isAcceptableOrUnknown(
          data['ocr_updated_at']!,
          _ocrUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PageRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      backgroundKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}background_kind'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      backgroundMediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}background_media_id'],
      ),
      pdfPageIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pdf_page_index'],
      ),
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height'],
      )!,
      rotation: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rotation'],
      )!,
      isInfinite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_infinite'],
      )!,
      isBookmarked: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_bookmarked'],
      )!,
      ocrState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ocr_state'],
      )!,
      ocrUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ocr_updated_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PagesTable createAlias(String alias) {
    return $PagesTable(attachedDatabase, alias);
  }
}

class PageRow extends DataClass implements Insertable<PageRow> {
  final String id;
  final String documentId;
  final int position;
  final String backgroundKind;
  final String? templateId;
  final String? backgroundMediaId;
  final int? pdfPageIndex;
  final double width;
  final double height;
  final int rotation;
  final int isInfinite;
  final int isBookmarked;
  final String ocrState;
  final int? ocrUpdatedAt;
  final int createdAt;
  final int updatedAt;
  const PageRow({
    required this.id,
    required this.documentId,
    required this.position,
    required this.backgroundKind,
    this.templateId,
    this.backgroundMediaId,
    this.pdfPageIndex,
    required this.width,
    required this.height,
    required this.rotation,
    required this.isInfinite,
    required this.isBookmarked,
    required this.ocrState,
    this.ocrUpdatedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['document_id'] = Variable<String>(documentId);
    map['position'] = Variable<int>(position);
    map['background_kind'] = Variable<String>(backgroundKind);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    if (!nullToAbsent || backgroundMediaId != null) {
      map['background_media_id'] = Variable<String>(backgroundMediaId);
    }
    if (!nullToAbsent || pdfPageIndex != null) {
      map['pdf_page_index'] = Variable<int>(pdfPageIndex);
    }
    map['width'] = Variable<double>(width);
    map['height'] = Variable<double>(height);
    map['rotation'] = Variable<int>(rotation);
    map['is_infinite'] = Variable<int>(isInfinite);
    map['is_bookmarked'] = Variable<int>(isBookmarked);
    map['ocr_state'] = Variable<String>(ocrState);
    if (!nullToAbsent || ocrUpdatedAt != null) {
      map['ocr_updated_at'] = Variable<int>(ocrUpdatedAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  PagesCompanion toCompanion(bool nullToAbsent) {
    return PagesCompanion(
      id: Value(id),
      documentId: Value(documentId),
      position: Value(position),
      backgroundKind: Value(backgroundKind),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      backgroundMediaId: backgroundMediaId == null && nullToAbsent
          ? const Value.absent()
          : Value(backgroundMediaId),
      pdfPageIndex: pdfPageIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(pdfPageIndex),
      width: Value(width),
      height: Value(height),
      rotation: Value(rotation),
      isInfinite: Value(isInfinite),
      isBookmarked: Value(isBookmarked),
      ocrState: Value(ocrState),
      ocrUpdatedAt: ocrUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(ocrUpdatedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory PageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PageRow(
      id: serializer.fromJson<String>(json['id']),
      documentId: serializer.fromJson<String>(json['documentId']),
      position: serializer.fromJson<int>(json['position']),
      backgroundKind: serializer.fromJson<String>(json['backgroundKind']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      backgroundMediaId: serializer.fromJson<String?>(
        json['backgroundMediaId'],
      ),
      pdfPageIndex: serializer.fromJson<int?>(json['pdfPageIndex']),
      width: serializer.fromJson<double>(json['width']),
      height: serializer.fromJson<double>(json['height']),
      rotation: serializer.fromJson<int>(json['rotation']),
      isInfinite: serializer.fromJson<int>(json['isInfinite']),
      isBookmarked: serializer.fromJson<int>(json['isBookmarked']),
      ocrState: serializer.fromJson<String>(json['ocrState']),
      ocrUpdatedAt: serializer.fromJson<int?>(json['ocrUpdatedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'documentId': serializer.toJson<String>(documentId),
      'position': serializer.toJson<int>(position),
      'backgroundKind': serializer.toJson<String>(backgroundKind),
      'templateId': serializer.toJson<String?>(templateId),
      'backgroundMediaId': serializer.toJson<String?>(backgroundMediaId),
      'pdfPageIndex': serializer.toJson<int?>(pdfPageIndex),
      'width': serializer.toJson<double>(width),
      'height': serializer.toJson<double>(height),
      'rotation': serializer.toJson<int>(rotation),
      'isInfinite': serializer.toJson<int>(isInfinite),
      'isBookmarked': serializer.toJson<int>(isBookmarked),
      'ocrState': serializer.toJson<String>(ocrState),
      'ocrUpdatedAt': serializer.toJson<int?>(ocrUpdatedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  PageRow copyWith({
    String? id,
    String? documentId,
    int? position,
    String? backgroundKind,
    Value<String?> templateId = const Value.absent(),
    Value<String?> backgroundMediaId = const Value.absent(),
    Value<int?> pdfPageIndex = const Value.absent(),
    double? width,
    double? height,
    int? rotation,
    int? isInfinite,
    int? isBookmarked,
    String? ocrState,
    Value<int?> ocrUpdatedAt = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => PageRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    position: position ?? this.position,
    backgroundKind: backgroundKind ?? this.backgroundKind,
    templateId: templateId.present ? templateId.value : this.templateId,
    backgroundMediaId: backgroundMediaId.present
        ? backgroundMediaId.value
        : this.backgroundMediaId,
    pdfPageIndex: pdfPageIndex.present ? pdfPageIndex.value : this.pdfPageIndex,
    width: width ?? this.width,
    height: height ?? this.height,
    rotation: rotation ?? this.rotation,
    isInfinite: isInfinite ?? this.isInfinite,
    isBookmarked: isBookmarked ?? this.isBookmarked,
    ocrState: ocrState ?? this.ocrState,
    ocrUpdatedAt: ocrUpdatedAt.present ? ocrUpdatedAt.value : this.ocrUpdatedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PageRow copyWithCompanion(PagesCompanion data) {
    return PageRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      position: data.position.present ? data.position.value : this.position,
      backgroundKind: data.backgroundKind.present
          ? data.backgroundKind.value
          : this.backgroundKind,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      backgroundMediaId: data.backgroundMediaId.present
          ? data.backgroundMediaId.value
          : this.backgroundMediaId,
      pdfPageIndex: data.pdfPageIndex.present
          ? data.pdfPageIndex.value
          : this.pdfPageIndex,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      rotation: data.rotation.present ? data.rotation.value : this.rotation,
      isInfinite: data.isInfinite.present
          ? data.isInfinite.value
          : this.isInfinite,
      isBookmarked: data.isBookmarked.present
          ? data.isBookmarked.value
          : this.isBookmarked,
      ocrState: data.ocrState.present ? data.ocrState.value : this.ocrState,
      ocrUpdatedAt: data.ocrUpdatedAt.present
          ? data.ocrUpdatedAt.value
          : this.ocrUpdatedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PageRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('backgroundKind: $backgroundKind, ')
          ..write('templateId: $templateId, ')
          ..write('backgroundMediaId: $backgroundMediaId, ')
          ..write('pdfPageIndex: $pdfPageIndex, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('rotation: $rotation, ')
          ..write('isInfinite: $isInfinite, ')
          ..write('isBookmarked: $isBookmarked, ')
          ..write('ocrState: $ocrState, ')
          ..write('ocrUpdatedAt: $ocrUpdatedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    position,
    backgroundKind,
    templateId,
    backgroundMediaId,
    pdfPageIndex,
    width,
    height,
    rotation,
    isInfinite,
    isBookmarked,
    ocrState,
    ocrUpdatedAt,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PageRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.position == this.position &&
          other.backgroundKind == this.backgroundKind &&
          other.templateId == this.templateId &&
          other.backgroundMediaId == this.backgroundMediaId &&
          other.pdfPageIndex == this.pdfPageIndex &&
          other.width == this.width &&
          other.height == this.height &&
          other.rotation == this.rotation &&
          other.isInfinite == this.isInfinite &&
          other.isBookmarked == this.isBookmarked &&
          other.ocrState == this.ocrState &&
          other.ocrUpdatedAt == this.ocrUpdatedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class PagesCompanion extends UpdateCompanion<PageRow> {
  final Value<String> id;
  final Value<String> documentId;
  final Value<int> position;
  final Value<String> backgroundKind;
  final Value<String?> templateId;
  final Value<String?> backgroundMediaId;
  final Value<int?> pdfPageIndex;
  final Value<double> width;
  final Value<double> height;
  final Value<int> rotation;
  final Value<int> isInfinite;
  final Value<int> isBookmarked;
  final Value<String> ocrState;
  final Value<int?> ocrUpdatedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const PagesCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.position = const Value.absent(),
    this.backgroundKind = const Value.absent(),
    this.templateId = const Value.absent(),
    this.backgroundMediaId = const Value.absent(),
    this.pdfPageIndex = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.rotation = const Value.absent(),
    this.isInfinite = const Value.absent(),
    this.isBookmarked = const Value.absent(),
    this.ocrState = const Value.absent(),
    this.ocrUpdatedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PagesCompanion.insert({
    required String id,
    required String documentId,
    required int position,
    this.backgroundKind = const Value.absent(),
    this.templateId = const Value.absent(),
    this.backgroundMediaId = const Value.absent(),
    this.pdfPageIndex = const Value.absent(),
    required double width,
    required double height,
    this.rotation = const Value.absent(),
    this.isInfinite = const Value.absent(),
    this.isBookmarked = const Value.absent(),
    this.ocrState = const Value.absent(),
    this.ocrUpdatedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       documentId = Value(documentId),
       position = Value(position),
       width = Value(width),
       height = Value(height);
  static Insertable<PageRow> custom({
    Expression<String>? id,
    Expression<String>? documentId,
    Expression<int>? position,
    Expression<String>? backgroundKind,
    Expression<String>? templateId,
    Expression<String>? backgroundMediaId,
    Expression<int>? pdfPageIndex,
    Expression<double>? width,
    Expression<double>? height,
    Expression<int>? rotation,
    Expression<int>? isInfinite,
    Expression<int>? isBookmarked,
    Expression<String>? ocrState,
    Expression<int>? ocrUpdatedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (position != null) 'position': position,
      if (backgroundKind != null) 'background_kind': backgroundKind,
      if (templateId != null) 'template_id': templateId,
      if (backgroundMediaId != null) 'background_media_id': backgroundMediaId,
      if (pdfPageIndex != null) 'pdf_page_index': pdfPageIndex,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (rotation != null) 'rotation': rotation,
      if (isInfinite != null) 'is_infinite': isInfinite,
      if (isBookmarked != null) 'is_bookmarked': isBookmarked,
      if (ocrState != null) 'ocr_state': ocrState,
      if (ocrUpdatedAt != null) 'ocr_updated_at': ocrUpdatedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PagesCompanion copyWith({
    Value<String>? id,
    Value<String>? documentId,
    Value<int>? position,
    Value<String>? backgroundKind,
    Value<String?>? templateId,
    Value<String?>? backgroundMediaId,
    Value<int?>? pdfPageIndex,
    Value<double>? width,
    Value<double>? height,
    Value<int>? rotation,
    Value<int>? isInfinite,
    Value<int>? isBookmarked,
    Value<String>? ocrState,
    Value<int?>? ocrUpdatedAt,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return PagesCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      position: position ?? this.position,
      backgroundKind: backgroundKind ?? this.backgroundKind,
      templateId: templateId ?? this.templateId,
      backgroundMediaId: backgroundMediaId ?? this.backgroundMediaId,
      pdfPageIndex: pdfPageIndex ?? this.pdfPageIndex,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      isInfinite: isInfinite ?? this.isInfinite,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      ocrState: ocrState ?? this.ocrState,
      ocrUpdatedAt: ocrUpdatedAt ?? this.ocrUpdatedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<String>(documentId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (backgroundKind.present) {
      map['background_kind'] = Variable<String>(backgroundKind.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (backgroundMediaId.present) {
      map['background_media_id'] = Variable<String>(backgroundMediaId.value);
    }
    if (pdfPageIndex.present) {
      map['pdf_page_index'] = Variable<int>(pdfPageIndex.value);
    }
    if (width.present) {
      map['width'] = Variable<double>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<double>(height.value);
    }
    if (rotation.present) {
      map['rotation'] = Variable<int>(rotation.value);
    }
    if (isInfinite.present) {
      map['is_infinite'] = Variable<int>(isInfinite.value);
    }
    if (isBookmarked.present) {
      map['is_bookmarked'] = Variable<int>(isBookmarked.value);
    }
    if (ocrState.present) {
      map['ocr_state'] = Variable<String>(ocrState.value);
    }
    if (ocrUpdatedAt.present) {
      map['ocr_updated_at'] = Variable<int>(ocrUpdatedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PagesCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('backgroundKind: $backgroundKind, ')
          ..write('templateId: $templateId, ')
          ..write('backgroundMediaId: $backgroundMediaId, ')
          ..write('pdfPageIndex: $pdfPageIndex, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('rotation: $rotation, ')
          ..write('isInfinite: $isInfinite, ')
          ..write('isBookmarked: $isBookmarked, ')
          ..write('ocrState: $ocrState, ')
          ..write('ocrUpdatedAt: $ocrUpdatedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PageObjectsTable extends PageObjects
    with TableInfo<$PageObjectsTable, PageObjectRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PageObjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<String> pageId = GeneratedColumn<String>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zIndexMeta = const VerificationMeta('zIndex');
  @override
  late final GeneratedColumn<int> zIndex = GeneratedColumn<int>(
    'z_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _xMeta = const VerificationMeta('x');
  @override
  late final GeneratedColumn<double> x = GeneratedColumn<double>(
    'x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _yMeta = const VerificationMeta('y');
  @override
  late final GeneratedColumn<double> y = GeneratedColumn<double>(
    'y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<double> width = GeneratedColumn<double>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<double> height = GeneratedColumn<double>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _rotationMeta = const VerificationMeta(
    'rotation',
  );
  @override
  late final GeneratedColumn<double> rotation = GeneratedColumn<double>(
    'rotation',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inkMeta = const VerificationMeta('ink');
  @override
  late final GeneratedColumn<Uint8List> ink = GeneratedColumn<Uint8List>(
    'ink',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _propsMeta = const VerificationMeta('props');
  @override
  late final GeneratedColumn<String> props = GeneratedColumn<String>(
    'props',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pageId,
    parentId,
    kind,
    zIndex,
    x,
    y,
    width,
    height,
    rotation,
    mediaId,
    ink,
    props,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'page_objects';
  @override
  VerificationContext validateIntegrity(
    Insertable<PageObjectRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('z_index')) {
      context.handle(
        _zIndexMeta,
        zIndex.isAcceptableOrUnknown(data['z_index']!, _zIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_zIndexMeta);
    }
    if (data.containsKey('x')) {
      context.handle(_xMeta, x.isAcceptableOrUnknown(data['x']!, _xMeta));
    }
    if (data.containsKey('y')) {
      context.handle(_yMeta, y.isAcceptableOrUnknown(data['y']!, _yMeta));
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('rotation')) {
      context.handle(
        _rotationMeta,
        rotation.isAcceptableOrUnknown(data['rotation']!, _rotationMeta),
      );
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    }
    if (data.containsKey('ink')) {
      context.handle(
        _inkMeta,
        ink.isAcceptableOrUnknown(data['ink']!, _inkMeta),
      );
    }
    if (data.containsKey('props')) {
      context.handle(
        _propsMeta,
        props.isAcceptableOrUnknown(data['props']!, _propsMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PageObjectRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PageObjectRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      zIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}z_index'],
      )!,
      x: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x'],
      )!,
      y: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}y'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height'],
      )!,
      rotation: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rotation'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      ),
      ink: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}ink'],
      ),
      props: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}props'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PageObjectsTable createAlias(String alias) {
    return $PageObjectsTable(attachedDatabase, alias);
  }
}

class PageObjectRow extends DataClass implements Insertable<PageObjectRow> {
  final String id;
  final String pageId;
  final String? parentId;
  final String kind;
  final int zIndex;
  final double x;
  final double y;
  final double width;
  final double height;
  final double rotation;
  final String? mediaId;
  final Uint8List? ink;
  final String props;
  final int createdAt;
  final int updatedAt;
  const PageObjectRow({
    required this.id,
    required this.pageId,
    this.parentId,
    required this.kind,
    required this.zIndex,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.rotation,
    this.mediaId,
    this.ink,
    required this.props,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['page_id'] = Variable<String>(pageId);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['kind'] = Variable<String>(kind);
    map['z_index'] = Variable<int>(zIndex);
    map['x'] = Variable<double>(x);
    map['y'] = Variable<double>(y);
    map['width'] = Variable<double>(width);
    map['height'] = Variable<double>(height);
    map['rotation'] = Variable<double>(rotation);
    if (!nullToAbsent || mediaId != null) {
      map['media_id'] = Variable<String>(mediaId);
    }
    if (!nullToAbsent || ink != null) {
      map['ink'] = Variable<Uint8List>(ink);
    }
    map['props'] = Variable<String>(props);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  PageObjectsCompanion toCompanion(bool nullToAbsent) {
    return PageObjectsCompanion(
      id: Value(id),
      pageId: Value(pageId),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      kind: Value(kind),
      zIndex: Value(zIndex),
      x: Value(x),
      y: Value(y),
      width: Value(width),
      height: Value(height),
      rotation: Value(rotation),
      mediaId: mediaId == null && nullToAbsent
          ? const Value.absent()
          : Value(mediaId),
      ink: ink == null && nullToAbsent ? const Value.absent() : Value(ink),
      props: Value(props),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory PageObjectRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PageObjectRow(
      id: serializer.fromJson<String>(json['id']),
      pageId: serializer.fromJson<String>(json['pageId']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      kind: serializer.fromJson<String>(json['kind']),
      zIndex: serializer.fromJson<int>(json['zIndex']),
      x: serializer.fromJson<double>(json['x']),
      y: serializer.fromJson<double>(json['y']),
      width: serializer.fromJson<double>(json['width']),
      height: serializer.fromJson<double>(json['height']),
      rotation: serializer.fromJson<double>(json['rotation']),
      mediaId: serializer.fromJson<String?>(json['mediaId']),
      ink: serializer.fromJson<Uint8List?>(json['ink']),
      props: serializer.fromJson<String>(json['props']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pageId': serializer.toJson<String>(pageId),
      'parentId': serializer.toJson<String?>(parentId),
      'kind': serializer.toJson<String>(kind),
      'zIndex': serializer.toJson<int>(zIndex),
      'x': serializer.toJson<double>(x),
      'y': serializer.toJson<double>(y),
      'width': serializer.toJson<double>(width),
      'height': serializer.toJson<double>(height),
      'rotation': serializer.toJson<double>(rotation),
      'mediaId': serializer.toJson<String?>(mediaId),
      'ink': serializer.toJson<Uint8List?>(ink),
      'props': serializer.toJson<String>(props),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  PageObjectRow copyWith({
    String? id,
    String? pageId,
    Value<String?> parentId = const Value.absent(),
    String? kind,
    int? zIndex,
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    Value<String?> mediaId = const Value.absent(),
    Value<Uint8List?> ink = const Value.absent(),
    String? props,
    int? createdAt,
    int? updatedAt,
  }) => PageObjectRow(
    id: id ?? this.id,
    pageId: pageId ?? this.pageId,
    parentId: parentId.present ? parentId.value : this.parentId,
    kind: kind ?? this.kind,
    zIndex: zIndex ?? this.zIndex,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    rotation: rotation ?? this.rotation,
    mediaId: mediaId.present ? mediaId.value : this.mediaId,
    ink: ink.present ? ink.value : this.ink,
    props: props ?? this.props,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PageObjectRow copyWithCompanion(PageObjectsCompanion data) {
    return PageObjectRow(
      id: data.id.present ? data.id.value : this.id,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      kind: data.kind.present ? data.kind.value : this.kind,
      zIndex: data.zIndex.present ? data.zIndex.value : this.zIndex,
      x: data.x.present ? data.x.value : this.x,
      y: data.y.present ? data.y.value : this.y,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      rotation: data.rotation.present ? data.rotation.value : this.rotation,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      ink: data.ink.present ? data.ink.value : this.ink,
      props: data.props.present ? data.props.value : this.props,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PageObjectRow(')
          ..write('id: $id, ')
          ..write('pageId: $pageId, ')
          ..write('parentId: $parentId, ')
          ..write('kind: $kind, ')
          ..write('zIndex: $zIndex, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('rotation: $rotation, ')
          ..write('mediaId: $mediaId, ')
          ..write('ink: $ink, ')
          ..write('props: $props, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    pageId,
    parentId,
    kind,
    zIndex,
    x,
    y,
    width,
    height,
    rotation,
    mediaId,
    $driftBlobEquality.hash(ink),
    props,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PageObjectRow &&
          other.id == this.id &&
          other.pageId == this.pageId &&
          other.parentId == this.parentId &&
          other.kind == this.kind &&
          other.zIndex == this.zIndex &&
          other.x == this.x &&
          other.y == this.y &&
          other.width == this.width &&
          other.height == this.height &&
          other.rotation == this.rotation &&
          other.mediaId == this.mediaId &&
          $driftBlobEquality.equals(other.ink, this.ink) &&
          other.props == this.props &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class PageObjectsCompanion extends UpdateCompanion<PageObjectRow> {
  final Value<String> id;
  final Value<String> pageId;
  final Value<String?> parentId;
  final Value<String> kind;
  final Value<int> zIndex;
  final Value<double> x;
  final Value<double> y;
  final Value<double> width;
  final Value<double> height;
  final Value<double> rotation;
  final Value<String?> mediaId;
  final Value<Uint8List?> ink;
  final Value<String> props;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const PageObjectsCompanion({
    this.id = const Value.absent(),
    this.pageId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.kind = const Value.absent(),
    this.zIndex = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.rotation = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.ink = const Value.absent(),
    this.props = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PageObjectsCompanion.insert({
    required String id,
    required String pageId,
    this.parentId = const Value.absent(),
    required String kind,
    required int zIndex,
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.rotation = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.ink = const Value.absent(),
    this.props = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       pageId = Value(pageId),
       kind = Value(kind),
       zIndex = Value(zIndex);
  static Insertable<PageObjectRow> custom({
    Expression<String>? id,
    Expression<String>? pageId,
    Expression<String>? parentId,
    Expression<String>? kind,
    Expression<int>? zIndex,
    Expression<double>? x,
    Expression<double>? y,
    Expression<double>? width,
    Expression<double>? height,
    Expression<double>? rotation,
    Expression<String>? mediaId,
    Expression<Uint8List>? ink,
    Expression<String>? props,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pageId != null) 'page_id': pageId,
      if (parentId != null) 'parent_id': parentId,
      if (kind != null) 'kind': kind,
      if (zIndex != null) 'z_index': zIndex,
      if (x != null) 'x': x,
      if (y != null) 'y': y,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (rotation != null) 'rotation': rotation,
      if (mediaId != null) 'media_id': mediaId,
      if (ink != null) 'ink': ink,
      if (props != null) 'props': props,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PageObjectsCompanion copyWith({
    Value<String>? id,
    Value<String>? pageId,
    Value<String?>? parentId,
    Value<String>? kind,
    Value<int>? zIndex,
    Value<double>? x,
    Value<double>? y,
    Value<double>? width,
    Value<double>? height,
    Value<double>? rotation,
    Value<String?>? mediaId,
    Value<Uint8List?>? ink,
    Value<String>? props,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return PageObjectsCompanion(
      id: id ?? this.id,
      pageId: pageId ?? this.pageId,
      parentId: parentId ?? this.parentId,
      kind: kind ?? this.kind,
      zIndex: zIndex ?? this.zIndex,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      mediaId: mediaId ?? this.mediaId,
      ink: ink ?? this.ink,
      props: props ?? this.props,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<String>(pageId.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (zIndex.present) {
      map['z_index'] = Variable<int>(zIndex.value);
    }
    if (x.present) {
      map['x'] = Variable<double>(x.value);
    }
    if (y.present) {
      map['y'] = Variable<double>(y.value);
    }
    if (width.present) {
      map['width'] = Variable<double>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<double>(height.value);
    }
    if (rotation.present) {
      map['rotation'] = Variable<double>(rotation.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (ink.present) {
      map['ink'] = Variable<Uint8List>(ink.value);
    }
    if (props.present) {
      map['props'] = Variable<String>(props.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PageObjectsCompanion(')
          ..write('id: $id, ')
          ..write('pageId: $pageId, ')
          ..write('parentId: $parentId, ')
          ..write('kind: $kind, ')
          ..write('zIndex: $zIndex, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('rotation: $rotation, ')
          ..write('mediaId: $mediaId, ')
          ..write('ink: $ink, ')
          ..write('props: $props, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutlineEntriesTable extends OutlineEntries
    with TableInfo<$OutlineEntriesTable, OutlineEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutlineEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<String> documentId = GeneratedColumn<String>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<String> pageId = GeneratedColumn<String>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _headingTextMeta = const VerificationMeta(
    'headingText',
  );
  @override
  late final GeneratedColumn<String> headingText = GeneratedColumn<String>(
    'heading_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    pageId,
    headingText,
    position,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outline_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutlineEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('heading_text')) {
      context.handle(
        _headingTextMeta,
        headingText.isAcceptableOrUnknown(
          data['heading_text']!,
          _headingTextMeta,
        ),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OutlineEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutlineEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_id'],
      )!,
      headingText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}heading_text'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $OutlineEntriesTable createAlias(String alias) {
    return $OutlineEntriesTable(attachedDatabase, alias);
  }
}

class OutlineEntryRow extends DataClass implements Insertable<OutlineEntryRow> {
  final String id;
  final String documentId;
  final String pageId;
  final String headingText;
  final int position;
  final int createdAt;
  final int updatedAt;
  const OutlineEntryRow({
    required this.id,
    required this.documentId,
    required this.pageId,
    required this.headingText,
    required this.position,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['document_id'] = Variable<String>(documentId);
    map['page_id'] = Variable<String>(pageId);
    map['heading_text'] = Variable<String>(headingText);
    map['position'] = Variable<int>(position);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  OutlineEntriesCompanion toCompanion(bool nullToAbsent) {
    return OutlineEntriesCompanion(
      id: Value(id),
      documentId: Value(documentId),
      pageId: Value(pageId),
      headingText: Value(headingText),
      position: Value(position),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory OutlineEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutlineEntryRow(
      id: serializer.fromJson<String>(json['id']),
      documentId: serializer.fromJson<String>(json['documentId']),
      pageId: serializer.fromJson<String>(json['pageId']),
      headingText: serializer.fromJson<String>(json['headingText']),
      position: serializer.fromJson<int>(json['position']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'documentId': serializer.toJson<String>(documentId),
      'pageId': serializer.toJson<String>(pageId),
      'headingText': serializer.toJson<String>(headingText),
      'position': serializer.toJson<int>(position),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  OutlineEntryRow copyWith({
    String? id,
    String? documentId,
    String? pageId,
    String? headingText,
    int? position,
    int? createdAt,
    int? updatedAt,
  }) => OutlineEntryRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    pageId: pageId ?? this.pageId,
    headingText: headingText ?? this.headingText,
    position: position ?? this.position,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  OutlineEntryRow copyWithCompanion(OutlineEntriesCompanion data) {
    return OutlineEntryRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      headingText: data.headingText.present
          ? data.headingText.value
          : this.headingText,
      position: data.position.present ? data.position.value : this.position,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutlineEntryRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('pageId: $pageId, ')
          ..write('headingText: $headingText, ')
          ..write('position: $position, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    pageId,
    headingText,
    position,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutlineEntryRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.pageId == this.pageId &&
          other.headingText == this.headingText &&
          other.position == this.position &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class OutlineEntriesCompanion extends UpdateCompanion<OutlineEntryRow> {
  final Value<String> id;
  final Value<String> documentId;
  final Value<String> pageId;
  final Value<String> headingText;
  final Value<int> position;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const OutlineEntriesCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.headingText = const Value.absent(),
    this.position = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutlineEntriesCompanion.insert({
    required String id,
    required String documentId,
    required String pageId,
    this.headingText = const Value.absent(),
    required int position,
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       documentId = Value(documentId),
       pageId = Value(pageId),
       position = Value(position);
  static Insertable<OutlineEntryRow> custom({
    Expression<String>? id,
    Expression<String>? documentId,
    Expression<String>? pageId,
    Expression<String>? headingText,
    Expression<int>? position,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (pageId != null) 'page_id': pageId,
      if (headingText != null) 'heading_text': headingText,
      if (position != null) 'position': position,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutlineEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? documentId,
    Value<String>? pageId,
    Value<String>? headingText,
    Value<int>? position,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return OutlineEntriesCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      pageId: pageId ?? this.pageId,
      headingText: headingText ?? this.headingText,
      position: position ?? this.position,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<String>(documentId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<String>(pageId.value);
    }
    if (headingText.present) {
      map['heading_text'] = Variable<String>(headingText.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutlineEntriesCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('pageId: $pageId, ')
          ..write('headingText: $headingText, ')
          ..write('position: $position, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecordingsTable extends Recordings
    with TableInfo<$RecordingsTable, RecordingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecordingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<String> documentId = GeneratedColumn<String>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<String> pageId = GeneratedColumn<String>(
    'page_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    documentId,
    pageId,
    mediaId,
    title,
    durationMs,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recordings';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecordingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecordingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecordingRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_id'],
      ),
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $RecordingsTable createAlias(String alias) {
    return $RecordingsTable(attachedDatabase, alias);
  }
}

class RecordingRow extends DataClass implements Insertable<RecordingRow> {
  final String id;
  final String documentId;
  final String? pageId;
  final String mediaId;
  final String title;
  final int durationMs;
  final int createdAt;
  final int updatedAt;
  const RecordingRow({
    required this.id,
    required this.documentId,
    this.pageId,
    required this.mediaId,
    required this.title,
    required this.durationMs,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['document_id'] = Variable<String>(documentId);
    if (!nullToAbsent || pageId != null) {
      map['page_id'] = Variable<String>(pageId);
    }
    map['media_id'] = Variable<String>(mediaId);
    map['title'] = Variable<String>(title);
    map['duration_ms'] = Variable<int>(durationMs);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  RecordingsCompanion toCompanion(bool nullToAbsent) {
    return RecordingsCompanion(
      id: Value(id),
      documentId: Value(documentId),
      pageId: pageId == null && nullToAbsent
          ? const Value.absent()
          : Value(pageId),
      mediaId: Value(mediaId),
      title: Value(title),
      durationMs: Value(durationMs),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory RecordingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecordingRow(
      id: serializer.fromJson<String>(json['id']),
      documentId: serializer.fromJson<String>(json['documentId']),
      pageId: serializer.fromJson<String?>(json['pageId']),
      mediaId: serializer.fromJson<String>(json['mediaId']),
      title: serializer.fromJson<String>(json['title']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'documentId': serializer.toJson<String>(documentId),
      'pageId': serializer.toJson<String?>(pageId),
      'mediaId': serializer.toJson<String>(mediaId),
      'title': serializer.toJson<String>(title),
      'durationMs': serializer.toJson<int>(durationMs),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  RecordingRow copyWith({
    String? id,
    String? documentId,
    Value<String?> pageId = const Value.absent(),
    String? mediaId,
    String? title,
    int? durationMs,
    int? createdAt,
    int? updatedAt,
  }) => RecordingRow(
    id: id ?? this.id,
    documentId: documentId ?? this.documentId,
    pageId: pageId.present ? pageId.value : this.pageId,
    mediaId: mediaId ?? this.mediaId,
    title: title ?? this.title,
    durationMs: durationMs ?? this.durationMs,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  RecordingRow copyWithCompanion(RecordingsCompanion data) {
    return RecordingRow(
      id: data.id.present ? data.id.value : this.id,
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      title: data.title.present ? data.title.value : this.title,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecordingRow(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('pageId: $pageId, ')
          ..write('mediaId: $mediaId, ')
          ..write('title: $title, ')
          ..write('durationMs: $durationMs, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentId,
    pageId,
    mediaId,
    title,
    durationMs,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecordingRow &&
          other.id == this.id &&
          other.documentId == this.documentId &&
          other.pageId == this.pageId &&
          other.mediaId == this.mediaId &&
          other.title == this.title &&
          other.durationMs == this.durationMs &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class RecordingsCompanion extends UpdateCompanion<RecordingRow> {
  final Value<String> id;
  final Value<String> documentId;
  final Value<String?> pageId;
  final Value<String> mediaId;
  final Value<String> title;
  final Value<int> durationMs;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const RecordingsCompanion({
    this.id = const Value.absent(),
    this.documentId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.title = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecordingsCompanion.insert({
    required String id,
    required String documentId,
    this.pageId = const Value.absent(),
    required String mediaId,
    this.title = const Value.absent(),
    required int durationMs,
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       documentId = Value(documentId),
       mediaId = Value(mediaId),
       durationMs = Value(durationMs);
  static Insertable<RecordingRow> custom({
    Expression<String>? id,
    Expression<String>? documentId,
    Expression<String>? pageId,
    Expression<String>? mediaId,
    Expression<String>? title,
    Expression<int>? durationMs,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (documentId != null) 'document_id': documentId,
      if (pageId != null) 'page_id': pageId,
      if (mediaId != null) 'media_id': mediaId,
      if (title != null) 'title': title,
      if (durationMs != null) 'duration_ms': durationMs,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecordingsCompanion copyWith({
    Value<String>? id,
    Value<String>? documentId,
    Value<String?>? pageId,
    Value<String>? mediaId,
    Value<String>? title,
    Value<int>? durationMs,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return RecordingsCompanion(
      id: id ?? this.id,
      documentId: documentId ?? this.documentId,
      pageId: pageId ?? this.pageId,
      mediaId: mediaId ?? this.mediaId,
      title: title ?? this.title,
      durationMs: durationMs ?? this.durationMs,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (documentId.present) {
      map['document_id'] = Variable<String>(documentId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<String>(pageId.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecordingsCompanion(')
          ..write('id: $id, ')
          ..write('documentId: $documentId, ')
          ..write('pageId: $pageId, ')
          ..write('mediaId: $mediaId, ')
          ..write('title: $title, ')
          ..write('durationMs: $durationMs, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OpenTabsTable extends OpenTabs
    with TableInfo<$OpenTabsTable, OpenTabRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OpenTabsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _documentIdMeta = const VerificationMeta(
    'documentId',
  );
  @override
  late final GeneratedColumn<String> documentId = GeneratedColumn<String>(
    'document_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<String> pageId = GeneratedColumn<String>(
    'page_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scrollOffsetMeta = const VerificationMeta(
    'scrollOffset',
  );
  @override
  late final GeneratedColumn<double> scrollOffset = GeneratedColumn<double>(
    'scroll_offset',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta(
    'openedAt',
  );
  @override
  late final GeneratedColumn<int> openedAt = GeneratedColumn<int>(
    'opened_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    documentId,
    position,
    pageId,
    scrollOffset,
    isActive,
    openedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'open_tabs';
  @override
  VerificationContext validateIntegrity(
    Insertable<OpenTabRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('document_id')) {
      context.handle(
        _documentIdMeta,
        documentId.isAcceptableOrUnknown(data['document_id']!, _documentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_documentIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    }
    if (data.containsKey('scroll_offset')) {
      context.handle(
        _scrollOffsetMeta,
        scrollOffset.isAcceptableOrUnknown(
          data['scroll_offset']!,
          _scrollOffsetMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('opened_at')) {
      context.handle(
        _openedAtMeta,
        openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {documentId};
  @override
  OpenTabRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OpenTabRow(
      documentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}document_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_id'],
      ),
      scrollOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}scroll_offset'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_active'],
      )!,
      openedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opened_at'],
      )!,
    );
  }

  @override
  $OpenTabsTable createAlias(String alias) {
    return $OpenTabsTable(attachedDatabase, alias);
  }
}

class OpenTabRow extends DataClass implements Insertable<OpenTabRow> {
  final String documentId;
  final int position;
  final String? pageId;
  final double scrollOffset;
  final int isActive;
  final int openedAt;
  const OpenTabRow({
    required this.documentId,
    required this.position,
    this.pageId,
    required this.scrollOffset,
    required this.isActive,
    required this.openedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['document_id'] = Variable<String>(documentId);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || pageId != null) {
      map['page_id'] = Variable<String>(pageId);
    }
    map['scroll_offset'] = Variable<double>(scrollOffset);
    map['is_active'] = Variable<int>(isActive);
    map['opened_at'] = Variable<int>(openedAt);
    return map;
  }

  OpenTabsCompanion toCompanion(bool nullToAbsent) {
    return OpenTabsCompanion(
      documentId: Value(documentId),
      position: Value(position),
      pageId: pageId == null && nullToAbsent
          ? const Value.absent()
          : Value(pageId),
      scrollOffset: Value(scrollOffset),
      isActive: Value(isActive),
      openedAt: Value(openedAt),
    );
  }

  factory OpenTabRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OpenTabRow(
      documentId: serializer.fromJson<String>(json['documentId']),
      position: serializer.fromJson<int>(json['position']),
      pageId: serializer.fromJson<String?>(json['pageId']),
      scrollOffset: serializer.fromJson<double>(json['scrollOffset']),
      isActive: serializer.fromJson<int>(json['isActive']),
      openedAt: serializer.fromJson<int>(json['openedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'documentId': serializer.toJson<String>(documentId),
      'position': serializer.toJson<int>(position),
      'pageId': serializer.toJson<String?>(pageId),
      'scrollOffset': serializer.toJson<double>(scrollOffset),
      'isActive': serializer.toJson<int>(isActive),
      'openedAt': serializer.toJson<int>(openedAt),
    };
  }

  OpenTabRow copyWith({
    String? documentId,
    int? position,
    Value<String?> pageId = const Value.absent(),
    double? scrollOffset,
    int? isActive,
    int? openedAt,
  }) => OpenTabRow(
    documentId: documentId ?? this.documentId,
    position: position ?? this.position,
    pageId: pageId.present ? pageId.value : this.pageId,
    scrollOffset: scrollOffset ?? this.scrollOffset,
    isActive: isActive ?? this.isActive,
    openedAt: openedAt ?? this.openedAt,
  );
  OpenTabRow copyWithCompanion(OpenTabsCompanion data) {
    return OpenTabRow(
      documentId: data.documentId.present
          ? data.documentId.value
          : this.documentId,
      position: data.position.present ? data.position.value : this.position,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      scrollOffset: data.scrollOffset.present
          ? data.scrollOffset.value
          : this.scrollOffset,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OpenTabRow(')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('pageId: $pageId, ')
          ..write('scrollOffset: $scrollOffset, ')
          ..write('isActive: $isActive, ')
          ..write('openedAt: $openedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    documentId,
    position,
    pageId,
    scrollOffset,
    isActive,
    openedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OpenTabRow &&
          other.documentId == this.documentId &&
          other.position == this.position &&
          other.pageId == this.pageId &&
          other.scrollOffset == this.scrollOffset &&
          other.isActive == this.isActive &&
          other.openedAt == this.openedAt);
}

class OpenTabsCompanion extends UpdateCompanion<OpenTabRow> {
  final Value<String> documentId;
  final Value<int> position;
  final Value<String?> pageId;
  final Value<double> scrollOffset;
  final Value<int> isActive;
  final Value<int> openedAt;
  final Value<int> rowid;
  const OpenTabsCompanion({
    this.documentId = const Value.absent(),
    this.position = const Value.absent(),
    this.pageId = const Value.absent(),
    this.scrollOffset = const Value.absent(),
    this.isActive = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OpenTabsCompanion.insert({
    required String documentId,
    required int position,
    this.pageId = const Value.absent(),
    this.scrollOffset = const Value.absent(),
    this.isActive = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : documentId = Value(documentId),
       position = Value(position);
  static Insertable<OpenTabRow> custom({
    Expression<String>? documentId,
    Expression<int>? position,
    Expression<String>? pageId,
    Expression<double>? scrollOffset,
    Expression<int>? isActive,
    Expression<int>? openedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (documentId != null) 'document_id': documentId,
      if (position != null) 'position': position,
      if (pageId != null) 'page_id': pageId,
      if (scrollOffset != null) 'scroll_offset': scrollOffset,
      if (isActive != null) 'is_active': isActive,
      if (openedAt != null) 'opened_at': openedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OpenTabsCompanion copyWith({
    Value<String>? documentId,
    Value<int>? position,
    Value<String?>? pageId,
    Value<double>? scrollOffset,
    Value<int>? isActive,
    Value<int>? openedAt,
    Value<int>? rowid,
  }) {
    return OpenTabsCompanion(
      documentId: documentId ?? this.documentId,
      position: position ?? this.position,
      pageId: pageId ?? this.pageId,
      scrollOffset: scrollOffset ?? this.scrollOffset,
      isActive: isActive ?? this.isActive,
      openedAt: openedAt ?? this.openedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (documentId.present) {
      map['document_id'] = Variable<String>(documentId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<String>(pageId.value);
    }
    if (scrollOffset.present) {
      map['scroll_offset'] = Variable<double>(scrollOffset.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<int>(openedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OpenTabsCompanion(')
          ..write('documentId: $documentId, ')
          ..write('position: $position, ')
          ..write('pageId: $pageId, ')
          ..write('scrollOffset: $scrollOffset, ')
          ..write('isActive: $isActive, ')
          ..write('openedAt: $openedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Yerel Kullanıcı'),
  );
  static const VerificationMeta _avatarInitialMeta = const VerificationMeta(
    'avatarInitial',
  );
  @override
  late final GeneratedColumn<String> avatarInitial = GeneratedColumn<String>(
    'avatar_initial',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _themeMeta = const VerificationMeta('theme');
  @override
  late final GeneratedColumn<String> theme = GeneratedColumn<String>(
    'theme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('system'),
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('tr'),
  );
  static const VerificationMeta _quickResumeMeta = const VerificationMeta(
    'quickResume',
  );
  @override
  late final GeneratedColumn<int> quickResume = GeneratedColumn<int>(
    'quick_resume',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _openAsTabsMeta = const VerificationMeta(
    'openAsTabs',
  );
  @override
  late final GeneratedColumn<int> openAsTabs = GeneratedColumn<int>(
    'open_as_tabs',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _alignObjectsMeta = const VerificationMeta(
    'alignObjects',
  );
  @override
  late final GeneratedColumn<int> alignObjects = GeneratedColumn<int>(
    'align_objects',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _toolbarItemsMeta = const VerificationMeta(
    'toolbarItems',
  );
  @override
  late final GeneratedColumn<String> toolbarItems = GeneratedColumn<String>(
    'toolbar_items',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toolStylesMeta = const VerificationMeta(
    'toolStyles',
  );
  @override
  late final GeneratedColumn<String> toolStyles = GeneratedColumn<String>(
    'tool_styles',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lassoFilterMeta = const VerificationMeta(
    'lassoFilter',
  );
  @override
  late final GeneratedColumn<String> lassoFilter = GeneratedColumn<String>(
    'lasso_filter',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultTemplateIdMeta = const VerificationMeta(
    'defaultTemplateId',
  );
  @override
  late final GeneratedColumn<String> defaultTemplateId =
      GeneratedColumn<String>(
        'default_template_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _defaultCoverKeyMeta = const VerificationMeta(
    'defaultCoverKey',
  );
  @override
  late final GeneratedColumn<String> defaultCoverKey = GeneratedColumn<String>(
    'default_cover_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('plain_brown'),
  );
  static const VerificationMeta _defaultPaperColorMeta = const VerificationMeta(
    'defaultPaperColor',
  );
  @override
  late final GeneratedColumn<String> defaultPaperColor =
      GeneratedColumn<String>(
        'default_paper_color',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('yellow'),
      );
  static const VerificationMeta _defaultLanguageMeta = const VerificationMeta(
    'defaultLanguage',
  );
  @override
  late final GeneratedColumn<String> defaultLanguage = GeneratedColumn<String>(
    'default_language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('tr'),
  );
  static const VerificationMeta _defaultOrientationMeta =
      const VerificationMeta('defaultOrientation');
  @override
  late final GeneratedColumn<String> defaultOrientation =
      GeneratedColumn<String>(
        'default_orientation',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('portrait'),
      );
  static const VerificationMeta _lastOpenedDocumentIdMeta =
      const VerificationMeta('lastOpenedDocumentId');
  @override
  late final GeneratedColumn<String> lastOpenedDocumentId =
      GeneratedColumn<String>(
        'last_opened_document_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastOpenedPageIdMeta = const VerificationMeta(
    'lastOpenedPageId',
  );
  @override
  late final GeneratedColumn<String> lastOpenedPageId = GeneratedColumn<String>(
    'last_opened_page_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    avatarInitial,
    theme,
    locale,
    quickResume,
    openAsTabs,
    alignObjects,
    toolbarItems,
    toolStyles,
    lassoFilter,
    defaultTemplateId,
    defaultCoverKey,
    defaultPaperColor,
    defaultLanguage,
    defaultOrientation,
    lastOpenedDocumentId,
    lastOpenedPageId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('avatar_initial')) {
      context.handle(
        _avatarInitialMeta,
        avatarInitial.isAcceptableOrUnknown(
          data['avatar_initial']!,
          _avatarInitialMeta,
        ),
      );
    }
    if (data.containsKey('theme')) {
      context.handle(
        _themeMeta,
        theme.isAcceptableOrUnknown(data['theme']!, _themeMeta),
      );
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    }
    if (data.containsKey('quick_resume')) {
      context.handle(
        _quickResumeMeta,
        quickResume.isAcceptableOrUnknown(
          data['quick_resume']!,
          _quickResumeMeta,
        ),
      );
    }
    if (data.containsKey('open_as_tabs')) {
      context.handle(
        _openAsTabsMeta,
        openAsTabs.isAcceptableOrUnknown(
          data['open_as_tabs']!,
          _openAsTabsMeta,
        ),
      );
    }
    if (data.containsKey('align_objects')) {
      context.handle(
        _alignObjectsMeta,
        alignObjects.isAcceptableOrUnknown(
          data['align_objects']!,
          _alignObjectsMeta,
        ),
      );
    }
    if (data.containsKey('toolbar_items')) {
      context.handle(
        _toolbarItemsMeta,
        toolbarItems.isAcceptableOrUnknown(
          data['toolbar_items']!,
          _toolbarItemsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_toolbarItemsMeta);
    }
    if (data.containsKey('tool_styles')) {
      context.handle(
        _toolStylesMeta,
        toolStyles.isAcceptableOrUnknown(data['tool_styles']!, _toolStylesMeta),
      );
    } else if (isInserting) {
      context.missing(_toolStylesMeta);
    }
    if (data.containsKey('lasso_filter')) {
      context.handle(
        _lassoFilterMeta,
        lassoFilter.isAcceptableOrUnknown(
          data['lasso_filter']!,
          _lassoFilterMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lassoFilterMeta);
    }
    if (data.containsKey('default_template_id')) {
      context.handle(
        _defaultTemplateIdMeta,
        defaultTemplateId.isAcceptableOrUnknown(
          data['default_template_id']!,
          _defaultTemplateIdMeta,
        ),
      );
    }
    if (data.containsKey('default_cover_key')) {
      context.handle(
        _defaultCoverKeyMeta,
        defaultCoverKey.isAcceptableOrUnknown(
          data['default_cover_key']!,
          _defaultCoverKeyMeta,
        ),
      );
    }
    if (data.containsKey('default_paper_color')) {
      context.handle(
        _defaultPaperColorMeta,
        defaultPaperColor.isAcceptableOrUnknown(
          data['default_paper_color']!,
          _defaultPaperColorMeta,
        ),
      );
    }
    if (data.containsKey('default_language')) {
      context.handle(
        _defaultLanguageMeta,
        defaultLanguage.isAcceptableOrUnknown(
          data['default_language']!,
          _defaultLanguageMeta,
        ),
      );
    }
    if (data.containsKey('default_orientation')) {
      context.handle(
        _defaultOrientationMeta,
        defaultOrientation.isAcceptableOrUnknown(
          data['default_orientation']!,
          _defaultOrientationMeta,
        ),
      );
    }
    if (data.containsKey('last_opened_document_id')) {
      context.handle(
        _lastOpenedDocumentIdMeta,
        lastOpenedDocumentId.isAcceptableOrUnknown(
          data['last_opened_document_id']!,
          _lastOpenedDocumentIdMeta,
        ),
      );
    }
    if (data.containsKey('last_opened_page_id')) {
      context.handle(
        _lastOpenedPageIdMeta,
        lastOpenedPageId.isAcceptableOrUnknown(
          data['last_opened_page_id']!,
          _lastOpenedPageIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      avatarInitial: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}avatar_initial'],
      ),
      theme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme'],
      )!,
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      quickResume: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quick_resume'],
      )!,
      openAsTabs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}open_as_tabs'],
      )!,
      alignObjects: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}align_objects'],
      )!,
      toolbarItems: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}toolbar_items'],
      )!,
      toolStyles: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tool_styles'],
      )!,
      lassoFilter: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lasso_filter'],
      )!,
      defaultTemplateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_template_id'],
      ),
      defaultCoverKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_cover_key'],
      )!,
      defaultPaperColor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_paper_color'],
      )!,
      defaultLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_language'],
      )!,
      defaultOrientation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_orientation'],
      )!,
      lastOpenedDocumentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_opened_document_id'],
      ),
      lastOpenedPageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_opened_page_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSettingsRow extends DataClass implements Insertable<AppSettingsRow> {
  final int id;
  final String displayName;
  final String? avatarInitial;
  final String theme;
  final String locale;
  final int quickResume;
  final int openAsTabs;
  final int alignObjects;
  final String toolbarItems;
  final String toolStyles;
  final String lassoFilter;
  final String? defaultTemplateId;
  final String defaultCoverKey;
  final String defaultPaperColor;
  final String defaultLanguage;
  final String defaultOrientation;
  final String? lastOpenedDocumentId;
  final String? lastOpenedPageId;
  final int createdAt;
  final int updatedAt;
  const AppSettingsRow({
    required this.id,
    required this.displayName,
    this.avatarInitial,
    required this.theme,
    required this.locale,
    required this.quickResume,
    required this.openAsTabs,
    required this.alignObjects,
    required this.toolbarItems,
    required this.toolStyles,
    required this.lassoFilter,
    this.defaultTemplateId,
    required this.defaultCoverKey,
    required this.defaultPaperColor,
    required this.defaultLanguage,
    required this.defaultOrientation,
    this.lastOpenedDocumentId,
    this.lastOpenedPageId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['display_name'] = Variable<String>(displayName);
    if (!nullToAbsent || avatarInitial != null) {
      map['avatar_initial'] = Variable<String>(avatarInitial);
    }
    map['theme'] = Variable<String>(theme);
    map['locale'] = Variable<String>(locale);
    map['quick_resume'] = Variable<int>(quickResume);
    map['open_as_tabs'] = Variable<int>(openAsTabs);
    map['align_objects'] = Variable<int>(alignObjects);
    map['toolbar_items'] = Variable<String>(toolbarItems);
    map['tool_styles'] = Variable<String>(toolStyles);
    map['lasso_filter'] = Variable<String>(lassoFilter);
    if (!nullToAbsent || defaultTemplateId != null) {
      map['default_template_id'] = Variable<String>(defaultTemplateId);
    }
    map['default_cover_key'] = Variable<String>(defaultCoverKey);
    map['default_paper_color'] = Variable<String>(defaultPaperColor);
    map['default_language'] = Variable<String>(defaultLanguage);
    map['default_orientation'] = Variable<String>(defaultOrientation);
    if (!nullToAbsent || lastOpenedDocumentId != null) {
      map['last_opened_document_id'] = Variable<String>(lastOpenedDocumentId);
    }
    if (!nullToAbsent || lastOpenedPageId != null) {
      map['last_opened_page_id'] = Variable<String>(lastOpenedPageId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      id: Value(id),
      displayName: Value(displayName),
      avatarInitial: avatarInitial == null && nullToAbsent
          ? const Value.absent()
          : Value(avatarInitial),
      theme: Value(theme),
      locale: Value(locale),
      quickResume: Value(quickResume),
      openAsTabs: Value(openAsTabs),
      alignObjects: Value(alignObjects),
      toolbarItems: Value(toolbarItems),
      toolStyles: Value(toolStyles),
      lassoFilter: Value(lassoFilter),
      defaultTemplateId: defaultTemplateId == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultTemplateId),
      defaultCoverKey: Value(defaultCoverKey),
      defaultPaperColor: Value(defaultPaperColor),
      defaultLanguage: Value(defaultLanguage),
      defaultOrientation: Value(defaultOrientation),
      lastOpenedDocumentId: lastOpenedDocumentId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOpenedDocumentId),
      lastOpenedPageId: lastOpenedPageId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOpenedPageId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingsRow(
      id: serializer.fromJson<int>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      avatarInitial: serializer.fromJson<String?>(json['avatarInitial']),
      theme: serializer.fromJson<String>(json['theme']),
      locale: serializer.fromJson<String>(json['locale']),
      quickResume: serializer.fromJson<int>(json['quickResume']),
      openAsTabs: serializer.fromJson<int>(json['openAsTabs']),
      alignObjects: serializer.fromJson<int>(json['alignObjects']),
      toolbarItems: serializer.fromJson<String>(json['toolbarItems']),
      toolStyles: serializer.fromJson<String>(json['toolStyles']),
      lassoFilter: serializer.fromJson<String>(json['lassoFilter']),
      defaultTemplateId: serializer.fromJson<String?>(
        json['defaultTemplateId'],
      ),
      defaultCoverKey: serializer.fromJson<String>(json['defaultCoverKey']),
      defaultPaperColor: serializer.fromJson<String>(json['defaultPaperColor']),
      defaultLanguage: serializer.fromJson<String>(json['defaultLanguage']),
      defaultOrientation: serializer.fromJson<String>(
        json['defaultOrientation'],
      ),
      lastOpenedDocumentId: serializer.fromJson<String?>(
        json['lastOpenedDocumentId'],
      ),
      lastOpenedPageId: serializer.fromJson<String?>(json['lastOpenedPageId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'displayName': serializer.toJson<String>(displayName),
      'avatarInitial': serializer.toJson<String?>(avatarInitial),
      'theme': serializer.toJson<String>(theme),
      'locale': serializer.toJson<String>(locale),
      'quickResume': serializer.toJson<int>(quickResume),
      'openAsTabs': serializer.toJson<int>(openAsTabs),
      'alignObjects': serializer.toJson<int>(alignObjects),
      'toolbarItems': serializer.toJson<String>(toolbarItems),
      'toolStyles': serializer.toJson<String>(toolStyles),
      'lassoFilter': serializer.toJson<String>(lassoFilter),
      'defaultTemplateId': serializer.toJson<String?>(defaultTemplateId),
      'defaultCoverKey': serializer.toJson<String>(defaultCoverKey),
      'defaultPaperColor': serializer.toJson<String>(defaultPaperColor),
      'defaultLanguage': serializer.toJson<String>(defaultLanguage),
      'defaultOrientation': serializer.toJson<String>(defaultOrientation),
      'lastOpenedDocumentId': serializer.toJson<String?>(lastOpenedDocumentId),
      'lastOpenedPageId': serializer.toJson<String?>(lastOpenedPageId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  AppSettingsRow copyWith({
    int? id,
    String? displayName,
    Value<String?> avatarInitial = const Value.absent(),
    String? theme,
    String? locale,
    int? quickResume,
    int? openAsTabs,
    int? alignObjects,
    String? toolbarItems,
    String? toolStyles,
    String? lassoFilter,
    Value<String?> defaultTemplateId = const Value.absent(),
    String? defaultCoverKey,
    String? defaultPaperColor,
    String? defaultLanguage,
    String? defaultOrientation,
    Value<String?> lastOpenedDocumentId = const Value.absent(),
    Value<String?> lastOpenedPageId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => AppSettingsRow(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    avatarInitial: avatarInitial.present
        ? avatarInitial.value
        : this.avatarInitial,
    theme: theme ?? this.theme,
    locale: locale ?? this.locale,
    quickResume: quickResume ?? this.quickResume,
    openAsTabs: openAsTabs ?? this.openAsTabs,
    alignObjects: alignObjects ?? this.alignObjects,
    toolbarItems: toolbarItems ?? this.toolbarItems,
    toolStyles: toolStyles ?? this.toolStyles,
    lassoFilter: lassoFilter ?? this.lassoFilter,
    defaultTemplateId: defaultTemplateId.present
        ? defaultTemplateId.value
        : this.defaultTemplateId,
    defaultCoverKey: defaultCoverKey ?? this.defaultCoverKey,
    defaultPaperColor: defaultPaperColor ?? this.defaultPaperColor,
    defaultLanguage: defaultLanguage ?? this.defaultLanguage,
    defaultOrientation: defaultOrientation ?? this.defaultOrientation,
    lastOpenedDocumentId: lastOpenedDocumentId.present
        ? lastOpenedDocumentId.value
        : this.lastOpenedDocumentId,
    lastOpenedPageId: lastOpenedPageId.present
        ? lastOpenedPageId.value
        : this.lastOpenedPageId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  AppSettingsRow copyWithCompanion(AppSettingsCompanion data) {
    return AppSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      avatarInitial: data.avatarInitial.present
          ? data.avatarInitial.value
          : this.avatarInitial,
      theme: data.theme.present ? data.theme.value : this.theme,
      locale: data.locale.present ? data.locale.value : this.locale,
      quickResume: data.quickResume.present
          ? data.quickResume.value
          : this.quickResume,
      openAsTabs: data.openAsTabs.present
          ? data.openAsTabs.value
          : this.openAsTabs,
      alignObjects: data.alignObjects.present
          ? data.alignObjects.value
          : this.alignObjects,
      toolbarItems: data.toolbarItems.present
          ? data.toolbarItems.value
          : this.toolbarItems,
      toolStyles: data.toolStyles.present
          ? data.toolStyles.value
          : this.toolStyles,
      lassoFilter: data.lassoFilter.present
          ? data.lassoFilter.value
          : this.lassoFilter,
      defaultTemplateId: data.defaultTemplateId.present
          ? data.defaultTemplateId.value
          : this.defaultTemplateId,
      defaultCoverKey: data.defaultCoverKey.present
          ? data.defaultCoverKey.value
          : this.defaultCoverKey,
      defaultPaperColor: data.defaultPaperColor.present
          ? data.defaultPaperColor.value
          : this.defaultPaperColor,
      defaultLanguage: data.defaultLanguage.present
          ? data.defaultLanguage.value
          : this.defaultLanguage,
      defaultOrientation: data.defaultOrientation.present
          ? data.defaultOrientation.value
          : this.defaultOrientation,
      lastOpenedDocumentId: data.lastOpenedDocumentId.present
          ? data.lastOpenedDocumentId.value
          : this.lastOpenedDocumentId,
      lastOpenedPageId: data.lastOpenedPageId.present
          ? data.lastOpenedPageId.value
          : this.lastOpenedPageId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsRow(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('avatarInitial: $avatarInitial, ')
          ..write('theme: $theme, ')
          ..write('locale: $locale, ')
          ..write('quickResume: $quickResume, ')
          ..write('openAsTabs: $openAsTabs, ')
          ..write('alignObjects: $alignObjects, ')
          ..write('toolbarItems: $toolbarItems, ')
          ..write('toolStyles: $toolStyles, ')
          ..write('lassoFilter: $lassoFilter, ')
          ..write('defaultTemplateId: $defaultTemplateId, ')
          ..write('defaultCoverKey: $defaultCoverKey, ')
          ..write('defaultPaperColor: $defaultPaperColor, ')
          ..write('defaultLanguage: $defaultLanguage, ')
          ..write('defaultOrientation: $defaultOrientation, ')
          ..write('lastOpenedDocumentId: $lastOpenedDocumentId, ')
          ..write('lastOpenedPageId: $lastOpenedPageId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    avatarInitial,
    theme,
    locale,
    quickResume,
    openAsTabs,
    alignObjects,
    toolbarItems,
    toolStyles,
    lassoFilter,
    defaultTemplateId,
    defaultCoverKey,
    defaultPaperColor,
    defaultLanguage,
    defaultOrientation,
    lastOpenedDocumentId,
    lastOpenedPageId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingsRow &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.avatarInitial == this.avatarInitial &&
          other.theme == this.theme &&
          other.locale == this.locale &&
          other.quickResume == this.quickResume &&
          other.openAsTabs == this.openAsTabs &&
          other.alignObjects == this.alignObjects &&
          other.toolbarItems == this.toolbarItems &&
          other.toolStyles == this.toolStyles &&
          other.lassoFilter == this.lassoFilter &&
          other.defaultTemplateId == this.defaultTemplateId &&
          other.defaultCoverKey == this.defaultCoverKey &&
          other.defaultPaperColor == this.defaultPaperColor &&
          other.defaultLanguage == this.defaultLanguage &&
          other.defaultOrientation == this.defaultOrientation &&
          other.lastOpenedDocumentId == this.lastOpenedDocumentId &&
          other.lastOpenedPageId == this.lastOpenedPageId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class AppSettingsCompanion extends UpdateCompanion<AppSettingsRow> {
  final Value<int> id;
  final Value<String> displayName;
  final Value<String?> avatarInitial;
  final Value<String> theme;
  final Value<String> locale;
  final Value<int> quickResume;
  final Value<int> openAsTabs;
  final Value<int> alignObjects;
  final Value<String> toolbarItems;
  final Value<String> toolStyles;
  final Value<String> lassoFilter;
  final Value<String?> defaultTemplateId;
  final Value<String> defaultCoverKey;
  final Value<String> defaultPaperColor;
  final Value<String> defaultLanguage;
  final Value<String> defaultOrientation;
  final Value<String?> lastOpenedDocumentId;
  final Value<String?> lastOpenedPageId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.avatarInitial = const Value.absent(),
    this.theme = const Value.absent(),
    this.locale = const Value.absent(),
    this.quickResume = const Value.absent(),
    this.openAsTabs = const Value.absent(),
    this.alignObjects = const Value.absent(),
    this.toolbarItems = const Value.absent(),
    this.toolStyles = const Value.absent(),
    this.lassoFilter = const Value.absent(),
    this.defaultTemplateId = const Value.absent(),
    this.defaultCoverKey = const Value.absent(),
    this.defaultPaperColor = const Value.absent(),
    this.defaultLanguage = const Value.absent(),
    this.defaultOrientation = const Value.absent(),
    this.lastOpenedDocumentId = const Value.absent(),
    this.lastOpenedPageId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.avatarInitial = const Value.absent(),
    this.theme = const Value.absent(),
    this.locale = const Value.absent(),
    this.quickResume = const Value.absent(),
    this.openAsTabs = const Value.absent(),
    this.alignObjects = const Value.absent(),
    required String toolbarItems,
    required String toolStyles,
    required String lassoFilter,
    this.defaultTemplateId = const Value.absent(),
    this.defaultCoverKey = const Value.absent(),
    this.defaultPaperColor = const Value.absent(),
    this.defaultLanguage = const Value.absent(),
    this.defaultOrientation = const Value.absent(),
    this.lastOpenedDocumentId = const Value.absent(),
    this.lastOpenedPageId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : toolbarItems = Value(toolbarItems),
       toolStyles = Value(toolStyles),
       lassoFilter = Value(lassoFilter);
  static Insertable<AppSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? displayName,
    Expression<String>? avatarInitial,
    Expression<String>? theme,
    Expression<String>? locale,
    Expression<int>? quickResume,
    Expression<int>? openAsTabs,
    Expression<int>? alignObjects,
    Expression<String>? toolbarItems,
    Expression<String>? toolStyles,
    Expression<String>? lassoFilter,
    Expression<String>? defaultTemplateId,
    Expression<String>? defaultCoverKey,
    Expression<String>? defaultPaperColor,
    Expression<String>? defaultLanguage,
    Expression<String>? defaultOrientation,
    Expression<String>? lastOpenedDocumentId,
    Expression<String>? lastOpenedPageId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (avatarInitial != null) 'avatar_initial': avatarInitial,
      if (theme != null) 'theme': theme,
      if (locale != null) 'locale': locale,
      if (quickResume != null) 'quick_resume': quickResume,
      if (openAsTabs != null) 'open_as_tabs': openAsTabs,
      if (alignObjects != null) 'align_objects': alignObjects,
      if (toolbarItems != null) 'toolbar_items': toolbarItems,
      if (toolStyles != null) 'tool_styles': toolStyles,
      if (lassoFilter != null) 'lasso_filter': lassoFilter,
      if (defaultTemplateId != null) 'default_template_id': defaultTemplateId,
      if (defaultCoverKey != null) 'default_cover_key': defaultCoverKey,
      if (defaultPaperColor != null) 'default_paper_color': defaultPaperColor,
      if (defaultLanguage != null) 'default_language': defaultLanguage,
      if (defaultOrientation != null) 'default_orientation': defaultOrientation,
      if (lastOpenedDocumentId != null)
        'last_opened_document_id': lastOpenedDocumentId,
      if (lastOpenedPageId != null) 'last_opened_page_id': lastOpenedPageId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  AppSettingsCompanion copyWith({
    Value<int>? id,
    Value<String>? displayName,
    Value<String?>? avatarInitial,
    Value<String>? theme,
    Value<String>? locale,
    Value<int>? quickResume,
    Value<int>? openAsTabs,
    Value<int>? alignObjects,
    Value<String>? toolbarItems,
    Value<String>? toolStyles,
    Value<String>? lassoFilter,
    Value<String?>? defaultTemplateId,
    Value<String>? defaultCoverKey,
    Value<String>? defaultPaperColor,
    Value<String>? defaultLanguage,
    Value<String>? defaultOrientation,
    Value<String?>? lastOpenedDocumentId,
    Value<String?>? lastOpenedPageId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      avatarInitial: avatarInitial ?? this.avatarInitial,
      theme: theme ?? this.theme,
      locale: locale ?? this.locale,
      quickResume: quickResume ?? this.quickResume,
      openAsTabs: openAsTabs ?? this.openAsTabs,
      alignObjects: alignObjects ?? this.alignObjects,
      toolbarItems: toolbarItems ?? this.toolbarItems,
      toolStyles: toolStyles ?? this.toolStyles,
      lassoFilter: lassoFilter ?? this.lassoFilter,
      defaultTemplateId: defaultTemplateId ?? this.defaultTemplateId,
      defaultCoverKey: defaultCoverKey ?? this.defaultCoverKey,
      defaultPaperColor: defaultPaperColor ?? this.defaultPaperColor,
      defaultLanguage: defaultLanguage ?? this.defaultLanguage,
      defaultOrientation: defaultOrientation ?? this.defaultOrientation,
      lastOpenedDocumentId: lastOpenedDocumentId ?? this.lastOpenedDocumentId,
      lastOpenedPageId: lastOpenedPageId ?? this.lastOpenedPageId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (avatarInitial.present) {
      map['avatar_initial'] = Variable<String>(avatarInitial.value);
    }
    if (theme.present) {
      map['theme'] = Variable<String>(theme.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (quickResume.present) {
      map['quick_resume'] = Variable<int>(quickResume.value);
    }
    if (openAsTabs.present) {
      map['open_as_tabs'] = Variable<int>(openAsTabs.value);
    }
    if (alignObjects.present) {
      map['align_objects'] = Variable<int>(alignObjects.value);
    }
    if (toolbarItems.present) {
      map['toolbar_items'] = Variable<String>(toolbarItems.value);
    }
    if (toolStyles.present) {
      map['tool_styles'] = Variable<String>(toolStyles.value);
    }
    if (lassoFilter.present) {
      map['lasso_filter'] = Variable<String>(lassoFilter.value);
    }
    if (defaultTemplateId.present) {
      map['default_template_id'] = Variable<String>(defaultTemplateId.value);
    }
    if (defaultCoverKey.present) {
      map['default_cover_key'] = Variable<String>(defaultCoverKey.value);
    }
    if (defaultPaperColor.present) {
      map['default_paper_color'] = Variable<String>(defaultPaperColor.value);
    }
    if (defaultLanguage.present) {
      map['default_language'] = Variable<String>(defaultLanguage.value);
    }
    if (defaultOrientation.present) {
      map['default_orientation'] = Variable<String>(defaultOrientation.value);
    }
    if (lastOpenedDocumentId.present) {
      map['last_opened_document_id'] = Variable<String>(
        lastOpenedDocumentId.value,
      );
    }
    if (lastOpenedPageId.present) {
      map['last_opened_page_id'] = Variable<String>(lastOpenedPageId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('avatarInitial: $avatarInitial, ')
          ..write('theme: $theme, ')
          ..write('locale: $locale, ')
          ..write('quickResume: $quickResume, ')
          ..write('openAsTabs: $openAsTabs, ')
          ..write('alignObjects: $alignObjects, ')
          ..write('toolbarItems: $toolbarItems, ')
          ..write('toolStyles: $toolStyles, ')
          ..write('lassoFilter: $lassoFilter, ')
          ..write('defaultTemplateId: $defaultTemplateId, ')
          ..write('defaultCoverKey: $defaultCoverKey, ')
          ..write('defaultPaperColor: $defaultPaperColor, ')
          ..write('defaultLanguage: $defaultLanguage, ')
          ..write('defaultOrientation: $defaultOrientation, ')
          ..write('lastOpenedDocumentId: $lastOpenedDocumentId, ')
          ..write('lastOpenedPageId: $lastOpenedPageId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TemplatesTable templates = $TemplatesTable(this);
  late final $MediaFilesTable mediaFiles = $MediaFilesTable(this);
  late final $FoldersTable folders = $FoldersTable(this);
  late final $DocumentsTable documents = $DocumentsTable(this);
  late final $PagesTable pages = $PagesTable(this);
  late final $PageObjectsTable pageObjects = $PageObjectsTable(this);
  late final $OutlineEntriesTable outlineEntries = $OutlineEntriesTable(this);
  late final $RecordingsTable recordings = $RecordingsTable(this);
  late final $OpenTabsTable openTabs = $OpenTabsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    templates,
    mediaFiles,
    folders,
    documents,
    pages,
    pageObjects,
    outlineEntries,
    recordings,
    openTabs,
    appSettings,
  ];
}

typedef $$TemplatesTableCreateCompanionBuilder = TemplatesCompanion Function({
  required String id,
  required String name,
  required String category,
  required String paperStyle,
  Value<String> paperSize,
  Value<String> paperColor,
  Value<String> language,
  Value<String> orientation,
  Value<String> coverKey,
  required int sortOrder,
  Value<int> isBuiltin,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});
typedef $$TemplatesTableUpdateCompanionBuilder = TemplatesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> category,
  Value<String> paperStyle,
  Value<String> paperSize,
  Value<String> paperColor,
  Value<String> language,
  Value<String> orientation,
  Value<String> coverKey,
  Value<int> sortOrder,
  Value<int> isBuiltin,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$TemplatesTableFilterComposer
    extends Composer<_$AppDatabase, $TemplatesTable> {
  $$TemplatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paperStyle => $composableBuilder(
    column: $table.paperStyle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paperSize => $composableBuilder(
    column: $table.paperSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paperColor => $composableBuilder(
    column: $table.paperColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverKey => $composableBuilder(
    column: $table.coverKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isBuiltin => $composableBuilder(
    column: $table.isBuiltin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TemplatesTableOrderingComposer
    extends Composer<_$AppDatabase, $TemplatesTable> {
  $$TemplatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paperStyle => $composableBuilder(
    column: $table.paperStyle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paperSize => $composableBuilder(
    column: $table.paperSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paperColor => $composableBuilder(
    column: $table.paperColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverKey => $composableBuilder(
    column: $table.coverKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isBuiltin => $composableBuilder(
    column: $table.isBuiltin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TemplatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TemplatesTable> {
  $$TemplatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get paperStyle => $composableBuilder(
    column: $table.paperStyle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paperSize =>
      $composableBuilder(column: $table.paperSize, builder: (column) => column);

  GeneratedColumn<String> get paperColor => $composableBuilder(
    column: $table.paperColor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverKey =>
      $composableBuilder(column: $table.coverKey, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get isBuiltin =>
      $composableBuilder(column: $table.isBuiltin, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TemplatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TemplatesTable,
          TemplateRow,
          $$TemplatesTableFilterComposer,
          $$TemplatesTableOrderingComposer,
          $$TemplatesTableAnnotationComposer,
          $$TemplatesTableCreateCompanionBuilder,
          $$TemplatesTableUpdateCompanionBuilder,
          (
            TemplateRow,
            BaseReferences<_$AppDatabase, $TemplatesTable, TemplateRow>,
          ),
          TemplateRow,
          PrefetchHooks Function()
        > {
  $$TemplatesTableTableManager(_$AppDatabase db, $TemplatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> paperStyle = const Value.absent(),
                Value<String> paperSize = const Value.absent(),
                Value<String> paperColor = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> orientation = const Value.absent(),
                Value<String> coverKey = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> isBuiltin = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplatesCompanion(
                id: id,
                name: name,
                category: category,
                paperStyle: paperStyle,
                paperSize: paperSize,
                paperColor: paperColor,
                language: language,
                orientation: orientation,
                coverKey: coverKey,
                sortOrder: sortOrder,
                isBuiltin: isBuiltin,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String category,
                required String paperStyle,
                Value<String> paperSize = const Value.absent(),
                Value<String> paperColor = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> orientation = const Value.absent(),
                Value<String> coverKey = const Value.absent(),
                required int sortOrder,
                Value<int> isBuiltin = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplatesCompanion.insert(
                id: id,
                name: name,
                category: category,
                paperStyle: paperStyle,
                paperSize: paperSize,
                paperColor: paperColor,
                language: language,
                orientation: orientation,
                coverKey: coverKey,
                sortOrder: sortOrder,
                isBuiltin: isBuiltin,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TemplatesTable, TemplateRow>(table),
                  BaseReferences<_$AppDatabase, $TemplatesTable, TemplateRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TemplatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TemplatesTable,
      TemplateRow,
      $$TemplatesTableFilterComposer,
      $$TemplatesTableOrderingComposer,
      $$TemplatesTableAnnotationComposer,
      $$TemplatesTableCreateCompanionBuilder,
      $$TemplatesTableUpdateCompanionBuilder,
      (
        TemplateRow,
        BaseReferences<_$AppDatabase, $TemplatesTable, TemplateRow>,
      ),
      TemplateRow,
      PrefetchHooks Function()
    >;
typedef $$MediaFilesTableCreateCompanionBuilder = MediaFilesCompanion Function({
  required String id,
  required String kind,
  required String storagePath,
  required String mimeType,
  required int byteSize,
  Value<String?> sha256,
  Value<int?> width,
  Value<int?> height,
  Value<int?> durationMs,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});
typedef $$MediaFilesTableUpdateCompanionBuilder = MediaFilesCompanion Function({
  Value<String> id,
  Value<String> kind,
  Value<String> storagePath,
  Value<String> mimeType,
  Value<int> byteSize,
  Value<String?> sha256,
  Value<int?> width,
  Value<int?> height,
  Value<int?> durationMs,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$MediaFilesTableFilterComposer
    extends Composer<_$AppDatabase, $MediaFilesTable> {
  $$MediaFilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storagePath => $composableBuilder(
    column: $table.storagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get byteSize => $composableBuilder(
    column: $table.byteSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaFilesTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaFilesTable> {
  $$MediaFilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storagePath => $composableBuilder(
    column: $table.storagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get byteSize => $composableBuilder(
    column: $table.byteSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaFilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaFilesTable> {
  $$MediaFilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get storagePath => $composableBuilder(
    column: $table.storagePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get byteSize =>
      $composableBuilder(column: $table.byteSize, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MediaFilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MediaFilesTable,
          MediaFileRow,
          $$MediaFilesTableFilterComposer,
          $$MediaFilesTableOrderingComposer,
          $$MediaFilesTableAnnotationComposer,
          $$MediaFilesTableCreateCompanionBuilder,
          $$MediaFilesTableUpdateCompanionBuilder,
          (
            MediaFileRow,
            BaseReferences<_$AppDatabase, $MediaFilesTable, MediaFileRow>,
          ),
          MediaFileRow,
          PrefetchHooks Function()
        > {
  $$MediaFilesTableTableManager(_$AppDatabase db, $MediaFilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaFilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaFilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaFilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> storagePath = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<int> byteSize = const Value.absent(),
                Value<String?> sha256 = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaFilesCompanion(
                id: id,
                kind: kind,
                storagePath: storagePath,
                mimeType: mimeType,
                byteSize: byteSize,
                sha256: sha256,
                width: width,
                height: height,
                durationMs: durationMs,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required String storagePath,
                required String mimeType,
                required int byteSize,
                Value<String?> sha256 = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaFilesCompanion.insert(
                id: id,
                kind: kind,
                storagePath: storagePath,
                mimeType: mimeType,
                byteSize: byteSize,
                sha256: sha256,
                width: width,
                height: height,
                durationMs: durationMs,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MediaFilesTable, MediaFileRow>(table),
                  BaseReferences<_$AppDatabase, $MediaFilesTable, MediaFileRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaFilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MediaFilesTable,
      MediaFileRow,
      $$MediaFilesTableFilterComposer,
      $$MediaFilesTableOrderingComposer,
      $$MediaFilesTableAnnotationComposer,
      $$MediaFilesTableCreateCompanionBuilder,
      $$MediaFilesTableUpdateCompanionBuilder,
      (
        MediaFileRow,
        BaseReferences<_$AppDatabase, $MediaFilesTable, MediaFileRow>,
      ),
      MediaFileRow,
      PrefetchHooks Function()
    >;
typedef $$FoldersTableCreateCompanionBuilder = FoldersCompanion Function({
  required String id,
  Value<String?> parentId,
  required String name,
  required String nameFolded,
  Value<String?> colorKey,
  Value<String?> coverKey,
  Value<int> isFavorite,
  Value<int?> deletedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});
typedef $$FoldersTableUpdateCompanionBuilder = FoldersCompanion Function({
  Value<String> id,
  Value<String?> parentId,
  Value<String> name,
  Value<String> nameFolded,
  Value<String?> colorKey,
  Value<String?> coverKey,
  Value<int> isFavorite,
  Value<int?> deletedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$FoldersTableFilterComposer
    extends Composer<_$AppDatabase, $FoldersTable> {
  $$FoldersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameFolded => $composableBuilder(
    column: $table.nameFolded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorKey => $composableBuilder(
    column: $table.colorKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverKey => $composableBuilder(
    column: $table.coverKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FoldersTableOrderingComposer
    extends Composer<_$AppDatabase, $FoldersTable> {
  $$FoldersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameFolded => $composableBuilder(
    column: $table.nameFolded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorKey => $composableBuilder(
    column: $table.colorKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverKey => $composableBuilder(
    column: $table.coverKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FoldersTableAnnotationComposer
    extends Composer<_$AppDatabase, $FoldersTable> {
  $$FoldersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get nameFolded => $composableBuilder(
    column: $table.nameFolded,
    builder: (column) => column,
  );

  GeneratedColumn<String> get colorKey =>
      $composableBuilder(column: $table.colorKey, builder: (column) => column);

  GeneratedColumn<String> get coverKey =>
      $composableBuilder(column: $table.coverKey, builder: (column) => column);

  GeneratedColumn<int> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$FoldersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FoldersTable,
          FolderRow,
          $$FoldersTableFilterComposer,
          $$FoldersTableOrderingComposer,
          $$FoldersTableAnnotationComposer,
          $$FoldersTableCreateCompanionBuilder,
          $$FoldersTableUpdateCompanionBuilder,
          (FolderRow, BaseReferences<_$AppDatabase, $FoldersTable, FolderRow>),
          FolderRow,
          PrefetchHooks Function()
        > {
  $$FoldersTableTableManager(_$AppDatabase db, $FoldersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FoldersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FoldersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> nameFolded = const Value.absent(),
                Value<String?> colorKey = const Value.absent(),
                Value<String?> coverKey = const Value.absent(),
                Value<int> isFavorite = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FoldersCompanion(
                id: id,
                parentId: parentId,
                name: name,
                nameFolded: nameFolded,
                colorKey: colorKey,
                coverKey: coverKey,
                isFavorite: isFavorite,
                deletedAt: deletedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> parentId = const Value.absent(),
                required String name,
                required String nameFolded,
                Value<String?> colorKey = const Value.absent(),
                Value<String?> coverKey = const Value.absent(),
                Value<int> isFavorite = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FoldersCompanion.insert(
                id: id,
                parentId: parentId,
                name: name,
                nameFolded: nameFolded,
                colorKey: colorKey,
                coverKey: coverKey,
                isFavorite: isFavorite,
                deletedAt: deletedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FoldersTable, FolderRow>(table),
                  BaseReferences<_$AppDatabase, $FoldersTable, FolderRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FoldersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FoldersTable,
      FolderRow,
      $$FoldersTableFilterComposer,
      $$FoldersTableOrderingComposer,
      $$FoldersTableAnnotationComposer,
      $$FoldersTableCreateCompanionBuilder,
      $$FoldersTableUpdateCompanionBuilder,
      (FolderRow, BaseReferences<_$AppDatabase, $FoldersTable, FolderRow>),
      FolderRow,
      PrefetchHooks Function()
    >;
typedef $$DocumentsTableCreateCompanionBuilder = DocumentsCompanion Function({
  required String id,
  Value<String?> folderId,
  required String type,
  required String title,
  required String titleFolded,
  Value<String?> templateId,
  Value<String> coverKey,
  Value<String> paperColor,
  Value<String> orientation,
  Value<String> language,
  Value<String> scrollDirection,
  Value<String?> sourceMediaId,
  Value<int> isFavorite,
  Value<int?> lastOpenedAt,
  Value<int?> deletedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});
typedef $$DocumentsTableUpdateCompanionBuilder = DocumentsCompanion Function({
  Value<String> id,
  Value<String?> folderId,
  Value<String> type,
  Value<String> title,
  Value<String> titleFolded,
  Value<String?> templateId,
  Value<String> coverKey,
  Value<String> paperColor,
  Value<String> orientation,
  Value<String> language,
  Value<String> scrollDirection,
  Value<String?> sourceMediaId,
  Value<int> isFavorite,
  Value<int?> lastOpenedAt,
  Value<int?> deletedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$DocumentsTableFilterComposer
    extends Composer<_$AppDatabase, $DocumentsTable> {
  $$DocumentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleFolded => $composableBuilder(
    column: $table.titleFolded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverKey => $composableBuilder(
    column: $table.coverKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paperColor => $composableBuilder(
    column: $table.paperColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scrollDirection => $composableBuilder(
    column: $table.scrollDirection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceMediaId => $composableBuilder(
    column: $table.sourceMediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DocumentsTableOrderingComposer
    extends Composer<_$AppDatabase, $DocumentsTable> {
  $$DocumentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleFolded => $composableBuilder(
    column: $table.titleFolded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverKey => $composableBuilder(
    column: $table.coverKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paperColor => $composableBuilder(
    column: $table.paperColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scrollDirection => $composableBuilder(
    column: $table.scrollDirection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceMediaId => $composableBuilder(
    column: $table.sourceMediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DocumentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DocumentsTable> {
  $$DocumentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get folderId =>
      $composableBuilder(column: $table.folderId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleFolded => $composableBuilder(
    column: $table.titleFolded,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverKey =>
      $composableBuilder(column: $table.coverKey, builder: (column) => column);

  GeneratedColumn<String> get paperColor => $composableBuilder(
    column: $table.paperColor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get scrollDirection => $composableBuilder(
    column: $table.scrollDirection,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceMediaId => $composableBuilder(
    column: $table.sourceMediaId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DocumentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DocumentsTable,
          DocumentRow,
          $$DocumentsTableFilterComposer,
          $$DocumentsTableOrderingComposer,
          $$DocumentsTableAnnotationComposer,
          $$DocumentsTableCreateCompanionBuilder,
          $$DocumentsTableUpdateCompanionBuilder,
          (
            DocumentRow,
            BaseReferences<_$AppDatabase, $DocumentsTable, DocumentRow>,
          ),
          DocumentRow,
          PrefetchHooks Function()
        > {
  $$DocumentsTableTableManager(_$AppDatabase db, $DocumentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DocumentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DocumentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DocumentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> folderId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> titleFolded = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<String> coverKey = const Value.absent(),
                Value<String> paperColor = const Value.absent(),
                Value<String> orientation = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> scrollDirection = const Value.absent(),
                Value<String?> sourceMediaId = const Value.absent(),
                Value<int> isFavorite = const Value.absent(),
                Value<int?> lastOpenedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DocumentsCompanion(
                id: id,
                folderId: folderId,
                type: type,
                title: title,
                titleFolded: titleFolded,
                templateId: templateId,
                coverKey: coverKey,
                paperColor: paperColor,
                orientation: orientation,
                language: language,
                scrollDirection: scrollDirection,
                sourceMediaId: sourceMediaId,
                isFavorite: isFavorite,
                lastOpenedAt: lastOpenedAt,
                deletedAt: deletedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> folderId = const Value.absent(),
                required String type,
                required String title,
                required String titleFolded,
                Value<String?> templateId = const Value.absent(),
                Value<String> coverKey = const Value.absent(),
                Value<String> paperColor = const Value.absent(),
                Value<String> orientation = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> scrollDirection = const Value.absent(),
                Value<String?> sourceMediaId = const Value.absent(),
                Value<int> isFavorite = const Value.absent(),
                Value<int?> lastOpenedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DocumentsCompanion.insert(
                id: id,
                folderId: folderId,
                type: type,
                title: title,
                titleFolded: titleFolded,
                templateId: templateId,
                coverKey: coverKey,
                paperColor: paperColor,
                orientation: orientation,
                language: language,
                scrollDirection: scrollDirection,
                sourceMediaId: sourceMediaId,
                isFavorite: isFavorite,
                lastOpenedAt: lastOpenedAt,
                deletedAt: deletedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DocumentsTable, DocumentRow>(table),
                  BaseReferences<_$AppDatabase, $DocumentsTable, DocumentRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DocumentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DocumentsTable,
      DocumentRow,
      $$DocumentsTableFilterComposer,
      $$DocumentsTableOrderingComposer,
      $$DocumentsTableAnnotationComposer,
      $$DocumentsTableCreateCompanionBuilder,
      $$DocumentsTableUpdateCompanionBuilder,
      (
        DocumentRow,
        BaseReferences<_$AppDatabase, $DocumentsTable, DocumentRow>,
      ),
      DocumentRow,
      PrefetchHooks Function()
    >;
typedef $$PagesTableCreateCompanionBuilder = PagesCompanion Function({
  required String id,
  required String documentId,
  required int position,
  Value<String> backgroundKind,
  Value<String?> templateId,
  Value<String?> backgroundMediaId,
  Value<int?> pdfPageIndex,
  required double width,
  required double height,
  Value<int> rotation,
  Value<int> isInfinite,
  Value<int> isBookmarked,
  Value<String> ocrState,
  Value<int?> ocrUpdatedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});
typedef $$PagesTableUpdateCompanionBuilder = PagesCompanion Function({
  Value<String> id,
  Value<String> documentId,
  Value<int> position,
  Value<String> backgroundKind,
  Value<String?> templateId,
  Value<String?> backgroundMediaId,
  Value<int?> pdfPageIndex,
  Value<double> width,
  Value<double> height,
  Value<int> rotation,
  Value<int> isInfinite,
  Value<int> isBookmarked,
  Value<String> ocrState,
  Value<int?> ocrUpdatedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$PagesTableFilterComposer extends Composer<_$AppDatabase, $PagesTable> {
  $$PagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backgroundKind => $composableBuilder(
    column: $table.backgroundKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backgroundMediaId => $composableBuilder(
    column: $table.backgroundMediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pdfPageIndex => $composableBuilder(
    column: $table.pdfPageIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rotation => $composableBuilder(
    column: $table.rotation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isInfinite => $composableBuilder(
    column: $table.isInfinite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isBookmarked => $composableBuilder(
    column: $table.isBookmarked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ocrState => $composableBuilder(
    column: $table.ocrState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ocrUpdatedAt => $composableBuilder(
    column: $table.ocrUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PagesTableOrderingComposer
    extends Composer<_$AppDatabase, $PagesTable> {
  $$PagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backgroundKind => $composableBuilder(
    column: $table.backgroundKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backgroundMediaId => $composableBuilder(
    column: $table.backgroundMediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pdfPageIndex => $composableBuilder(
    column: $table.pdfPageIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rotation => $composableBuilder(
    column: $table.rotation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isInfinite => $composableBuilder(
    column: $table.isInfinite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isBookmarked => $composableBuilder(
    column: $table.isBookmarked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ocrState => $composableBuilder(
    column: $table.ocrState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ocrUpdatedAt => $composableBuilder(
    column: $table.ocrUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PagesTable> {
  $$PagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get backgroundKind => $composableBuilder(
    column: $table.backgroundKind,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get backgroundMediaId => $composableBuilder(
    column: $table.backgroundMediaId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pdfPageIndex => $composableBuilder(
    column: $table.pdfPageIndex,
    builder: (column) => column,
  );

  GeneratedColumn<double> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<double> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get rotation =>
      $composableBuilder(column: $table.rotation, builder: (column) => column);

  GeneratedColumn<int> get isInfinite => $composableBuilder(
    column: $table.isInfinite,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isBookmarked => $composableBuilder(
    column: $table.isBookmarked,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ocrState =>
      $composableBuilder(column: $table.ocrState, builder: (column) => column);

  GeneratedColumn<int> get ocrUpdatedAt => $composableBuilder(
    column: $table.ocrUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PagesTable,
          PageRow,
          $$PagesTableFilterComposer,
          $$PagesTableOrderingComposer,
          $$PagesTableAnnotationComposer,
          $$PagesTableCreateCompanionBuilder,
          $$PagesTableUpdateCompanionBuilder,
          (PageRow, BaseReferences<_$AppDatabase, $PagesTable, PageRow>),
          PageRow,
          PrefetchHooks Function()
        > {
  $$PagesTableTableManager(_$AppDatabase db, $PagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> documentId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> backgroundKind = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<String?> backgroundMediaId = const Value.absent(),
                Value<int?> pdfPageIndex = const Value.absent(),
                Value<double> width = const Value.absent(),
                Value<double> height = const Value.absent(),
                Value<int> rotation = const Value.absent(),
                Value<int> isInfinite = const Value.absent(),
                Value<int> isBookmarked = const Value.absent(),
                Value<String> ocrState = const Value.absent(),
                Value<int?> ocrUpdatedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PagesCompanion(
                id: id,
                documentId: documentId,
                position: position,
                backgroundKind: backgroundKind,
                templateId: templateId,
                backgroundMediaId: backgroundMediaId,
                pdfPageIndex: pdfPageIndex,
                width: width,
                height: height,
                rotation: rotation,
                isInfinite: isInfinite,
                isBookmarked: isBookmarked,
                ocrState: ocrState,
                ocrUpdatedAt: ocrUpdatedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String documentId,
                required int position,
                Value<String> backgroundKind = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<String?> backgroundMediaId = const Value.absent(),
                Value<int?> pdfPageIndex = const Value.absent(),
                required double width,
                required double height,
                Value<int> rotation = const Value.absent(),
                Value<int> isInfinite = const Value.absent(),
                Value<int> isBookmarked = const Value.absent(),
                Value<String> ocrState = const Value.absent(),
                Value<int?> ocrUpdatedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PagesCompanion.insert(
                id: id,
                documentId: documentId,
                position: position,
                backgroundKind: backgroundKind,
                templateId: templateId,
                backgroundMediaId: backgroundMediaId,
                pdfPageIndex: pdfPageIndex,
                width: width,
                height: height,
                rotation: rotation,
                isInfinite: isInfinite,
                isBookmarked: isBookmarked,
                ocrState: ocrState,
                ocrUpdatedAt: ocrUpdatedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PagesTable, PageRow>(table),
                  BaseReferences<_$AppDatabase, $PagesTable, PageRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PagesTable,
      PageRow,
      $$PagesTableFilterComposer,
      $$PagesTableOrderingComposer,
      $$PagesTableAnnotationComposer,
      $$PagesTableCreateCompanionBuilder,
      $$PagesTableUpdateCompanionBuilder,
      (PageRow, BaseReferences<_$AppDatabase, $PagesTable, PageRow>),
      PageRow,
      PrefetchHooks Function()
    >;
typedef $$PageObjectsTableCreateCompanionBuilder =
    PageObjectsCompanion Function({
      required String id,
      required String pageId,
      Value<String?> parentId,
      required String kind,
      required int zIndex,
      Value<double> x,
      Value<double> y,
      Value<double> width,
      Value<double> height,
      Value<double> rotation,
      Value<String?> mediaId,
      Value<Uint8List?> ink,
      Value<String> props,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });
typedef $$PageObjectsTableUpdateCompanionBuilder =
    PageObjectsCompanion Function({
      Value<String> id,
      Value<String> pageId,
      Value<String?> parentId,
      Value<String> kind,
      Value<int> zIndex,
      Value<double> x,
      Value<double> y,
      Value<double> width,
      Value<double> height,
      Value<double> rotation,
      Value<String?> mediaId,
      Value<Uint8List?> ink,
      Value<String> props,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$PageObjectsTableFilterComposer
    extends Composer<_$AppDatabase, $PageObjectsTable> {
  $$PageObjectsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get zIndex => $composableBuilder(
    column: $table.zIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rotation => $composableBuilder(
    column: $table.rotation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get ink => $composableBuilder(
    column: $table.ink,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get props => $composableBuilder(
    column: $table.props,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PageObjectsTableOrderingComposer
    extends Composer<_$AppDatabase, $PageObjectsTable> {
  $$PageObjectsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get zIndex => $composableBuilder(
    column: $table.zIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rotation => $composableBuilder(
    column: $table.rotation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get ink => $composableBuilder(
    column: $table.ink,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get props => $composableBuilder(
    column: $table.props,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PageObjectsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PageObjectsTable> {
  $$PageObjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pageId =>
      $composableBuilder(column: $table.pageId, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get zIndex =>
      $composableBuilder(column: $table.zIndex, builder: (column) => column);

  GeneratedColumn<double> get x =>
      $composableBuilder(column: $table.x, builder: (column) => column);

  GeneratedColumn<double> get y =>
      $composableBuilder(column: $table.y, builder: (column) => column);

  GeneratedColumn<double> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<double> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<double> get rotation =>
      $composableBuilder(column: $table.rotation, builder: (column) => column);

  GeneratedColumn<String> get mediaId =>
      $composableBuilder(column: $table.mediaId, builder: (column) => column);

  GeneratedColumn<Uint8List> get ink =>
      $composableBuilder(column: $table.ink, builder: (column) => column);

  GeneratedColumn<String> get props =>
      $composableBuilder(column: $table.props, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PageObjectsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PageObjectsTable,
          PageObjectRow,
          $$PageObjectsTableFilterComposer,
          $$PageObjectsTableOrderingComposer,
          $$PageObjectsTableAnnotationComposer,
          $$PageObjectsTableCreateCompanionBuilder,
          $$PageObjectsTableUpdateCompanionBuilder,
          (
            PageObjectRow,
            BaseReferences<_$AppDatabase, $PageObjectsTable, PageObjectRow>,
          ),
          PageObjectRow,
          PrefetchHooks Function()
        > {
  $$PageObjectsTableTableManager(_$AppDatabase db, $PageObjectsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PageObjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PageObjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PageObjectsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> pageId = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> zIndex = const Value.absent(),
                Value<double> x = const Value.absent(),
                Value<double> y = const Value.absent(),
                Value<double> width = const Value.absent(),
                Value<double> height = const Value.absent(),
                Value<double> rotation = const Value.absent(),
                Value<String?> mediaId = const Value.absent(),
                Value<Uint8List?> ink = const Value.absent(),
                Value<String> props = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PageObjectsCompanion(
                id: id,
                pageId: pageId,
                parentId: parentId,
                kind: kind,
                zIndex: zIndex,
                x: x,
                y: y,
                width: width,
                height: height,
                rotation: rotation,
                mediaId: mediaId,
                ink: ink,
                props: props,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String pageId,
                Value<String?> parentId = const Value.absent(),
                required String kind,
                required int zIndex,
                Value<double> x = const Value.absent(),
                Value<double> y = const Value.absent(),
                Value<double> width = const Value.absent(),
                Value<double> height = const Value.absent(),
                Value<double> rotation = const Value.absent(),
                Value<String?> mediaId = const Value.absent(),
                Value<Uint8List?> ink = const Value.absent(),
                Value<String> props = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PageObjectsCompanion.insert(
                id: id,
                pageId: pageId,
                parentId: parentId,
                kind: kind,
                zIndex: zIndex,
                x: x,
                y: y,
                width: width,
                height: height,
                rotation: rotation,
                mediaId: mediaId,
                ink: ink,
                props: props,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PageObjectsTable, PageObjectRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PageObjectsTable,
                    PageObjectRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PageObjectsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PageObjectsTable,
      PageObjectRow,
      $$PageObjectsTableFilterComposer,
      $$PageObjectsTableOrderingComposer,
      $$PageObjectsTableAnnotationComposer,
      $$PageObjectsTableCreateCompanionBuilder,
      $$PageObjectsTableUpdateCompanionBuilder,
      (
        PageObjectRow,
        BaseReferences<_$AppDatabase, $PageObjectsTable, PageObjectRow>,
      ),
      PageObjectRow,
      PrefetchHooks Function()
    >;
typedef $$OutlineEntriesTableCreateCompanionBuilder =
    OutlineEntriesCompanion Function({
      required String id,
      required String documentId,
      required String pageId,
      Value<String> headingText,
      required int position,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });
typedef $$OutlineEntriesTableUpdateCompanionBuilder =
    OutlineEntriesCompanion Function({
      Value<String> id,
      Value<String> documentId,
      Value<String> pageId,
      Value<String> headingText,
      Value<int> position,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$OutlineEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $OutlineEntriesTable> {
  $$OutlineEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get headingText => $composableBuilder(
    column: $table.headingText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutlineEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $OutlineEntriesTable> {
  $$OutlineEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get headingText => $composableBuilder(
    column: $table.headingText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutlineEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutlineEntriesTable> {
  $$OutlineEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pageId =>
      $composableBuilder(column: $table.pageId, builder: (column) => column);

  GeneratedColumn<String> get headingText => $composableBuilder(
    column: $table.headingText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$OutlineEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutlineEntriesTable,
          OutlineEntryRow,
          $$OutlineEntriesTableFilterComposer,
          $$OutlineEntriesTableOrderingComposer,
          $$OutlineEntriesTableAnnotationComposer,
          $$OutlineEntriesTableCreateCompanionBuilder,
          $$OutlineEntriesTableUpdateCompanionBuilder,
          (
            OutlineEntryRow,
            BaseReferences<
              _$AppDatabase,
              $OutlineEntriesTable,
              OutlineEntryRow
            >,
          ),
          OutlineEntryRow,
          PrefetchHooks Function()
        > {
  $$OutlineEntriesTableTableManager(
    _$AppDatabase db,
    $OutlineEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutlineEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutlineEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutlineEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> documentId = const Value.absent(),
                Value<String> pageId = const Value.absent(),
                Value<String> headingText = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutlineEntriesCompanion(
                id: id,
                documentId: documentId,
                pageId: pageId,
                headingText: headingText,
                position: position,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String documentId,
                required String pageId,
                Value<String> headingText = const Value.absent(),
                required int position,
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutlineEntriesCompanion.insert(
                id: id,
                documentId: documentId,
                pageId: pageId,
                headingText: headingText,
                position: position,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutlineEntriesTable, OutlineEntryRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OutlineEntriesTable,
                    OutlineEntryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutlineEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutlineEntriesTable,
      OutlineEntryRow,
      $$OutlineEntriesTableFilterComposer,
      $$OutlineEntriesTableOrderingComposer,
      $$OutlineEntriesTableAnnotationComposer,
      $$OutlineEntriesTableCreateCompanionBuilder,
      $$OutlineEntriesTableUpdateCompanionBuilder,
      (
        OutlineEntryRow,
        BaseReferences<_$AppDatabase, $OutlineEntriesTable, OutlineEntryRow>,
      ),
      OutlineEntryRow,
      PrefetchHooks Function()
    >;
typedef $$RecordingsTableCreateCompanionBuilder = RecordingsCompanion Function({
  required String id,
  required String documentId,
  Value<String?> pageId,
  required String mediaId,
  Value<String> title,
  required int durationMs,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});
typedef $$RecordingsTableUpdateCompanionBuilder = RecordingsCompanion Function({
  Value<String> id,
  Value<String> documentId,
  Value<String?> pageId,
  Value<String> mediaId,
  Value<String> title,
  Value<int> durationMs,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$RecordingsTableFilterComposer
    extends Composer<_$AppDatabase, $RecordingsTable> {
  $$RecordingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecordingsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecordingsTable> {
  $$RecordingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaId => $composableBuilder(
    column: $table.mediaId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecordingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecordingsTable> {
  $$RecordingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pageId =>
      $composableBuilder(column: $table.pageId, builder: (column) => column);

  GeneratedColumn<String> get mediaId =>
      $composableBuilder(column: $table.mediaId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$RecordingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecordingsTable,
          RecordingRow,
          $$RecordingsTableFilterComposer,
          $$RecordingsTableOrderingComposer,
          $$RecordingsTableAnnotationComposer,
          $$RecordingsTableCreateCompanionBuilder,
          $$RecordingsTableUpdateCompanionBuilder,
          (
            RecordingRow,
            BaseReferences<_$AppDatabase, $RecordingsTable, RecordingRow>,
          ),
          RecordingRow,
          PrefetchHooks Function()
        > {
  $$RecordingsTableTableManager(_$AppDatabase db, $RecordingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecordingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecordingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecordingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> documentId = const Value.absent(),
                Value<String?> pageId = const Value.absent(),
                Value<String> mediaId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecordingsCompanion(
                id: id,
                documentId: documentId,
                pageId: pageId,
                mediaId: mediaId,
                title: title,
                durationMs: durationMs,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String documentId,
                Value<String?> pageId = const Value.absent(),
                required String mediaId,
                Value<String> title = const Value.absent(),
                required int durationMs,
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecordingsCompanion.insert(
                id: id,
                documentId: documentId,
                pageId: pageId,
                mediaId: mediaId,
                title: title,
                durationMs: durationMs,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecordingsTable, RecordingRow>(table),
                  BaseReferences<_$AppDatabase, $RecordingsTable, RecordingRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecordingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecordingsTable,
      RecordingRow,
      $$RecordingsTableFilterComposer,
      $$RecordingsTableOrderingComposer,
      $$RecordingsTableAnnotationComposer,
      $$RecordingsTableCreateCompanionBuilder,
      $$RecordingsTableUpdateCompanionBuilder,
      (
        RecordingRow,
        BaseReferences<_$AppDatabase, $RecordingsTable, RecordingRow>,
      ),
      RecordingRow,
      PrefetchHooks Function()
    >;
typedef $$OpenTabsTableCreateCompanionBuilder = OpenTabsCompanion Function({
  required String documentId,
  required int position,
  Value<String?> pageId,
  Value<double> scrollOffset,
  Value<int> isActive,
  Value<int> openedAt,
  Value<int> rowid,
});
typedef $$OpenTabsTableUpdateCompanionBuilder = OpenTabsCompanion Function({
  Value<String> documentId,
  Value<int> position,
  Value<String?> pageId,
  Value<double> scrollOffset,
  Value<int> isActive,
  Value<int> openedAt,
  Value<int> rowid,
});

class $$OpenTabsTableFilterComposer
    extends Composer<_$AppDatabase, $OpenTabsTable> {
  $$OpenTabsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get scrollOffset => $composableBuilder(
    column: $table.scrollOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OpenTabsTableOrderingComposer
    extends Composer<_$AppDatabase, $OpenTabsTable> {
  $$OpenTabsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get scrollOffset => $composableBuilder(
    column: $table.scrollOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OpenTabsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OpenTabsTable> {
  $$OpenTabsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get documentId => $composableBuilder(
    column: $table.documentId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get pageId =>
      $composableBuilder(column: $table.pageId, builder: (column) => column);

  GeneratedColumn<double> get scrollOffset => $composableBuilder(
    column: $table.scrollOffset,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);
}

class $$OpenTabsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OpenTabsTable,
          OpenTabRow,
          $$OpenTabsTableFilterComposer,
          $$OpenTabsTableOrderingComposer,
          $$OpenTabsTableAnnotationComposer,
          $$OpenTabsTableCreateCompanionBuilder,
          $$OpenTabsTableUpdateCompanionBuilder,
          (
            OpenTabRow,
            BaseReferences<_$AppDatabase, $OpenTabsTable, OpenTabRow>,
          ),
          OpenTabRow,
          PrefetchHooks Function()
        > {
  $$OpenTabsTableTableManager(_$AppDatabase db, $OpenTabsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OpenTabsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OpenTabsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OpenTabsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> documentId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String?> pageId = const Value.absent(),
                Value<double> scrollOffset = const Value.absent(),
                Value<int> isActive = const Value.absent(),
                Value<int> openedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OpenTabsCompanion(
                documentId: documentId,
                position: position,
                pageId: pageId,
                scrollOffset: scrollOffset,
                isActive: isActive,
                openedAt: openedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String documentId,
                required int position,
                Value<String?> pageId = const Value.absent(),
                Value<double> scrollOffset = const Value.absent(),
                Value<int> isActive = const Value.absent(),
                Value<int> openedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OpenTabsCompanion.insert(
                documentId: documentId,
                position: position,
                pageId: pageId,
                scrollOffset: scrollOffset,
                isActive: isActive,
                openedAt: openedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OpenTabsTable, OpenTabRow>(table),
                  BaseReferences<_$AppDatabase, $OpenTabsTable, OpenTabRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OpenTabsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OpenTabsTable,
      OpenTabRow,
      $$OpenTabsTableFilterComposer,
      $$OpenTabsTableOrderingComposer,
      $$OpenTabsTableAnnotationComposer,
      $$OpenTabsTableCreateCompanionBuilder,
      $$OpenTabsTableUpdateCompanionBuilder,
      (OpenTabRow, BaseReferences<_$AppDatabase, $OpenTabsTable, OpenTabRow>),
      OpenTabRow,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<String> displayName,
      Value<String?> avatarInitial,
      Value<String> theme,
      Value<String> locale,
      Value<int> quickResume,
      Value<int> openAsTabs,
      Value<int> alignObjects,
      required String toolbarItems,
      required String toolStyles,
      required String lassoFilter,
      Value<String?> defaultTemplateId,
      Value<String> defaultCoverKey,
      Value<String> defaultPaperColor,
      Value<String> defaultLanguage,
      Value<String> defaultOrientation,
      Value<String?> lastOpenedDocumentId,
      Value<String?> lastOpenedPageId,
      Value<int> createdAt,
      Value<int> updatedAt,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<String> displayName,
      Value<String?> avatarInitial,
      Value<String> theme,
      Value<String> locale,
      Value<int> quickResume,
      Value<int> openAsTabs,
      Value<int> alignObjects,
      Value<String> toolbarItems,
      Value<String> toolStyles,
      Value<String> lassoFilter,
      Value<String?> defaultTemplateId,
      Value<String> defaultCoverKey,
      Value<String> defaultPaperColor,
      Value<String> defaultLanguage,
      Value<String> defaultOrientation,
      Value<String?> lastOpenedDocumentId,
      Value<String?> lastOpenedPageId,
      Value<int> createdAt,
      Value<int> updatedAt,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get avatarInitial => $composableBuilder(
    column: $table.avatarInitial,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get theme => $composableBuilder(
    column: $table.theme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quickResume => $composableBuilder(
    column: $table.quickResume,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openAsTabs => $composableBuilder(
    column: $table.openAsTabs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get alignObjects => $composableBuilder(
    column: $table.alignObjects,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toolbarItems => $composableBuilder(
    column: $table.toolbarItems,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toolStyles => $composableBuilder(
    column: $table.toolStyles,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lassoFilter => $composableBuilder(
    column: $table.lassoFilter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultTemplateId => $composableBuilder(
    column: $table.defaultTemplateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultCoverKey => $composableBuilder(
    column: $table.defaultCoverKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultPaperColor => $composableBuilder(
    column: $table.defaultPaperColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultLanguage => $composableBuilder(
    column: $table.defaultLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultOrientation => $composableBuilder(
    column: $table.defaultOrientation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastOpenedDocumentId => $composableBuilder(
    column: $table.lastOpenedDocumentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastOpenedPageId => $composableBuilder(
    column: $table.lastOpenedPageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get avatarInitial => $composableBuilder(
    column: $table.avatarInitial,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get theme => $composableBuilder(
    column: $table.theme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quickResume => $composableBuilder(
    column: $table.quickResume,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openAsTabs => $composableBuilder(
    column: $table.openAsTabs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get alignObjects => $composableBuilder(
    column: $table.alignObjects,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toolbarItems => $composableBuilder(
    column: $table.toolbarItems,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toolStyles => $composableBuilder(
    column: $table.toolStyles,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lassoFilter => $composableBuilder(
    column: $table.lassoFilter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultTemplateId => $composableBuilder(
    column: $table.defaultTemplateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultCoverKey => $composableBuilder(
    column: $table.defaultCoverKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultPaperColor => $composableBuilder(
    column: $table.defaultPaperColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultLanguage => $composableBuilder(
    column: $table.defaultLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultOrientation => $composableBuilder(
    column: $table.defaultOrientation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastOpenedDocumentId => $composableBuilder(
    column: $table.lastOpenedDocumentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastOpenedPageId => $composableBuilder(
    column: $table.lastOpenedPageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get avatarInitial => $composableBuilder(
    column: $table.avatarInitial,
    builder: (column) => column,
  );

  GeneratedColumn<String> get theme =>
      $composableBuilder(column: $table.theme, builder: (column) => column);

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);

  GeneratedColumn<int> get quickResume => $composableBuilder(
    column: $table.quickResume,
    builder: (column) => column,
  );

  GeneratedColumn<int> get openAsTabs => $composableBuilder(
    column: $table.openAsTabs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get alignObjects => $composableBuilder(
    column: $table.alignObjects,
    builder: (column) => column,
  );

  GeneratedColumn<String> get toolbarItems => $composableBuilder(
    column: $table.toolbarItems,
    builder: (column) => column,
  );

  GeneratedColumn<String> get toolStyles => $composableBuilder(
    column: $table.toolStyles,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lassoFilter => $composableBuilder(
    column: $table.lassoFilter,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultTemplateId => $composableBuilder(
    column: $table.defaultTemplateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultCoverKey => $composableBuilder(
    column: $table.defaultCoverKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultPaperColor => $composableBuilder(
    column: $table.defaultPaperColor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultLanguage => $composableBuilder(
    column: $table.defaultLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultOrientation => $composableBuilder(
    column: $table.defaultOrientation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastOpenedDocumentId => $composableBuilder(
    column: $table.lastOpenedDocumentId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastOpenedPageId => $composableBuilder(
    column: $table.lastOpenedPageId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSettingsRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSettingsRow,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingsRow>,
          ),
          AppSettingsRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String?> avatarInitial = const Value.absent(),
                Value<String> theme = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<int> quickResume = const Value.absent(),
                Value<int> openAsTabs = const Value.absent(),
                Value<int> alignObjects = const Value.absent(),
                Value<String> toolbarItems = const Value.absent(),
                Value<String> toolStyles = const Value.absent(),
                Value<String> lassoFilter = const Value.absent(),
                Value<String?> defaultTemplateId = const Value.absent(),
                Value<String> defaultCoverKey = const Value.absent(),
                Value<String> defaultPaperColor = const Value.absent(),
                Value<String> defaultLanguage = const Value.absent(),
                Value<String> defaultOrientation = const Value.absent(),
                Value<String?> lastOpenedDocumentId = const Value.absent(),
                Value<String?> lastOpenedPageId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => AppSettingsCompanion(
                id: id,
                displayName: displayName,
                avatarInitial: avatarInitial,
                theme: theme,
                locale: locale,
                quickResume: quickResume,
                openAsTabs: openAsTabs,
                alignObjects: alignObjects,
                toolbarItems: toolbarItems,
                toolStyles: toolStyles,
                lassoFilter: lassoFilter,
                defaultTemplateId: defaultTemplateId,
                defaultCoverKey: defaultCoverKey,
                defaultPaperColor: defaultPaperColor,
                defaultLanguage: defaultLanguage,
                defaultOrientation: defaultOrientation,
                lastOpenedDocumentId: lastOpenedDocumentId,
                lastOpenedPageId: lastOpenedPageId,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String?> avatarInitial = const Value.absent(),
                Value<String> theme = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<int> quickResume = const Value.absent(),
                Value<int> openAsTabs = const Value.absent(),
                Value<int> alignObjects = const Value.absent(),
                required String toolbarItems,
                required String toolStyles,
                required String lassoFilter,
                Value<String?> defaultTemplateId = const Value.absent(),
                Value<String> defaultCoverKey = const Value.absent(),
                Value<String> defaultPaperColor = const Value.absent(),
                Value<String> defaultLanguage = const Value.absent(),
                Value<String> defaultOrientation = const Value.absent(),
                Value<String?> lastOpenedDocumentId = const Value.absent(),
                Value<String?> lastOpenedPageId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                id: id,
                displayName: displayName,
                avatarInitial: avatarInitial,
                theme: theme,
                locale: locale,
                quickResume: quickResume,
                openAsTabs: openAsTabs,
                alignObjects: alignObjects,
                toolbarItems: toolbarItems,
                toolStyles: toolStyles,
                lassoFilter: lassoFilter,
                defaultTemplateId: defaultTemplateId,
                defaultCoverKey: defaultCoverKey,
                defaultPaperColor: defaultPaperColor,
                defaultLanguage: defaultLanguage,
                defaultOrientation: defaultOrientation,
                lastOpenedDocumentId: lastOpenedDocumentId,
                lastOpenedPageId: lastOpenedPageId,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSettingsRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppSettingsTable,
                    AppSettingsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSettingsRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSettingsRow,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingsRow>,
      ),
      AppSettingsRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TemplatesTableTableManager get templates =>
      $$TemplatesTableTableManager(_db, _db.templates);
  $$MediaFilesTableTableManager get mediaFiles =>
      $$MediaFilesTableTableManager(_db, _db.mediaFiles);
  $$FoldersTableTableManager get folders =>
      $$FoldersTableTableManager(_db, _db.folders);
  $$DocumentsTableTableManager get documents =>
      $$DocumentsTableTableManager(_db, _db.documents);
  $$PagesTableTableManager get pages =>
      $$PagesTableTableManager(_db, _db.pages);
  $$PageObjectsTableTableManager get pageObjects =>
      $$PageObjectsTableTableManager(_db, _db.pageObjects);
  $$OutlineEntriesTableTableManager get outlineEntries =>
      $$OutlineEntriesTableTableManager(_db, _db.outlineEntries);
  $$RecordingsTableTableManager get recordings =>
      $$RecordingsTableTableManager(_db, _db.recordings);
  $$OpenTabsTableTableManager get openTabs =>
      $$OpenTabsTableTableManager(_db, _db.openTabs);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
