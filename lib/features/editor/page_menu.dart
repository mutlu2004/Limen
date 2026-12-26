import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/widgets/app_feedback.dart';
import '../../app/widgets/app_popover.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/page_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../templates/template_picker_modal.dart';
import 'calibration_dialog.dart';
import 'display_calibration.dart';
import 'document_settings_drawer.dart';
import 'radial_wheel/radial_wheel_models.dart';
import 'toolbar_customization_dialog.dart';
import '../../design_system/app_icons.dart';

enum _PageMenuView { main, rotate, scrollDirection }

/// S25 — Sayfa seçenekleri menüsü (üst sağdaki "…").
///
/// Sayfa işlemleri, anahat, şablon, sayfaya git, temizle/sil, hizalama ve
/// belge görünüm ayarlarını tek menüde toplar. Seçilen işlem popover kapandıktan
/// sonra çalıştırılır; böylece modal/snackbar'lar temiz zeminde açılır.
Future<void> showPageOptionsMenu(
  BuildContext context,
  WidgetRef ref, {
  required BuildContext anchorContext,
  required DocumentRow document,
  required PageRow page,
  required int pageIndex,
  required List<PageRow> pages,
  required String? activePageId,
  required ValueChanged<String?> onSelectPage,
  VoidCallback? onActualSize,
}) async {
  Future<void> Function()? pending;
  await showAppPopover(
    context,
    anchorContext: anchorContext,
    width: AppLayout.editorPopoverWidth,
    direction: AppPopoverDirection.belowAnchor,
    showArrow: true,
    builder: (BuildContext popContext, VoidCallback dismiss) {
      void defer(Future<void> Function() action) {
        pending = action;
        dismiss();
      }

      return _PageMenuContent(
        document: document,
        page: page,
        pageIndex: pageIndex,
        pages: pages,
        activePageId: activePageId,
        onDefer: defer,
        onDismiss: dismiss,
        editorRef: ref,
        editorContext: context,
        onSelectPage: onSelectPage,
        onActualSize: onActualSize,
      );
    },
  );
  final Future<void> Function()? action = pending;
  if (action == null || !context.mounted) return;
  try {
    await action();
  } catch (_) {
    if (context.mounted) {
      showAppSnack(
        context,
        uiText('İşlem tamamlanamadı. Tekrar dene.'),
        error: true,
      );
    }
  }
}

class _PageMenuContent extends StatefulWidget {
  const _PageMenuContent({
    required this.document,
    required this.page,
    required this.pageIndex,
    required this.pages,
    required this.activePageId,
    required this.onDefer,
    required this.onDismiss,
    required this.editorRef,
    required this.editorContext,
    required this.onSelectPage,
    this.onActualSize,
  });

  final DocumentRow document;
  final PageRow page;
  final int pageIndex;
  final List<PageRow> pages;
  final String? activePageId;
  final ValueChanged<Future<void> Function()> onDefer;
  final VoidCallback onDismiss;
  final WidgetRef editorRef;
  final BuildContext editorContext;
  final ValueChanged<String?> onSelectPage;
  final VoidCallback? onActualSize;

  @override
  State<_PageMenuContent> createState() => _PageMenuContentState();
}

class _PageMenuContentState extends State<_PageMenuContent> {
  _PageMenuView _view = _PageMenuView.main;

  WidgetRef get _ref => widget.editorRef;
  BuildContext get _context => widget.editorContext;

  Future<void> _toggleBookmark(PageRow page) async {
    try {
      await _ref
          .read(pageRepositoryProvider)
          .setBookmark(page.id, page.isBookmarked != 1);
    } catch (_) {
      final BuildContext ctx = _context;
      if (ctx.mounted) {
        showAppSnack(
          ctx,
          uiText('Yer imi güncellenemedi. Tekrar dene.'),
          error: true,
        );
      }
    }
  }

  Future<void> _toggleOutline(
    PageRow page,
    int index,
    OutlineEntryRow? entry,
  ) async {
    try {
      final repo = _ref.read(outlineRepositoryProvider);
      if (entry != null) {
        await repo.remove(entry.id);
      } else {
        await repo.add(
          page.id,
          headingText: (isEnglish ? 'Page ${index + 1}' : 'Sayfa ${index + 1}'),
        );
      }
    } catch (_) {
      final BuildContext ctx = _context;
      if (ctx.mounted) {
        showAppSnack(
          ctx,
          uiText('Anahat güncellenemedi. Tekrar dene.'),
          error: true,
        );
      }
    }
  }

  Future<void> _toggleAlign(bool value) async {
    try {
      await _ref
          .read(settingsRepositoryProvider)
          .update(AppSettingsPatch(alignObjects: value));
    } catch (_) {
      final BuildContext ctx = _context;
      if (ctx.mounted) {
        showAppSnack(
          ctx,
          uiText('Ayar kaydedilemedi. Tekrar dene.'),
          error: true,
        );
      }
    }
  }

  Future<void> _copyPage(PageRow page) async {
    final List<DocumentRow> docs = await _ref
        .read(documentRepositoryProvider)
        .listActiveDocuments();
    final BuildContext ctx = _context;
    if (!ctx.mounted) return;
    final DocumentRow? target = await _showCopyTargetDialog(
      ctx,
      docs,
      widget.document.id,
    );
    final BuildContext afterDialog = _context;
    if (target == null || !afterDialog.mounted) return;
    final PageRow copy = await _ref
        .read(pageRepositoryProvider)
        .copyPage(page.id, target.id);
    final BuildContext afterCopy = _context;
    if (!afterCopy.mounted) return;
    showAppSnack(
      afterCopy,
      (isEnglish
          ? 'Page copied to "${target.title}".'
          : 'Sayfa "${target.title}" belgesine kopyalandı.'),
    );
    if (target.id == widget.document.id) {
      widget.onSelectPage(copy.id);
    }
  }

  Future<void> _duplicatePage(PageRow page) async {
    final PageRow copy = await _ref
        .read(pageRepositoryProvider)
        .duplicatePage(page.id);
    final BuildContext ctx = _context;
    if (!ctx.mounted) return;
    widget.onSelectPage(copy.id);
    showAppSnack(ctx, uiText('Sayfa çoğaltıldı.'));
  }

  Future<void> _rotatePage(PageRow page, int delta) async {
    await _ref.read(pageRepositoryProvider).rotatePage(page.id, delta);
  }

  Future<void> _movePage(PageRow page, int newIndex) async {
    await _ref
        .read(pageRepositoryProvider)
        .movePage(widget.document.id, page.id, newIndex);
  }

  Future<void> _changeTemplate(PageRow page) async {
    final TemplateRow? picked = await showTemplatePickerModal(
      _context,
      title: uiText('Şablonu değiştir'),
      subtitle: uiText(
        'Sayfanın yeni kâğıt düzenini seç. Üzerindeki nesneler korunur.',
      ),
      selectedTemplateId: page.templateId,
    );
    final BuildContext afterPick = _context;
    if (picked == null || !afterPick.mounted) return;
    await _ref.read(pageRepositoryProvider).setPageTemplate(page.id, picked.id);
    final BuildContext afterTemplate = _context;
    if (afterTemplate.mounted) {
      showAppSnack(
        afterTemplate,
        (isEnglish
            ? 'Page template changed to "${uiText(picked.name)}".'
            : 'Sayfa şablonu "${picked.name}" olarak değişti.'),
      );
    }
  }

  Future<void> _goToPage(List<PageRow> livePages, int liveIndex) async {
    final int? target = await _showGoToPageDialog(
      _context,
      pageCount: livePages.length,
      currentIndex: liveIndex,
    );
    final BuildContext ctx = _context;
    if (target == null || !ctx.mounted) return;
    widget.onSelectPage(livePages[target].id);
  }

  Future<void> _deleteSelectedObjects(PageRow page) async {
    final List<PageObjectRow> objects = await _ref
        .read(objectRepositoryProvider)
        .getPageObjects(page.id);
    final BuildContext ctx = _context;
    if (!ctx.mounted) return;
    if (objects.isEmpty) {
      showAppSnack(ctx, uiText('Bu sayfada silinecek nesne yok.'));
      return;
    }
    final List<String>? selected = await _showDeleteObjectsDialog(ctx, objects);
    final BuildContext afterPick = _context;
    if (selected == null || selected.isEmpty || !afterPick.mounted) return;
    final int removed = await _ref
        .read(pageRepositoryProvider)
        .deleteObjectsOnPage(page.id, ids: selected);
    final BuildContext afterDelete = _context;
    if (afterDelete.mounted) {
      showAppSnack(
        afterDelete,
        (isEnglish
            ? 'Removed ${englishCount(removed, 'object')}.'
            : '$removed nesne silindi.'),
      );
    }
  }

  Future<void> _clearPage(PageRow page) async {
    final bool confirmed = await showAppConfirmDialog(
      _context,
      title: uiText('Sayfayı temizle'),
      message: uiText(
        'Bu sayfadaki tüm çizgi ve nesneler kaldırılacak. Sayfa boş kalır.',
      ),
      confirmLabel: uiText('Temizle'),
    );
    final BuildContext ctx = _context;
    if (!confirmed || !ctx.mounted) return;
    await _ref.read(pageRepositoryProvider).clearPage(page.id);
    final BuildContext afterClear = _context;
    if (afterClear.mounted) {
      showAppSnack(afterClear, uiText('Sayfa temizlendi.'));
    }
  }

  Future<void> _trashPage(
    PageRow page,
    List<PageRow> livePages,
    int liveIndex,
  ) async {
    final bool confirmed = await showAppConfirmDialog(
      _context,
      title: uiText('Sayfayı çöpe taşı'),
      message: uiText(
        'Sayfa ve üzerindeki nesneler belgeden kaldırılacak. Hemen ardından geri alabilirsin.',
      ),
      confirmLabel: uiText('Çöpe taşı'),
    );
    final BuildContext ctx = _context;
    if (!confirmed || !ctx.mounted) return;
    final PageSnapshot? snapshot = await _ref
        .read(pageRepositoryProvider)
        .deletePageWithSnapshot(page.id);
    final BuildContext afterDelete = _context;
    if (snapshot == null || !afterDelete.mounted) return;
    final List<PageRow> remaining = livePages
        .where((PageRow p) => p.id != page.id)
        .toList(growable: false);
    final bool wasActive = widget.activePageId == page.id;
    if (wasActive) {
      if (remaining.isEmpty) {
        widget.onSelectPage(null);
      } else {
        final int neighbor = liveIndex.clamp(0, remaining.length - 1);
        widget.onSelectPage(remaining[neighbor].id);
      }
    }
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      afterDelete,
    );
    final AppPalette p = afterDelete.palette;
    if (messenger != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              uiText('Sayfa çöpe taşındı.'),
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
                  final PageRow restored = await _ref
                      .read(pageRepositoryProvider)
                      .restorePageSnapshot(snapshot);
                  widget.onSelectPage(restored.id);
                } catch (_) {
                  // Belge artık yoksa geri alma sessizce başarısız olur.
                }
              },
            ),
          ),
        );
    }
  }

  Future<void> _setScrollDirection(String direction) async {
    await _ref
        .read(documentRepositoryProvider)
        .setScrollDirection(widget.document.id, direction);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (BuildContext context, WidgetRef menuRef, Widget? child) {
        final AppPalette p = context.palette;
        final List<PageRow> livePages =
            menuRef.watch(pagesProvider(widget.document.id)).valueOrNull ??
            widget.pages;
        int liveIndex = livePages.indexWhere(
          (PageRow p0) => p0.id == widget.page.id,
        );
        if (liveIndex < 0) liveIndex = widget.pageIndex;
        final PageRow livePage = liveIndex >= 0 && liveIndex < livePages.length
            ? livePages[liveIndex]
            : widget.page;
        final DocumentRow liveDocument =
            menuRef.watch(documentProvider(widget.document.id)).valueOrNull ??
            widget.document;
        final List<OutlineEntryRow> outline =
            menuRef.watch(outlineProvider(widget.document.id)).valueOrNull ??
            const <OutlineEntryRow>[];
        final OutlineEntryRow? outlineEntry = outline
            .where((OutlineEntryRow e) => e.pageId == livePage.id)
            .firstOrNull;
        final AppSettingsRow? settings = menuRef
            .watch(settingsProvider)
            .valueOrNull;
        final bool alignObjects = (settings?.alignObjects ?? 1) == 1;
        final bool quickWheelVisible = menuRef.watch(
          radialWheelVisibleProvider,
        );

        if (_view == _PageMenuView.rotate) {
          return _submenuShell(
            context,
            title: uiText('Sayfayı döndür'),
            children: <Widget>[
              AppMenuRow(
                icon: AppIcons.rotateRight,
                label: uiText('Saat yönünde 90°'),
                onTap: () => widget.onDefer(() => _rotatePage(livePage, 90)),
              ),
              AppMenuRow(
                icon: AppIcons.rotateLeft,
                label: uiText('Saat yönünün tersine 90°'),
                onTap: () => widget.onDefer(() => _rotatePage(livePage, -90)),
              ),
              AppMenuRow(
                icon: AppIcons.screenRotation,
                label: uiText('180° döndür'),
                onTap: () => widget.onDefer(() => _rotatePage(livePage, 180)),
              ),
            ],
          );
        }

        if (_view == _PageMenuView.scrollDirection) {
          final String current = liveDocument.scrollDirection;
          return _submenuShell(
            context,
            title: uiText('Kaydırma yönü'),
            children: <Widget>[
              AppMenuRow(
                icon: AppIcons.swapVertical,
                label: uiText('Dikey'),
                selected: current == 'vertical',
                trailingIcon: current == 'vertical' ? AppIcons.check : null,
                onTap: () =>
                    widget.onDefer(() => _setScrollDirection('vertical')),
              ),
              AppMenuRow(
                icon: AppIcons.swapHorizontal,
                label: uiText('Yatay'),
                selected: current == 'horizontal',
                trailingIcon: current == 'horizontal' ? AppIcons.check : null,
                onTap: () =>
                    widget.onDefer(() => _setScrollDirection('horizontal')),
              ),
            ],
          );
        }

        return AppPopoverSurface(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.xs,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    (isEnglish
                        ? 'Page ${liveIndex + 1}'
                        : 'Sayfa ${liveIndex + 1}'),
                    style: AppTypography.lg.copyWith(color: p.text),
                  ),
                ),
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-bookmark'),
                icon: livePage.isBookmarked == 1
                    ? AppIcons.bookmarkFilled
                    : AppIcons.bookmark,
                label: livePage.isBookmarked == 1
                    ? uiText('Yer imini kaldır')
                    : uiText('Sayfaya yer imi koy'),
                onTap: () => _toggleBookmark(livePage),
              ),
              AppMenuRow(
                icon: AppIcons.copy,
                label: uiText('Sayfayı kopyala'),
                onTap: () => widget.onDefer(() => _copyPage(livePage)),
              ),
              AppMenuRow(
                icon: AppIcons.copyAll,
                label: uiText('Sayfayı çoğalt'),
                onTap: () => widget.onDefer(() => _duplicatePage(livePage)),
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-move-up'),
                icon: AppIcons.arrowUp,
                label: uiText('Sayfayı yukarı taşı'),
                enabled: liveIndex > 0,
                onTap: liveIndex > 0
                    ? () => widget.onDefer(
                        () => _movePage(livePage, liveIndex - 1),
                      )
                    : null,
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-move-down'),
                icon: AppIcons.arrowDown,
                label: uiText('Sayfayı aşağı taşı'),
                enabled: liveIndex < livePages.length - 1,
                onTap: liveIndex < livePages.length - 1
                    ? () => widget.onDefer(
                        () => _movePage(livePage, liveIndex + 1),
                      )
                    : null,
              ),
              AppMenuRow(
                icon: AppIcons.rotateRight,
                label: uiText('Sayfayı döndür'),
                showChevron: true,
                onTap: () => setState(() => _view = _PageMenuView.rotate),
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-outline'),
                icon: AppIcons.listBullets,
                label: outlineEntry == null
                    ? uiText('Sayfayı anahata ekle')
                    : uiText('Anahattan çıkar'),
                onTap: () => _toggleOutline(livePage, liveIndex, outlineEntry),
              ),
              AppMenuRow(
                icon: AppIcons.dashboard,
                label: uiText('Şablonu değiştir'),
                onTap: () => widget.onDefer(() => _changeTemplate(livePage)),
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-goto'),
                icon: AppIcons.findInPage,
                label: uiText('Sayfaya git'),
                trailingText: '${liveIndex + 1} / ${livePages.length}',
                onTap: () =>
                    widget.onDefer(() => _goToPage(livePages, liveIndex)),
              ),
              _MenuGroupDivider(label: uiText('Ölçek ve Kalibrasyon')),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-a4-actual'),
                icon: AppIcons.crop,
                label: '1:1 A4',
                enabled: widget.onActualSize != null,
                trailingText: uiText('Gerçek boyut'),
                onTap: widget.onActualSize == null
                    ? null
                    : () => widget.onDefer(() async {
                        widget.onActualSize!.call();
                      }),
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-calibrate'),
                icon: AppIcons.ruler,
                label: uiText('Gerçek Boyut Kalibrasyonu (1:1 A4)'),
                onTap: () => widget.onDefer(() async {
                  final BuildContext dialogContext = _context;
                  final bool saved = await showDisplayCalibrationDialog(
                    dialogContext,
                    _ref,
                  );
                  if (saved && dialogContext.mounted) {
                    final double pxPerMm = _ref.read(pxPerMmProvider);
                    showAppSnack(
                      dialogContext,
                      '${uiText('Ekran kalibrasyonu kaydedildi: 1 mm = ')}'
                      '${pxPerMm.toStringAsFixed(2)} px',
                    );
                  }
                }),
              ),
              _MenuGroupDivider(label: uiText('Sayfayı Temizle veya Sil')),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-delete-objects'),
                icon: AppIcons.playlistRemove,
                label: uiText('Belirli Öğeleri Sil'),
                onTap: () =>
                    widget.onDefer(() => _deleteSelectedObjects(livePage)),
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-clear'),
                icon: AppIcons.deleteSweep,
                label: uiText('Sayfayı temizle'),
                tone: AppIconTone.danger,
                onTap: () => widget.onDefer(() => _clearPage(livePage)),
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-trash'),
                icon: AppIcons.delete,
                label: uiText('Çöpe taşı'),
                tone: AppIconTone.danger,
                onTap: () => widget.onDefer(
                  () => _trashPage(livePage, livePages, liveIndex),
                ),
              ),
              _MenuGroupDivider(label: uiText('Nesne Hizalama')),
              Row(
                children: <Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  AppIcon(AppIcons.gridOn, size: 20, color: p.textMuted),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppToggleRow(
                      key: const ValueKey<String>('page-menu-align'),
                      title: uiText('Nesneleri Hizala'),
                      value: alignObjects,
                      onChanged: _toggleAlign,
                    ),
                  ),
                ],
              ),
              _MenuGroupDivider(label: uiText('Ayarlar')),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-quick-wheel'),
                icon: AppIcons.circle,
                label: quickWheelVisible
                    ? uiText('Hızlı Araç Tekerini Gizle')
                    : uiText('Hızlı Araç Tekerini Göster'),
                onTap: () =>
                    menuRef.read(radialWheelVisibleProvider.notifier).state =
                        !quickWheelVisible,
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-scroll'),
                icon: AppIcons.swapVertical,
                label: uiText('Kaydırma yönü'),
                trailingText: liveDocument.scrollDirection == 'horizontal'
                    ? uiText('Yatay')
                    : uiText('Dikey'),
                showChevron: true,
                onTap: () =>
                    setState(() => _view = _PageMenuView.scrollDirection),
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-toolbar'),
                icon: AppIcons.settings,
                label: uiText('Araç çubuğunu özelleştirme'),
                onTap: () => widget.onDefer(
                  () => openToolbarCustomization(_context, _ref),
                ),
              ),
              AppMenuRow(
                key: const ValueKey<String>('page-menu-document-settings'),
                icon: AppIcons.tune,
                label: uiText('Belge ayarları'),
                onTap: () =>
                    widget.onDefer(() => showDocumentSettingsDrawer(_context)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _submenuShell(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    final AppPalette p = context.palette;
    return AppPopoverSurface(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            child: Row(
              children: <Widget>[
                AppIconButton(
                  icon: AppIcons.arrowLeft,
                  tooltip: uiText('Sayfa menüsüne dön'),
                  onPressed: () => setState(() => _view = _PageMenuView.main),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: AppTypography.lg.copyWith(color: p.text),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ...children,
        ],
      ),
    );
  }
}

class _MenuGroupDivider extends StatelessWidget {
  const _MenuGroupDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Divider(height: 1, color: p.border),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.xxs,
          ),
          child: Text(
            label,
            style: AppTypography.sm.copyWith(
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
        ),
      ],
    );
  }
}

Future<DocumentRow?> _showCopyTargetDialog(
  BuildContext context,
  List<DocumentRow> documents,
  String currentDocumentId,
) {
  return showAppModal<DocumentRow>(
    context,
    builder: (BuildContext modalContext) {
      final AppPalette p = modalContext.palette;
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: AppModalSurface(
            title: uiText('Sayfayı kopyala'),
            subtitle: uiText('Kopyanın ekleneceği belgeyi seç.'),
            onClose: () => Navigator.of(modalContext).pop(),
            actions: <Widget>[
              AppButton(
                label: uiText('Vazgeç'),
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(modalContext).pop(),
              ),
            ],
            child: documents.isEmpty
                ? AppEmptyState(
                    icon: AppIcons.folderOff,
                    title: uiText('Belge bulunamadı'),
                    message: uiText(
                      'Sayfanın kopyalanabileceği etkin bir belge yok.',
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (final DocumentRow doc in documents)
                        AppMenuRow(
                          key: ValueKey<String>('copy-target-${doc.id}'),
                          icon: _documentIcon(doc.type),
                          label: doc.title,
                          subtitle: doc.id == currentDocumentId
                              ? uiText('Bu belge · kopya sona eklenir')
                              : uiText('Kopya sona eklenir'),
                          showChevron: true,
                          onTap: () => Navigator.of(modalContext).pop(doc),
                        ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        uiText(
                          'Kopya, seçilen belgenin son sayfası olarak eklenir.',
                        ),
                        style: AppTypography.xs.copyWith(
                          fontWeight: FontWeight.w400,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      );
    },
  );
}

IconData _documentIcon(String type) {
  return switch (type) {
    'pdf' => AppIcons.pdf,
    'whiteboard' => AppIcons.dashboard,
    'textdoc' => AppIcons.notes,
    _ => AppIcons.book,
  };
}

Future<int?> _showGoToPageDialog(
  BuildContext context, {
  required int pageCount,
  required int currentIndex,
}) {
  return showAppModal<int>(
    context,
    builder: (BuildContext modalContext) {
      final AppPalette p = modalContext.palette;
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: AppModalSurface(
            title: uiText('Sayfaya git'),
            subtitle: (isEnglish
                ? 'Page ${currentIndex + 1} of $pageCount · choose a page to jump to.'
                : 'Sayfa ${currentIndex + 1} / $pageCount · gitmek istediğin sayfayı seç.'),
            onClose: () => Navigator.of(modalContext).pop(),
            child: pageCount <= 0
                ? Text(
                    uiText('Bu belgede sayfa yok.'),
                    style: AppTypography.sm.copyWith(color: p.textMuted),
                  )
                : Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      for (int i = 0; i < pageCount; i++)
                        Semantics(
                          label: (isEnglish
                              ? 'Page ${i + 1}'
                              : 'Sayfa ${i + 1}'),
                          button: true,
                          selected: i == currentIndex,
                          child: AppButton(
                            key: ValueKey<String>('goto-page-${i + 1}'),
                            label: '${i + 1}',
                            variant: i == currentIndex
                                ? AppButtonVariant.primary
                                : AppButtonVariant.secondary,
                            size: AppButtonSize.sm,
                            onPressed: () => Navigator.of(modalContext).pop(i),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      );
    },
  );
}

Future<List<String>?> _showDeleteObjectsDialog(
  BuildContext context,
  List<PageObjectRow> objects,
) {
  return showAppModal<List<String>>(
    context,
    builder: (BuildContext modalContext) =>
        _DeleteObjectsDialog(objects: objects),
  );
}

class _DeleteObjectsDialog extends StatefulWidget {
  const _DeleteObjectsDialog({required this.objects});

  final List<PageObjectRow> objects;

  @override
  State<_DeleteObjectsDialog> createState() => _DeleteObjectsDialogState();
}

class _DeleteObjectsDialogState extends State<_DeleteObjectsDialog> {
  final Set<String> _selected = <String>{};

  String _kindLabel(String kind) {
    return switch (kind) {
      'stroke' => uiText('Çizgi'),
      'shape' => uiText('Şekil'),
      'text' => uiText('Metin kutusu'),
      'sticky' => uiText('Yapışkan not'),
      'image' => uiText('Resim'),
      'element' => uiText('Çıkartma'),
      _ => uiText('Nesne'),
    };
  }

  IconData _kindIcon(String kind) {
    return switch (kind) {
      'stroke' => AppIcons.scribble,
      'shape' => AppIcons.shapes,
      'text' => AppIcons.text,
      'sticky' => AppIcons.stickyNote,
      'image' => AppIcons.image,
      'element' => AppIcons.stickers,
      _ => AppIcons.square,
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    int strokeNumber = 0;
    final List<(PageObjectRow, String)> labels = <(PageObjectRow, String)>[];
    for (final PageObjectRow object in widget.objects) {
      if (object.kind == 'stroke') strokeNumber++;
      final String label = object.kind == 'stroke'
          ? (isEnglish ? 'Stroke $strokeNumber' : 'Çizgi $strokeNumber')
          : _kindLabel(object.kind);
      labels.add((object, label));
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: AppModalSurface(
          title: uiText('Belirli öğeleri sil'),
          subtitle: uiText('Silmek istediğin nesneleri işaretle.'),
          onClose: () => Navigator.of(context).pop(),
          actions: <Widget>[
            AppButton(
              label: uiText('Vazgeç'),
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(
              label: uiText('Seçilenleri sil'),
              icon: AppIcons.delete,
              variant: AppButtonVariant.danger,
              onPressed: _selected.isEmpty
                  ? null
                  : () =>
                        Navigator.of(context)
                            .pop(_selected.toList(growable: false)),
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final (PageObjectRow object, String label) in labels)
                Semantics(
                  button: true,
                  checked: _selected.contains(object.id),
                  label: label,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: ValueKey<String>('delete-object-${object.id}'),
                      onTap: () => setState(() {
                        if (!_selected.add(object.id)) {
                          _selected.remove(object.id);
                        }
                      }),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      focusColor: p.focus.withValues(alpha: 0.2),
                      hoverColor: p.text.withValues(
                        alpha: context.isDark ? 0.08 : 0.04,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: AppSpacing.xxs,
                          ),
                          child: Row(
                            children: <Widget>[
                              AppIcon(
                                _kindIcon(object.kind),
                                size: 20,
                                color: p.textMuted,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  label,
                                  style: AppTypography.sm.copyWith(
                                    fontWeight: FontWeight.w500,
                                    color: p.text,
                                  ),
                                ),
                              ),
                              Checkbox(
                                value: _selected.contains(object.id),
                                onChanged: (bool? value) => setState(() {
                                  if (value ?? false) {
                                    _selected.add(object.id);
                                  } else {
                                    _selected.remove(object.id);
                                  }
                                }),
                                activeColor: p.accent,
                                checkColor: p.onAccent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
