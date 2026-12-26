import 'package:x_notebook/core/ui_text.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../design_system/app_tokens.dart';

enum LimenTheme {
  classic('Klasik', null),
  sage('Adaçayı', ThemeMode.light),
  dusk('Alacakaranlık', ThemeMode.light),
  grove('Koruluk', ThemeMode.dark);

  const LimenTheme(this._label, this.mode);
  final String _label;
  String get label => uiText(_label);
  final ThemeMode? mode;
  AppPalette? get palette => switch (this) {
    classic => null,
    sage => _sage,
    dusk => _dusk,
    grove => _grove,
  };
}

final limenThemeProvider = StateNotifierProvider<LimenThemes, LimenTheme>(
  (_) => LimenThemes._(null, LimenTheme.classic),
);

class LimenThemes extends StateNotifier<LimenTheme> {
  LimenThemes._(this._file, super.state);
  final File? _file;
  static Future<LimenThemes> open(Directory directory) async {
    final file = File(p.join(directory.path, 'limen-theme.txt'));
    var value = LimenTheme.classic;
    try {
      if (await file.exists()) {
        final key = (await file.readAsString()).trim();
        value = LimenTheme.values.firstWhere(
          (t) => t.name == key,
          orElse: () => LimenTheme.classic,
        );
      }
    } on FileSystemException {
      return LimenThemes._(file, value);
    } on FormatException {
      return LimenThemes._(file, value);
    }
    return LimenThemes._(file, value);
  }

  Future<void> _queue = Future.value();
  Future<void> select(LimenTheme value) {
    final next = _queue.then((_) async {
      final file = _file;
      if (file != null) {
        final temp = File('${file.path}.tmp');
        await temp.writeAsString(value.name, flush: true);
        await temp.rename(file.path);
      }
      if (mounted) state = value;
    });
    _queue = next.catchError((Object _) {});
    return next;
  }
}

final _sage = AppPalette.light.copyWith(
  chromeStrong: const Color(0xFF222D2C),
  bg: const Color(0xFFE8E3D8),
  surface: const Color(0xFFCDD0C4),
  surfaceRaised: const Color(0xFFF3EFE6),
  accent: const Color(0xFF67383D),
  accentSoft: const Color(0xFFA5B4A5),
  chromeAccent: const Color(0xFFB39A70),
  text: const Color(0xFF252724),
  textMuted: const Color(0xFF565A52),
  canvas: const Color(0xFFD5D4C8),
  paper: const Color(0xFFFBF8EF),
  onAccent: const Color(0xFFFFF8EC),
  chrome: const Color(0xFF374944),
  border: const Color(0xFFBDB9AA),
  focus: const Color(0xFF67383D),
  activeText: const Color(0xFF252724),
  activeSurface: const Color(0xFFA5B4A5),
  borderInput: const Color(0xFF565A52),
  chromeMuted: const Color(0xFFF3EFE6),
  accentHover: const Color(0xFF542E32),
  cover: const Color(0xFFA5B4A5),
  coverInk: const Color(0xFF252724),
);
final _dusk = AppPalette.light.copyWith(
  chromeStrong: const Color(0xFF32344D),
  bg: const Color(0xFFE6E5ED),
  surface: const Color(0xFFC9C9DA),
  surfaceRaised: const Color(0xFFF6F4F9),
  accent: const Color(0xFF654260),
  accentSoft: const Color(0xFFBCB7D3),
  chromeAccent: const Color(0xFFB67B6C),
  text: const Color(0xFF272739),
  textMuted: const Color(0xFF57556C),
  canvas: const Color(0xFFCFCFDB),
  paper: const Color(0xFFF9F8FC),
  onAccent: const Color(0xFFFFF7F3),
  chrome: const Color(0xFF484964),
  border: const Color(0xFFB9B7CB),
  focus: const Color(0xFF654260),
  activeText: const Color(0xFF272739),
  activeSurface: const Color(0xFFBCB7D3),
  borderInput: const Color(0xFF57556C),
  chromeMuted: const Color(0xFFF6F4F9),
  accentHover: const Color(0xFF53344F),
  cover: const Color(0xFFBCB7D3),
  coverInk: const Color(0xFF272739),
);
final _grove = AppPalette.dark.copyWith(
  chromeStrong: const Color(0xFF101B1B),
  bg: const Color(0xFF202D2A),
  surface: const Color(0xFF172321),
  surfaceRaised: const Color(0xFF2B3834),
  accent: const Color(0xFFD0B48B),
  accentSoft: const Color(0xFF42584C),
  chromeAccent: const Color(0xFFC7A679),
  text: const Color(0xFFF1EBDB),
  textMuted: const Color(0xFFB8C5BB),
  canvas: const Color(0xFF121E1D),
  paper: const Color(0xFFF3F0E4),
  onAccent: const Color(0xFF24241F),
  chrome: const Color(0xFF293936),
  border: const Color(0xFF43554F),
  focus: const Color(0xFFD0B48B),
  activeText: const Color(0xFFF1EBDB),
  activeSurface: const Color(0xFF42584C),
  borderInput: const Color(0xFFB8C5BB),
  chromeMuted: const Color(0xFFC6D3C9),
  accentHover: const Color(0xFFE3CDA7),
  cover: const Color(0xFF42584C),
  coverInk: const Color(0xFFF1EBDB),
);
