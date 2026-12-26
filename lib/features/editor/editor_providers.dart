import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import 'editor_controller.dart';
import 'editor_state.dart';
import 'media_image_loader.dart';
import 'pdf_page_loader.dart';

class EditorArgs {
  const EditorArgs({required this.pageId});
  final String pageId;

  @override
  bool operator ==(Object other) =>
      other is EditorArgs && other.pageId == pageId;

  @override
  int get hashCode => pageId.hashCode;
}

final AutoDisposeStateNotifierProviderFamily<
  EditorController,
  EditorState,
  EditorArgs
>
editorControllerProvider = StateNotifierProvider.autoDispose
    .family<EditorController, EditorState, EditorArgs>((
      Ref ref,
      EditorArgs args,
    ) {
      // StateNotifierProvider notifier'ı provider kapanırken kendisi dispose eder.
      return EditorController(
        objectRepo: ref.watch(objectRepositoryProvider),
        pageId: args.pageId,
        ids: ref.watch(idGeneratorProvider),
        clock: ref.watch(clockProvider),
        settingsRepo: ref.watch(settingsRepositoryProvider),
      );
    });

/// S10 salt okunur görünüm: oturumluk bayrak, DB'ye yazılmaz (#46).
final AutoDisposeStateProvider<bool> editorReadOnlyProvider =
    StateProvider.autoDispose<bool>((Ref ref) => false);

/// Sayfa tuvali ve küçük resimlerin paylaştığı resim önbelleği.
final AutoDisposeProvider<MediaImageLoader> mediaImageLoaderProvider =
    Provider.autoDispose<MediaImageLoader>((Ref ref) {
      final MediaImageLoader loader = MediaImageLoader(
        ref.watch(mediaRepositoryProvider),
      );
      ref.onDispose(loader.dispose);
      return loader;
    });

/// PDF sayfa görüntüleri ve bağlantılarının paylaşılan önbelleği.
final AutoDisposeProvider<PdfPageLoader> pdfPageLoaderProvider =
    Provider.autoDispose<PdfPageLoader>((Ref ref) {
      final PdfPageLoader loader = PdfPageLoader(
        media: ref.watch(mediaRepositoryProvider),
        engine: ref.watch(pdfEngineProvider),
      );
      ref.onDispose(loader.dispose);
      return loader;
    });
