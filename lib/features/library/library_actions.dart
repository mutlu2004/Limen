import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/open_document.dart';
import '../../core/media/image_pick_service.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../data/database/app_database.dart';
import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../../app/widgets/app_popover.dart';
import '../pdf/pdf_import_actions.dart';
import '../pdf/share_export_popover.dart';
import 'library_dialogs.dart';
import 'new_menu.dart';
import '../../design_system/app_icons.dart';

enum LibraryCardAction { rename, duplicate, exportPdf, move, share, trash }

enum TrashCardAction { restore, deleteForever }

void showUndoTrashSnack(
  BuildContext context,
  String message,
  Future<void> Function() onUndo,
) {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final AppPalette p = context.palette;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppTypography.sm.copyWith(color: p.surfaceRaised),
        ),
        backgroundColor: p.text,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        margin: const EdgeInsets.all(AppSpacing.lg),
        action: SnackBarAction(
          label: uiText('Geri al'),
          textColor: p.accent,
          onPressed: () async {
            try {
              await onUndo();
            } catch (_) {
              // Geri alma başarısızse öğe çöpte kalır; kullanıcı Çöp'ten dener.
            }
          },
        ),
      ),
    );
}

void _reportError(BuildContext context, String message) {
  if (!context.mounted) return;
  showLibrarySnack(context, message, error: true);
}

Future<void> openLibraryItem(
  BuildContext context,
  WidgetRef ref,
  LibraryItem item,
) async {
  if (item is LibraryDocument) {
    await openDocumentInEditor(context, ref, item.id);
  } else if (item is LibraryFolder) {
    await Navigator.of(context).pushNamed(AppRoutes.folder(item.id));
  }
}

Future<void> handleNewMenuAction(
  BuildContext context,
  WidgetRef ref,
  NewMenuAction action, {
  String? folderId,
  bool insideFolder = false,
}) async {
  switch (action) {
    case NewMenuAction.notebook:
      final DocumentRow? created = await Navigator.of(context)
          .pushNamed<DocumentRow>(AppRoutes.templates, arguments: folderId);
      if (created == null || !context.mounted) return;
      await openDocumentInEditor(context, ref, created.id);
    case NewMenuAction.quickNote:
    case NewMenuAction.whiteboard:
    case NewMenuAction.textDocument:
      final input = switch (action) {
        NewMenuAction.whiteboard => CreateNotebookInput(
          type: 'whiteboard',
          title: uiText('Beyaz tahta'),
          folderId: folderId,
          templateId: 'bos',
          paperColor: 'white',
          orientation: 'landscape',
        ),
        NewMenuAction.textDocument => CreateNotebookInput(
          type: 'textdoc',
          title: uiText('Metin belgesi'),
          folderId: folderId,
          templateId: 'bos',
          paperColor: 'white',
          orientation: 'portrait',
        ),
        _ => CreateNotebookInput(
          title: uiText('Hızlı not'),
          folderId: folderId,
        ),
      };
      try {
        final doc = await ref
            .read(documentRepositoryProvider)
            .createNotebook(input);
        if (context.mounted) await openDocumentInEditor(context, ref, doc.id);
      } catch (_) {
        if (!context.mounted) return;
        _reportError(context, uiText('Defter oluşturulamadı. Tekrar dene.'));
      }
    case NewMenuAction.folder:
      final FolderDraft? draft = await showFolderFormDialog(
        context,
        subtitle: insideFolder
            ? uiText('Bu klasörün içine yeni bir alt klasör ekle.')
            : uiText('Klasöre bir ad ve isteğe bağlı bir renk seç.'),
      );
      if (draft == null || !context.mounted) return;
      try {
        final FolderRow created = await ref
            .read(folderRepositoryProvider)
            .create(
              parentId: folderId,
              name: draft.name,
              colorKey: draft.colorKey,
            );
        if (!context.mounted) return;
        await Navigator.of(context).pushNamed(AppRoutes.folder(created.id));
      } catch (_) {
        if (context.mounted) {
          _reportError(context, uiText('Klasör oluşturulamadı. Tekrar dene.'));
        }
      }
    case NewMenuAction.image:
    case NewMenuAction.camera:
      final camera = action == NewMenuAction.camera;
      final picker = ref.read(imagePickServiceProvider);
      final PickedImage? picked;
      try {
        picked = camera
            ? await picker.captureWithCamera()
            : await picker.pickFromGallery();
      } catch (_) {
        if (!context.mounted) return;
        _reportError(
          context,
          camera
              ? uiText('Kamera açılamadı. Fotoğraf çekilemedi.')
              : uiText('Galeri açılamadı. Resim seçilemedi.'),
        );
        return;
      }
      if (picked == null || !context.mounted) return;
      try {
        final doc = await ref
            .read(importServiceProvider)
            .createImageNotebook(
              picked,
              camera: camera,
              title: camera ? uiText('Fotoğraf') : uiText('Resim'),
              folderId: folderId,
            );
        if (context.mounted) await openDocumentInEditor(context, ref, doc.id);
      } catch (_) {
        if (!context.mounted) return;
        _reportError(context, uiText('Resim eklenemedi. Tekrar dene.'));
      }
    case NewMenuAction.import:
      await importPdfIntoLibrary(context, ref, folderId: folderId);
  }
}

Future<void> toggleFavoriteItem(
  BuildContext context,
  WidgetRef ref,
  LibraryItem item,
) async {
  try {
    final bool next = !item.isFavorite;
    if (item is LibraryDocument) {
      await ref.read(documentRepositoryProvider).setFavorite(item.id, next);
    } else if (item is LibraryFolder) {
      await ref.read(folderRepositoryProvider).setFavorite(item.id, next);
    }
  } catch (_) {
    if (context.mounted) {
      _reportError(context, uiText('Yıldız güncellenemedi. Tekrar dene.'));
    }
  }
}

Set<String> _descendantFolderIds(List<FolderRow> folders, String rootId) {
  final Set<String> ids = <String>{rootId};
  bool changed = true;
  while (changed) {
    changed = false;
    for (final FolderRow folder in folders) {
      if (folder.parentId != null &&
          ids.contains(folder.parentId) &&
          ids.add(folder.id)) {
        changed = true;
      }
    }
  }
  return ids;
}

Future<void> renameLibraryItem(
  BuildContext context,
  WidgetRef ref,
  LibraryItem item,
) async {
  final String? name = await showTextInputDialog(
    context,
    title: item is LibraryFolder
        ? uiText('Klasörü yeniden adlandır')
        : uiText('Belgeyi yeniden adlandır'),
    label: item is LibraryFolder ? uiText('Klasör adı') : uiText('Defter adı'),
    initialValue: item.title,
    hintText: item is LibraryFolder
        ? uiText('Klasör adı')
        : uiText('Defter adı'),
  );
  if (name == null || !context.mounted) return;
  try {
    if (item is LibraryDocument) {
      await ref.read(documentRepositoryProvider).rename(item.id, name);
    } else if (item is LibraryFolder) {
      await ref.read(folderRepositoryProvider).rename(item.id, name);
    }
  } catch (_) {
    if (context.mounted) {
      _reportError(context, uiText('Ad değiştirilemedi. Tekrar dene.'));
    }
  }
}

Future<void> moveLibraryItem(
  BuildContext context,
  WidgetRef ref,
  LibraryItem item, {
  String? currentFolderId,
}) async {
  try {
    final List<FolderRow> folders = await ref
        .read(folderRepositoryProvider)
        .listActive();
    if (!context.mounted) return;
    final Set<String> excluded = item is LibraryFolder
        ? _descendantFolderIds(folders, item.id)
        : const <String>{};
    final MoveSelection? target = await showMoveTargetPicker(
      context,
      title: item is LibraryFolder
          ? uiText('Klasörü taşı')
          : uiText('Belgeyi taşı'),
      subtitle: item is LibraryFolder
          ? uiText('Klasörün yeni üst konumunu seç.')
          : uiText('Belgenin yeni klasörünü seç.'),
      folders: folders,
      currentFolderId:
          currentFolderId ??
          (item is LibraryDocument
              ? item.folderId
              : item is LibraryFolder
              ? item.parentId
              : null),
      excludedIds: excluded,
    );
    if (target == null || !context.mounted) return;
    if (item is LibraryDocument) {
      await ref.read(documentRepositoryProvider).move(item.id, target.folderId);
    } else if (item is LibraryFolder) {
      await ref.read(folderRepositoryProvider).move(item.id, target.folderId);
    }
    if (context.mounted) {
      showLibrarySnack(context, uiText('Taşındı.'));
    }
  } catch (error) {
    if (context.mounted) {
      if (error is StateError) {
        _reportError(context, error.message);
      } else {
        _reportError(context, uiText('Taşınamadı. Tekrar dene.'));
      }
    }
  }
}

Future<void> duplicateLibraryDocument(
  BuildContext context,
  WidgetRef ref,
  LibraryDocument item,
) async {
  try {
    await ref.read(documentRepositoryProvider).duplicate(item.id);
    if (!context.mounted) return;
    showLibrarySnack(context, uiText('Kopya oluşturuldu.'));
  } catch (_) {
    if (context.mounted) {
      _reportError(context, uiText('Kopya oluşturulamadı. Tekrar dene.'));
    }
  }
}

Future<void> trashLibraryItem(
  BuildContext context,
  WidgetRef ref,
  LibraryItem item, {
  VoidCallback? onDone,
}) async {
  try {
    if (item is LibraryDocument) {
      await ref.read(documentRepositoryProvider).trash(<String>[item.id]);
    } else if (item is LibraryFolder) {
      await ref.read(folderRepositoryProvider).trash(item.id);
    }
    if (!context.mounted) return;
    onDone?.call();
    showUndoTrashSnack(
      context,
      (isEnglish
          ? '${item.title} moved to trash'
          : '${item.title} çöpe taşındı'),
      () async {
        if (item is LibraryDocument) {
          await ref.read(documentRepositoryProvider).restore(<String>[item.id]);
        } else if (item is LibraryFolder) {
          await ref.read(folderRepositoryProvider).restore(item.id);
        }
      },
    );
  } catch (_) {
    if (context.mounted) {
      _reportError(context, uiText('Çöpe taşınamadı. Tekrar dene.'));
    }
  }
}

Future<LibraryCardAction?> showDocumentCardMenu(
  BuildContext context,
  BuildContext anchorContext,
  LibraryDocument item,
) async {
  LibraryCardAction? action;
  await showAppPopover(
    context,
    anchorContext: anchorContext,
    width: 264,
    builder: (BuildContext popContext, VoidCallback dismiss) {
      void pick(LibraryCardAction value) {
        action = value;
        dismiss();
      }

      return AppPopoverSurface(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppMenuRow(
              icon: AppIcons.rename,
              label: uiText('Yeniden Adlandır'),
              onTap: () => pick(LibraryCardAction.rename),
            ),
            AppMenuRow(
              icon: AppIcons.copy,
              label: uiText('Çoğalt'),
              onTap: () => pick(LibraryCardAction.duplicate),
            ),
            AppMenuRow(
              icon: AppIcons.pdf,
              label: uiText('PDF olarak dışa aktar'),
              onTap: () => pick(LibraryCardAction.exportPdf),
            ),
            AppMenuRow(
              icon: AppIcons.fileMove,
              label: uiText('Taşı'),
              onTap: () => pick(LibraryCardAction.move),
            ),
            AppMenuRow(
              icon: AppIcons.share,
              label: uiText('Paylaş...'),
              onTap: () => pick(LibraryCardAction.share),
            ),
            const AppMenuDivider(),
            AppMenuRow(
              icon: AppIcons.delete,
              label: uiText('Çöpe taşı'),
              tone: AppIconTone.danger,
              onTap: () => pick(LibraryCardAction.trash),
            ),
          ],
        ),
      );
    },
  );
  return action;
}

Future<LibraryCardAction?> showFolderCardMenu(
  BuildContext context,
  BuildContext anchorContext,
  LibraryFolder item,
) async {
  LibraryCardAction? action;
  await showAppPopover(
    context,
    anchorContext: anchorContext,
    width: 256,
    builder: (BuildContext popContext, VoidCallback dismiss) {
      void pick(LibraryCardAction value) {
        action = value;
        dismiss();
      }

      return AppPopoverSurface(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppMenuRow(
              icon: AppIcons.rename,
              label: uiText('Yeniden Adlandır'),
              onTap: () => pick(LibraryCardAction.rename),
            ),
            AppMenuRow(
              icon: AppIcons.fileMove,
              label: uiText('Taşı'),
              onTap: () => pick(LibraryCardAction.move),
            ),
            const AppMenuDivider(),
            AppMenuRow(
              icon: AppIcons.delete,
              label: uiText('Çöpe taşı'),
              tone: AppIconTone.danger,
              onTap: () => pick(LibraryCardAction.trash),
            ),
          ],
        ),
      );
    },
  );
  return action;
}

Future<TrashCardAction?> showTrashCardMenu(
  BuildContext context,
  BuildContext anchorContext,
  TrashItem item,
) async {
  TrashCardAction? action;
  await showAppPopover(
    context,
    anchorContext: anchorContext,
    width: 248,
    builder: (BuildContext popContext, VoidCallback dismiss) {
      void pick(TrashCardAction value) {
        action = value;
        dismiss();
      }

      return AppPopoverSurface(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppMenuRow(
              icon: AppIcons.restore,
              label: uiText('Geri al'),
              onTap: () => pick(TrashCardAction.restore),
            ),
            AppMenuRow(
              icon: AppIcons.deleteForever,
              label: uiText('Kalıcı olarak sil'),
              tone: AppIconTone.danger,
              onTap: () => pick(TrashCardAction.deleteForever),
            ),
          ],
        ),
      );
    },
  );
  return action;
}

/// Belge/klasör kart menüsü seçimini ilgili işleme yönlendirir.
Future<void> handleCardMenuAction(
  BuildContext context,
  WidgetRef ref,
  LibraryItem item,
  LibraryCardAction action, {
  String? currentFolderId,
  VoidCallback? onChanged,
}) async {
  switch (action) {
    case LibraryCardAction.rename:
      await renameLibraryItem(context, ref, item);
    case LibraryCardAction.duplicate:
      if (item is LibraryDocument) {
        await duplicateLibraryDocument(context, ref, item);
      }
    case LibraryCardAction.move:
      await moveLibraryItem(
        context,
        ref,
        item,
        currentFolderId: currentFolderId,
      );
    case LibraryCardAction.trash:
      await trashLibraryItem(context, ref, item, onDone: onChanged);
    case LibraryCardAction.exportPdf:
    case LibraryCardAction.share:
      if (item is! LibraryDocument) return;
      final DocumentRow? document = await ref
          .read(documentRepositoryProvider)
          .getDocument(item.id);
      if (document == null) {
        if (context.mounted) {
          _reportError(context, uiText('Belge bulunamadı.'));
        }
        return;
      }
      if (!context.mounted) return;
      await showPdfExportDialog(
        context,
        ref,
        document: document,
        intent: action == LibraryCardAction.share
            ? PdfExportIntent.share
            : PdfExportIntent.save,
      );
  }
}
