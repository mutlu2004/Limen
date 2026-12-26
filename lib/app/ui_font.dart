import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

enum UiFont {
  inter('Inter', 'Inter'),
  kiyi('Kiyi Sans', 'Kıyı Sans');

  const UiFont(this.family, this.label);
  final String family;
  final String label;
}

final uiFontsProvider = StateNotifierProvider<UiFonts, UiFont>(
  (ref) => UiFonts._(null, UiFont.inter),
);

/// The preference belongs to this device, never to a document or PDF.
class UiFonts extends StateNotifier<UiFont> {
  UiFonts._(this._file, super.state);
  final File? _file;

  static Future<UiFonts> open(Directory directory) async {
    final file = File(p.join(directory.path, 'ui-font.txt'));
    var selected = UiFont.inter;
    try {
      if (await file.exists()) {
        final key = (await file.readAsString()).trim();
        selected = UiFont.values.firstWhere(
          (font) => font.name == key,
          orElse: () => UiFont.inter,
        );
      }
    } on FileSystemException {
      // A missing or inaccessible preference must not block startup.
    } on FormatException {
      // Invalid UTF-8 in a damaged preference file.
    }
    return UiFonts._(file, selected);
  }

  Future<void> select(UiFont font) async {
    if (state == font) return;
    final file = _file;
    if (file != null) {
      final pending = File('${file.path}.tmp');
      await pending.writeAsString(font.name, flush: true);
      await pending.rename(file.path);
    }
    if (mounted) state = font;
  }
}
