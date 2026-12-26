/// Ekran rotaları. Overlay'ler (S07, S11, S14, S18, S23, S25, S27) rota
/// değildir; ekran içi popover/palet olarak açılır.
abstract final class AppRoutes {
  static const String library = '/';
  static const String templates = '/templates';

  // Kitaplık ekranları (M1).
  static const String favorites = '/favorites'; // S03
  static const String trash = '/trash'; // S06
  static const String search = '/search'; // S24
  static const String settings = '/settings'; // S19 (tam sayfa sarmalayıcı)

  // Sonraki yapı taşları için yer tutucular.
  static const String documentSettings = '/document-settings'; // S26

  static String editor(String documentId) =>
      '/editor/${Uri.encodeComponent(documentId)}';
  static String folder(String folderId) =>
      '/folders/${Uri.encodeComponent(folderId)}';
  static String whiteboard(String documentId) =>
      '/whiteboard/${Uri.encodeComponent(documentId)}';
  static String textDocument(String documentId) =>
      '/textdoc/${Uri.encodeComponent(documentId)}';
}
