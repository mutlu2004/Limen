import 'dart:math' as math;

import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';

import '../../design_system/app_icons.dart';

enum NewMenuAction {
  notebook,
  textDocument,
  whiteboard,
  quickNote,
  image,
  camera,
  folder,
  import,
}

/// S07 — "Yeni" menüsü. Çevrimdışı sürümde kilit, kota ve bulut satırları yok;
/// tüm yerel oluşturma/klasör/içe aktarma satırları açıktır.
Future<NewMenuAction?> showNewMenu(
  BuildContext context, {
  required BuildContext anchorContext,
  bool insideFolder = false,
}) {
  // A route owns both the barrier and the menu, including Android back.
  final anchor = anchorContext.findRenderObject() as RenderBox;
  final bottomRight = anchor.localToGlobal(
    anchor.size.bottomRight(Offset.zero),
  );
  return showGeneralDialog<NewMenuAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: uiText('Menüyü kapat'),
    barrierColor: Colors.transparent,
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.popover,
    pageBuilder: (dialog, animation, secondary) {
      final media = MediaQuery.of(dialog);
      final safe = media.padding;
      const gap = AppSpacing.xs;
      final width = math.min(
        320.0,
        math.max(0.0, media.size.width - safe.horizontal - 2 * gap),
      );
      final left = (bottomRight.dx - width).clamp(
        safe.left + gap,
        math.max(safe.left + gap, media.size.width - safe.right - gap - width),
      );
      final bottom =
          media.size.height -
          math.max(safe.bottom, media.viewInsets.bottom) -
          gap;
      final top = (bottomRight.dy + gap).clamp(
        safe.top + gap,
        math.max(safe.top + gap, bottom - 160),
      );
      return Stack(
        children: [
          Positioned(
            left: left.toDouble(),
            top: top.toDouble(),
            width: width,
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: math.max(0, bottom - top),
                ),
                child: SingleChildScrollView(
                  child: _NewMenu(insideFolder: insideFolder),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _NewMenu extends StatelessWidget {
  const _NewMenu({required this.insideFolder});
  final bool insideFolder;
  @override
  Widget build(BuildContext popContext) {
    void choose(NewMenuAction action) {
      if (ModalRoute.isCurrentOf(popContext) == true) {
        Navigator.pop(popContext, action);
      }
    }

    final AppPalette p = popContext.palette;
    return AppPopoverSurface(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Semantics(
              header: true,
              child: Text(
                uiText('Yeni ne oluşturulsun?'),
                style: AppTypography.sm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
            ),
          ),
          AppMenuRow(
            icon: AppIcons.book,
            label: uiText('Not Defteri'),
            subtitle: insideFolder
                ? uiText('Bu klasörde başla')
                : uiText('Kareli kâğıtla başla'),
            showChevron: true,
            onTap: () => choose(NewMenuAction.notebook),
          ),
          AppMenuRow(
            icon: AppIcons.notes,
            label: uiText('Metin belgesi'),
            subtitle: uiText('Yazmak için sayfaya dokun'),
            onTap: () => choose(NewMenuAction.textDocument),
          ),
          AppMenuRow(
            icon: AppIcons.dashboard,
            label: uiText('Beyaz tahta'),
            subtitle: uiText('Boş yatay tuval'),
            onTap: () => choose(NewMenuAction.whiteboard),
          ),
          AppMenuRow(
            icon: AppIcons.lightning,
            label: uiText('Hızlı not'),
            subtitle: uiText('Tek sayfalık hızlı defter'),
            onTap: () => choose(NewMenuAction.quickNote),
          ),
          AppMenuRow(
            icon: AppIcons.image,
            label: uiText('Resim'),
            subtitle: uiText('Galeriden görsel ekle'),
            onTap: () => choose(NewMenuAction.image),
          ),
          AppMenuRow(
            icon: AppIcons.camera,
            label: uiText('Fotoğraf çek'),
            subtitle: uiText('Kamerayla yeni kare'),
            onTap: () => choose(NewMenuAction.camera),
          ),
          AppMenuRow(
            icon: AppIcons.folderPlus,
            label: uiText('Klasör'),
            subtitle: insideFolder
                ? uiText('Bu klasörün içine alt klasör aç')
                : uiText('Notları düzenlemek için klasör aç'),
            showChevron: true,
            onTap: () => choose(NewMenuAction.folder),
          ),
          const AppMenuDivider(),
          AppMenuRow(
            icon: AppIcons.uploadFile,
            label: uiText('İçe aktar'),
            subtitle: uiText('PDF dosyası seç'),
            onTap: () => choose(NewMenuAction.import),
          ),
        ],
      ),
    );
  }
}
