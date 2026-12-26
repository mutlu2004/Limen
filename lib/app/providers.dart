import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/ids/id_generator.dart';
import '../core/jobs/cleanup_worker.dart';
import '../core/media/image_pick_service.dart';
import '../core/pdf/pdf_engine.dart';
import '../core/pdf/pdf_pick_service.dart';
import '../core/pdf/pdfrx_pdf_engine.dart';
import '../core/services/export_service.dart';
import '../core/services/pdf_link_service.dart';
import '../core/services/share_service.dart';
import '../data/database/app_database.dart';
import '../data/models/library_models.dart';
import '../data/models/search_models.dart';
import '../data/repositories/document_repository.dart';
import '../data/repositories/folder_repository.dart';
import '../data/repositories/import_service.dart';
import '../data/repositories/library_search_repository.dart';
import '../data/repositories/media_repository.dart';
import '../data/repositories/object_repository.dart';
import '../data/repositories/outline_repository.dart';
import '../data/repositories/page_repository.dart';
import '../data/repositories/search_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/tab_repository.dart';
import '../data/repositories/template_repository.dart';
import '../data/repositories/trash_repository.dart';
import '../features/pdf/pdf_export_service.dart';

/// Uygulama açılışında gerçek dosya veritabanıyla, testlerde bellekle ezilir.
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>(
  (Ref ref) =>
      throw UnimplementedError('appDatabaseProvider override edilmeli.'),
);

final Provider<IdGenerator> idGeneratorProvider = Provider<IdGenerator>(
  (Ref ref) => UuidV7Generator(),
);

final Provider<int Function()> clockProvider = Provider<int Function()>(
  (Ref ref) =>
      () => DateTime.now().toUtc().millisecondsSinceEpoch,
);

/// Medya dosyalarının kök dizini; testlerde null kalır (dosya silme atlanır).
final Provider<Directory?> mediaRootProvider = Provider<Directory?>(
  (Ref ref) => null,
);

/// Dışa aktarılan PDF'lerin yazıldığı dizin (uygulama belgelerinde `exports/`).
final Provider<Directory?> exportRootProvider = Provider<Directory?>(
  (Ref ref) => null,
);

/// PDF okuma/rasterleştirme motoru (üretimde PDFium; testlerde sahte motor).
final Provider<PdfEngine> pdfEngineProvider = Provider<PdfEngine>(
  (Ref ref) => PdfrxPdfEngine(),
);

/// Sistem PDF dosya seçicisi (S09).
final Provider<PdfPickService> pdfPickServiceProvider = Provider<PdfPickService>(
  (Ref ref) => const DevicePdfPickService(),
);

/// SAF "farklı kaydet" (#37).
final Provider<ExportService> exportServiceProvider = Provider<ExportService>(
  (Ref ref) => const DeviceExportService(),
);

/// PDF içi dış bağlantı açıcı.
final Provider<PdfLinkService> pdfLinkServiceProvider = Provider<PdfLinkService>(
  (Ref ref) => const DevicePdfLinkService(),
);

final Provider<DocumentRepository> documentRepositoryProvider =
    Provider<DocumentRepository>(
      (Ref ref) => DocumentRepository(
        ref.watch(appDatabaseProvider),
        ids: ref.watch(idGeneratorProvider),
        clock: ref.watch(clockProvider),
      ),
    );

final Provider<FolderRepository> folderRepositoryProvider =
    Provider<FolderRepository>(
      (Ref ref) => FolderRepository(
        ref.watch(appDatabaseProvider),
        ids: ref.watch(idGeneratorProvider),
        clock: ref.watch(clockProvider),
      ),
    );

final Provider<PageRepository> pageRepositoryProvider =
    Provider<PageRepository>(
      (Ref ref) => PageRepository(
        ref.watch(appDatabaseProvider),
        ids: ref.watch(idGeneratorProvider),
        clock: ref.watch(clockProvider),
      ),
    );

final Provider<OutlineRepository> outlineRepositoryProvider =
    Provider<OutlineRepository>(
      (Ref ref) => OutlineRepository(
        ref.watch(appDatabaseProvider),
        ids: ref.watch(idGeneratorProvider),
        clock: ref.watch(clockProvider),
      ),
    );

final Provider<ObjectRepository> objectRepositoryProvider =
    Provider<ObjectRepository>(
      (Ref ref) => ObjectRepository(
        ref.watch(appDatabaseProvider),
        ids: ref.watch(idGeneratorProvider),
        clock: ref.watch(clockProvider),
      ),
    );

final Provider<TabRepository> tabRepositoryProvider = Provider<TabRepository>(
  (Ref ref) => TabRepository(
    ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

final Provider<MediaRepository> mediaRepositoryProvider =
    Provider<MediaRepository>(
      (Ref ref) => MediaRepository(
        ref.watch(appDatabaseProvider),
        ids: ref.watch(idGeneratorProvider),
        clock: ref.watch(clockProvider),
        mediaRoot: ref.watch(mediaRootProvider),
      ),
    );

/// Cihaz galerisi/kamera seçicisi (testlerde sahte uygulamayla ezilir).
final Provider<ImagePickService> imagePickServiceProvider =
    Provider<ImagePickService>((Ref ref) => DeviceImagePickService());

/// #6–7 — PDF içe aktarma ve belgeye PDF sayfası ekleme.
final Provider<ImportService> importServiceProvider = Provider<ImportService>(
  (Ref ref) => ImportService(
    ref.watch(appDatabaseProvider),
    engine: ref.watch(pdfEngineProvider),
    media: ref.watch(mediaRepositoryProvider),
    ids: ref.watch(idGeneratorProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// #35 — PDF dışa aktarma (flattened + vector).
final Provider<PdfExport> pdfExportProvider = Provider<PdfExport>(
  (Ref ref) => PdfExport(
    ref.watch(appDatabaseProvider),
    engine: ref.watch(pdfEngineProvider),
    media: ref.watch(mediaRepositoryProvider),
    outputDirectory: ref.watch(exportRootProvider),
    ids: ref.watch(idGeneratorProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Sistem paylaşım sayfası (resim nesnesi "Paylaş", PDF paylaşımı).
final Provider<ShareService> shareServiceProvider = Provider<ShareService>(
  (Ref ref) => const DeviceShareService(),
);

final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>(
      (Ref ref) => SettingsRepository(
        ref.watch(appDatabaseProvider),
        clock: ref.watch(clockProvider),
      ),
    );

final Provider<TemplateRepository> templateRepositoryProvider =
    Provider<TemplateRepository>(
      (Ref ref) => TemplateRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<TrashRepository> trashRepositoryProvider =
    Provider<TrashRepository>(
      (Ref ref) => TrashRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<LibrarySearchRepository> librarySearchRepositoryProvider =
    Provider<LibrarySearchRepository>(
      (Ref ref) => LibrarySearchRepository(ref.watch(appDatabaseProvider)),
    );

/// #32 — Belge içi arama (`page_search` FTS5).
final Provider<SearchRepository> searchRepositoryProvider =
    Provider<SearchRepository>(
      (Ref ref) => SearchRepository(ref.watch(appDatabaseProvider)),
    );

final Provider<CleanupWorker> cleanupWorkerProvider = Provider<CleanupWorker>(
  (Ref ref) => CleanupWorker(
    ref.watch(appDatabaseProvider),
    mediaRoot: ref.watch(mediaRootProvider),
    clock: ref.watch(clockProvider),
  ),
);

final AutoDisposeStreamProvider<AppSettingsRow> settingsProvider =
    StreamProvider.autoDispose<AppSettingsRow>(
      (Ref ref) => ref.watch(settingsRepositoryProvider).watch(),
    );

final AutoDisposeStreamProvider<List<TemplateRow>> templatesProvider =
    StreamProvider.autoDispose<List<TemplateRow>>(
      (Ref ref) => ref.watch(templateRepositoryProvider).watchCatalog(),
    );

final AutoDisposeStreamProvider<List<LibraryItem>> libraryProvider =
    StreamProvider.autoDispose<List<LibraryItem>>(
      (Ref ref) => ref.watch(documentRepositoryProvider).watchLibrary(),
    );

/// Sorguya bağlı kitaplık akışı (kök, klasör, favoriler, sıralama).
final AutoDisposeStreamProviderFamily<List<LibraryItem>, LibraryQuery>
libraryQueryProvider = StreamProvider.autoDispose
    .family<List<LibraryItem>, LibraryQuery>(
      (Ref ref, LibraryQuery query) => ref
          .watch(documentRepositoryProvider)
          .watchLibrary(
            folderId: query.folderId,
            sort: query.sort,
            favoritesOnly: query.favoritesOnly,
            allFolders: query.allFolders,
          ),
    );

final AutoDisposeStreamProviderFamily<FolderRow?, String> folderProvider =
    StreamProvider.autoDispose.family<FolderRow?, String>(
      (Ref ref, String folderId) =>
          ref.watch(folderRepositoryProvider).watchById(folderId),
    );

final AutoDisposeFutureProviderFamily<List<FolderRow>, String>
folderBreadcrumbProvider = FutureProvider.autoDispose
    .family<List<FolderRow>, String>(
      (Ref ref, String folderId) =>
          ref.watch(folderRepositoryProvider).breadcrumb(folderId),
    );

final AutoDisposeStreamProviderFamily<List<TrashItem>, TrashQuery>
trashProvider = StreamProvider.autoDispose.family<List<TrashItem>, TrashQuery>(
  (Ref ref, TrashQuery query) => ref
      .watch(trashRepositoryProvider)
      .watch(filter: query.filter, sort: query.sort),
);

final AutoDisposeFutureProviderFamily<List<LibraryHit>, String>
librarySearchProvider = FutureProvider.autoDispose
    .family<List<LibraryHit>, String>(
      (Ref ref, String query) =>
          ref.watch(librarySearchRepositoryProvider).search(query),
    );

/// S13 — Belge içi arama sonuçları; sorgu/filtre değişince yeni anahtar açar.
final AutoDisposeStreamProviderFamily<List<SearchHit>, DocumentSearchQuery>
documentSearchProvider = StreamProvider.autoDispose
    .family<List<SearchHit>, DocumentSearchQuery>(
      (Ref ref, DocumentSearchQuery query) => ref
          .watch(searchRepositoryProvider)
          .watchSearchInDocument(
            query.documentId,
            query.query,
            filter: query.filter,
          ),
    );

/// S13 — Belgenin arama indeksi durumu (bekleyen el yazısı OCR sayfaları).
final AutoDisposeStreamProviderFamily<SearchIndexStatus, String>
searchIndexStatusProvider = StreamProvider.autoDispose
    .family<SearchIndexStatus, String>(
      (Ref ref, String documentId) =>
          ref.watch(searchRepositoryProvider).watchIndexStatus(documentId),
    );

final AutoDisposeStreamProvider<List<OpenTabView>> openTabsProvider =
    StreamProvider.autoDispose<List<OpenTabView>>(
      (Ref ref) => ref.watch(tabRepositoryProvider).watchTabs(),
    );

final AutoDisposeStreamProviderFamily<DocumentRow?, String> documentProvider =
    StreamProvider.autoDispose.family<DocumentRow?, String>(
      (Ref ref, String documentId) =>
          ref.watch(documentRepositoryProvider).watchDocument(documentId),
    );

final AutoDisposeStreamProviderFamily<List<PageRow>, String> pagesProvider =
    StreamProvider.autoDispose.family<List<PageRow>, String>(
      (Ref ref, String documentId) =>
          ref.watch(pageRepositoryProvider).watchPages(documentId),
    );

final AutoDisposeStreamProviderFamily<List<OutlineEntryRow>, String>
outlineProvider = StreamProvider.autoDispose
    .family<List<OutlineEntryRow>, String>(
      (Ref ref, String documentId) =>
          ref.watch(outlineRepositoryProvider).watchOutline(documentId),
    );

final AutoDisposeStreamProviderFamily<List<PageObjectRow>, String>
pageObjectsProvider = StreamProvider.autoDispose
    .family<List<PageObjectRow>, String>(
      (Ref ref, String pageId) =>
          ref.watch(objectRepositoryProvider).watchPageObjects(pageId),
    );
