import 'package:drift/drift.dart';

import '../models/library_models.dart';

/// Kitaplık SQL satırlarını ortak değer modeline çevirir.
///
/// Sorgular aynı sütun sırasını/sıralamasını kullanır:
/// item_kind, id, label, folded, updated_at, is_favorite, type, folder_id,
/// template_id, cover_key, paper_color, orientation, language, color_key.
LibraryItem mapLibraryRow(QueryRow row) {
  final String kind = row.read<String>('item_kind');
  final String id = row.read<String>('id');
  final String label = row.read<String>('label');
  final int updatedAt = row.read<int>('updated_at');
  final bool favorite = row.read<int>('is_favorite') == 1;

  if (kind == 'folder') {
    return LibraryFolder(
      id: id,
      title: label,
      updatedAt: updatedAt,
      isFavorite: favorite,
      parentId: row.readNullable<String>('folder_id'),
      colorKey: row.readNullable<String>('color_key'),
      coverKey: row.readNullable<String>('cover_key'),
    );
  }

  return LibraryDocument(
    id: id,
    title: label,
    updatedAt: updatedAt,
    isFavorite: favorite,
    type: row.read<String>('type'),
    folderId: row.readNullable<String>('folder_id'),
    templateId: row.readNullable<String>('template_id'),
    coverKey: row.read<String>('cover_key'),
    paperColor: row.read<String>('paper_color'),
    orientation: row.read<String>('orientation'),
    language: row.read<String>('language'),
  );
}
