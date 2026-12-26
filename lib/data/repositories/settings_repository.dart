import 'package:x_notebook/core/ui_text.dart';

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show mapEquals;

import '../database/app_database.dart';
import '../models/editor_preferences.dart';

/// #44 — `app_settings` kısmi güncelleme yaması. `null` alanlar dokunulmaz.
class AppSettingsPatch {
  const AppSettingsPatch({
    this.displayName,
    this.avatarInitial,
    this.theme,
    this.locale,
    this.quickResume,
    this.openAsTabs,
    this.alignObjects,
    this.toolbarItems,
    this.toolStyles,
    this.lassoFilter,
    this.defaultTemplateId,
    this.defaultCoverKey,
    this.defaultPaperColor,
    this.defaultLanguage,
    this.defaultOrientation,
  });

  final String? displayName;
  final String? avatarInitial;

  /// `light`, `dark` veya `system`.
  final String? theme;

  /// `tr` veya `en`.
  final String? locale;
  final bool? quickResume;
  final bool? openAsTabs;
  final bool? alignObjects;
  final List<String>? toolbarItems;
  final Map<String, dynamic>? toolStyles;
  final Map<String, bool>? lassoFilter;
  final String? defaultTemplateId;
  final String? defaultCoverKey;
  final String? defaultPaperColor;
  final String? defaultLanguage;
  final String? defaultOrientation;
}

typedef SettingsPatch = AppSettingsPatch;

/// #3 — `app_settings` tek satırını okur / izler; #4 ve #44 güncellemeleri.
class SettingsRepository {
  SettingsRepository(this._db, {int Function()? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final AppDatabase _db;
  final int Function() _clock;

  static const Set<String> _themes = <String>{'light', 'dark', 'system'};
  static const Set<String> _locales = <String>{'tr', 'en'};
  static const Set<String> _paperColors = <String>{
    'white',
    'yellow',
    'cream',
    'dark',
  };
  static const Set<String> _orientations = <String>{'portrait', 'landscape'};
  static const Set<String> _coverKeys = <String>{
    'plain_brown',
    'navy',
    'forest',
    'brick',
    'plum',
    'slate',
  };
  static const Set<String> _languages = <String>{'tr', 'en'};

  Stream<AppSettingsRow> watch() {
    return (_db.select(
      _db.appSettings,
    )..where((AppSettings s) => s.id.equals(1))).watchSingle();
  }

  Future<AppSettingsRow> get() {
    return (_db.select(
      _db.appSettings,
    )..where((AppSettings s) => s.id.equals(1))).getSingle();
  }

  void _validate(AppSettingsPatch patch) {
    if (patch.theme != null && !_themes.contains(patch.theme)) {
      throw ArgumentError.value(patch.theme, 'theme', uiText('Geçersiz tema.'));
    }
    if (patch.locale != null && !_locales.contains(patch.locale)) {
      throw ArgumentError.value(
        patch.locale,
        'locale',
        uiText('Geçersiz dil.'),
      );
    }
    if (patch.defaultPaperColor != null &&
        !_paperColors.contains(patch.defaultPaperColor)) {
      throw ArgumentError.value(
        patch.defaultPaperColor,
        'defaultPaperColor',
        uiText('Geçersiz kâğıt rengi.'),
      );
    }
    if (patch.defaultOrientation != null &&
        !_orientations.contains(patch.defaultOrientation)) {
      throw ArgumentError.value(
        patch.defaultOrientation,
        'defaultOrientation',
        uiText('Geçersiz yön.'),
      );
    }
    if (patch.displayName != null && patch.displayName!.trim().isEmpty) {
      throw ArgumentError.value(
        patch.displayName,
        'displayName',
        uiText('Görünen ad boş olamaz.'),
      );
    }
    if (patch.defaultCoverKey != null &&
        !_coverKeys.contains(patch.defaultCoverKey)) {
      throw ArgumentError.value(
        patch.defaultCoverKey,
        'defaultCoverKey',
        uiText('Geçersiz kapak.'),
      );
    }
    if (patch.defaultLanguage != null &&
        !_languages.contains(patch.defaultLanguage)) {
      throw ArgumentError.value(
        patch.defaultLanguage,
        'defaultLanguage',
        uiText('Geçersiz şablon dili.'),
      );
    }
    final Map<String, bool>? lassoFilter = patch.lassoFilter;
    if (lassoFilter != null) {
      for (final MapEntry<String, bool> entry in lassoFilter.entries) {
        if (!kLassoFilterKeys.contains(entry.key)) {
          throw ArgumentError.value(
            entry.key,
            'lassoFilter',
            uiText('Bilinmeyen lasso filtresi.'),
          );
        }
      }
    }
  }

  Future<void> _validateDefaultsExist(AppSettingsPatch patch) async {
    final String? templateId = patch.defaultTemplateId;
    if (templateId == null) return;
    final TemplateRow? template = await (_db.select(
      _db.templates,
    )..where((Templates t) => t.id.equals(templateId))).getSingleOrNull();
    if (template == null) {
      throw ArgumentError.value(
        templateId,
        'defaultTemplateId',
        uiText('Şablon bulunamadı.'),
      );
    }
  }

  AppSettingsCompanion _companion(
    AppSettingsPatch patch, {
    required bool defaultsOnly,
  }) {
    _validate(patch);
    return AppSettingsCompanion(
      displayName: defaultsOnly || patch.displayName == null
          ? const Value.absent()
          : Value<String>(patch.displayName!.trim()),
      avatarInitial: defaultsOnly || patch.avatarInitial == null
          ? const Value.absent()
          : Value<String?>(patch.avatarInitial),
      theme: defaultsOnly || patch.theme == null
          ? const Value.absent()
          : Value<String>(patch.theme!),
      locale: defaultsOnly || patch.locale == null
          ? const Value.absent()
          : Value<String>(patch.locale!),
      quickResume: defaultsOnly || patch.quickResume == null
          ? const Value.absent()
          : Value<int>(patch.quickResume! ? 1 : 0),
      openAsTabs: defaultsOnly || patch.openAsTabs == null
          ? const Value.absent()
          : Value<int>(patch.openAsTabs! ? 1 : 0),
      alignObjects: defaultsOnly || patch.alignObjects == null
          ? const Value.absent()
          : Value<int>(patch.alignObjects! ? 1 : 0),
      toolbarItems: defaultsOnly || patch.toolbarItems == null
          ? const Value.absent()
          : Value<String>(jsonEncode(patch.toolbarItems)),
      toolStyles: defaultsOnly || patch.toolStyles == null
          ? const Value.absent()
          : Value<String>(jsonEncode(patch.toolStyles)),
      lassoFilter: defaultsOnly || patch.lassoFilter == null
          ? const Value.absent()
          : Value<String>(jsonEncode(patch.lassoFilter)),
      defaultTemplateId: !defaultsOnly || patch.defaultTemplateId == null
          ? const Value.absent()
          : Value<String?>(patch.defaultTemplateId),
      defaultCoverKey: !defaultsOnly || patch.defaultCoverKey == null
          ? const Value.absent()
          : Value<String>(patch.defaultCoverKey!),
      defaultPaperColor: !defaultsOnly || patch.defaultPaperColor == null
          ? const Value.absent()
          : Value<String>(patch.defaultPaperColor!),
      defaultLanguage: !defaultsOnly || patch.defaultLanguage == null
          ? const Value.absent()
          : Value<String>(patch.defaultLanguage!),
      defaultOrientation: !defaultsOnly || patch.defaultOrientation == null
          ? const Value.absent()
          : Value<String>(patch.defaultOrientation!),
      updatedAt: Value<int>(_clock()),
    );
  }

  Future<AppSettingsRow> _write(
    AppSettingsPatch patch, {
    required bool defaultsOnly,
  }) {
    return _db.transaction(() async {
      _validate(patch);
      if (defaultsOnly) await _validateDefaultsExist(patch);
      await (_db.update(_db.appSettings)
            ..where((AppSettings s) => s.id.equals(1)))
          .write(_companion(patch, defaultsOnly: defaultsOnly));
      return get();
    });
  }

  /// #44 — Profil, tema, dil, hızlı sürdür, sekmeler, araç çubuğu/filtreler.
  Future<AppSettingsRow> update(AppSettingsPatch patch) {
    return _write(patch, defaultsOnly: false);
  }

  /// #4 — Yeni defter varsayılanları: şablon, kapak, kâğıt, dil, yön.
  Future<AppSettingsRow> updateDefaults(AppSettingsPatch patch) {
    return _write(patch, defaultsOnly: true);
  }

  Future<AppSettingsRow> setTheme(String theme) {
    return update(AppSettingsPatch(theme: theme));
  }

  /// #22 — Son kullanılan araç stilini `app_settings.tool_styles`'a yazar.
  ///
  /// Mevcut araç stillerinin üzerine yalnızca `tool` anahtarını ekler/günceller.
  Future<AppSettingsRow> saveToolStyle(
    String tool,
    Map<String, dynamic> style,
  ) {
    if (tool.trim().isEmpty) {
      throw ArgumentError.value(
        tool,
        'tool',
        uiText('Araç anahtarı boş olamaz.'),
      );
    }
    return _db.transaction(() async {
      final AppSettingsRow current = await get();
      final Map<String, dynamic> all = parseToolStyles(current.toolStyles);
      all[tool] = Map<String, dynamic>.of(style);
      await (_db.update(
        _db.appSettings,
      )..where((AppSettings s) => s.id.equals(1))).write(
        AppSettingsCompanion(
          toolStyles: Value<String>(jsonEncode(all)),
          updatedAt: Value<int>(_clock()),
        ),
      );
      return get();
    });
  }

  /// `tool_styles` içindeki tek aracın stilini okur.
  Future<Map<String, dynamic>?> getToolStyle(String tool) async {
    final AppSettingsRow current = await get();
    final Map<String, dynamic>? style = toolStyleMap(
      parseToolStyles(current.toolStyles)[tool],
    );
    return style;
  }

  /// İki lasso filtresinin aynı olup olmadığı (test/yardımcı).
  bool lassoFiltersEqual(Map<String, bool> a, Map<String, bool> b) =>
      mapEquals(a, b);
}
