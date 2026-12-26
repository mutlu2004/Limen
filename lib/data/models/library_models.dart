/// Kitaplık sorguları ve akışları için değer modelleri.
library;

import 'package:x_notebook/core/ui_text.dart';

enum LibrarySort { date, name, type }

extension LibrarySortLabel on LibrarySort {
  String get label => switch (this) {
    LibrarySort.date => uiText('Tarih'),
    LibrarySort.name => uiText('Ad'),
    LibrarySort.type => uiText('Tür'),
  };
}

/// Çöp görünümündeki tür filtresi ("Herhangi Biri" varsayılan).
enum TrashFilter { any, notebook, pdf, whiteboard, textdoc, folder }

extension TrashFilterLabel on TrashFilter {
  String get label => switch (this) {
    TrashFilter.any => uiText('Herhangi Biri'),
    TrashFilter.notebook => uiText('Not defteri'),
    TrashFilter.pdf => 'PDF',
    TrashFilter.whiteboard => uiText('Beyaz tahta'),
    TrashFilter.textdoc => uiText('Metin belgesi'),
    TrashFilter.folder => uiText('Klasör'),
  };
}

/// Kitaplık akışı isteği (provider ailesi anahtarı).
class LibraryQuery {
  const LibraryQuery({
    this.folderId,
    this.sort = LibrarySort.date,
    this.favoritesOnly = false,
    this.allFolders = false,
  });

  final String? folderId;
  final LibrarySort sort;
  final bool favoritesOnly;

  /// Doğruysa klasör ağacının tamamı taranır (S03 Sık Kullanılanlar).
  final bool allFolders;

  @override
  bool operator ==(Object other) =>
      other is LibraryQuery &&
      other.folderId == folderId &&
      other.sort == sort &&
      other.favoritesOnly == favoritesOnly &&
      other.allFolders == allFolders;

  @override
  int get hashCode => Object.hash(folderId, sort, favoritesOnly, allFolders);
}

/// Çöp akışı isteği (provider ailesi anahtarı).
class TrashQuery {
  const TrashQuery({
    this.filter = TrashFilter.any,
    this.sort = LibrarySort.date,
  });

  final TrashFilter filter;
  final LibrarySort sort;

  @override
  bool operator ==(Object other) =>
      other is TrashQuery && other.filter == filter && other.sort == sort;

  @override
  int get hashCode => Object.hash(filter, sort);
}

sealed class LibraryItem {
  const LibraryItem({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.isFavorite,
  });

  final String id;
  final String title;
  final int updatedAt;
  final bool isFavorite;
}

class LibraryDocument extends LibraryItem {
  const LibraryDocument({
    required super.id,
    required super.title,
    required super.updatedAt,
    required super.isFavorite,
    required this.type,
    required this.folderId,
    required this.templateId,
    required this.coverKey,
    required this.paperColor,
    required this.orientation,
    required this.language,
  });

  final String type;
  final String? folderId;
  final String? templateId;
  final String coverKey;
  final String paperColor;
  final String orientation;
  final String language;
}

class LibraryFolder extends LibraryItem {
  const LibraryFolder({
    required super.id,
    required super.title,
    required super.updatedAt,
    required super.isFavorite,
    required this.parentId,
    required this.colorKey,
    required this.coverKey,
  });

  final String? parentId;
  final String? colorKey;
  final String? coverKey;
}

/// S24 arama sonucu: kitaplık öğesiyle aynı kart verisini taşır.
typedef LibraryHit = LibraryItem;

/// Çöp listesindeki doğrudan silinmiş belge veya klasör.
class TrashItem {
  const TrashItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.deletedAt,
    required this.type,
    required this.isFavorite,
    this.colorKey,
    this.coverKey,
  });

  /// `document` veya `folder`.
  final String kind;
  final String id;
  final String title;
  final int deletedAt;

  /// Belge türü (`notebook`, `pdf`, `whiteboard`, `textdoc`); klasörde null.
  final String? type;
  final bool isFavorite;
  final String? colorKey;
  final String? coverKey;

  bool get isFolder => kind == 'folder';
}

class OpenTabView {
  const OpenTabView({
    required this.documentId,
    required this.title,
    required this.position,
    required this.pageId,
    required this.isActive,
    required this.openedAt,
  });

  final String documentId;
  final String title;
  final int position;
  final String? pageId;
  final bool isActive;
  final int openedAt;
}

class CreateNotebookInput {
  const CreateNotebookInput({
    this.title,
    this.folderId,
    this.templateId,
    this.coverKey,
    this.paperColor,
    this.orientation,
    this.language,
    this.type = 'notebook',
  });

  final String? title;
  final String? folderId;
  final String? templateId;
  final String? coverKey;
  final String? paperColor;
  final String? orientation;
  final String? language;
  final String type;
}
