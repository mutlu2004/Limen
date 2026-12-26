import 'package:x_notebook/core/ui_text.dart';

import 'dart:async';
import 'dart:ui' show PointerDeviceKind;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/widgets/app_feedback.dart';
import '../../app/widgets/app_popover.dart';
import '../../core/ink/pen_engine.dart';
import '../../core/media/image_pick_service.dart';
import '../../core/pdf/pdf_models.dart';
import '../../core/search/search_query.dart';
import '../../core/units/paper_units.dart';
import '../../data/database/app_database.dart';
import '../../data/models/object_content.dart';
import '../../data/models/search_models.dart';
import '../../data/repositories/object_repository.dart';
import '../../data/repositories/page_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/palette_keys.dart';
import '../../design_system/primitives.dart';
import '../pdf/pdf_import_actions.dart';
import '../pdf/share_export_popover.dart';
import '../search/search_highlight.dart';
import '../search/search_panel.dart';
import '../templates/template_picker_modal.dart';
import 'a4_actual_size_button.dart';
import 'a4_scale.dart';
import 'add_page_popover.dart';
import 'canvas_ergonomics_controller.dart';
import 'display_calibration.dart';
import 'color_picker_popover.dart';
import 'editor_controller.dart';
import 'editor_palette_bar.dart';
import 'editor_providers.dart';
import 'editor_rail.dart';
import 'editor_rail_actions.dart';
import 'editor_rail_common.dart';
import 'editor_state.dart';
import 'editor_toolbar.dart';
import 'editor_toolbar_items.dart';
import 'element_picker.dart';
import 'fullscreen_chrome.dart';
import 'fullscreen_controls.dart';
import 'image_crop_dialog.dart';
import 'object_menu_bar.dart';
import 'page_canvas.dart';
import 'page_menu.dart';
import 'page_sidebar.dart';
import 'ruler_overlay.dart';
import 'radial_wheel/radial_wheel_layer.dart';
import 'shape_palette.dart';
import 'sidebar_push_panel.dart';
import 'sticky_palette.dart';
import 'text_palette.dart';
import 'tool_options_popovers.dart';
import 'toolbar_customization_dialog.dart';
import 'zoom_controls.dart';
import '../../design_system/app_icons.dart' as legacy;
import '../../design_system/icons/app_icons.dart';

/// S10 — Araç çubuğu, sayfa paneli, çoklu sayfa tuvali, paletler, lasso/şekil/
/// lazer/cetvel araçları, nesne menüsü, zoom/pan ve salt okunur görünüm.
class EditorWorkspace extends ConsumerStatefulWidget {
  const EditorWorkspace({
    super.key,
    required this.document,
    required this.pages,
    required this.activePageId,
    required this.onSelectPage,
    required this.searchOpen,
    required this.onSearchOpenChanged,
    this.isFullscreenMode = false,
    this.onToggleFullscreen,
  });

  final DocumentRow document;
  final List<PageRow> pages;
  final String? activePageId;
  final ValueChanged<String?> onSelectPage;

  /// S13 arama paneli açık mı (belge menüsünden de açılabildiği için üstte).
  final bool searchOpen;
  final ValueChanged<bool> onSearchOpenChanged;

  /// Tek tık tam ekran (odak modu) açık mı.
  final bool isFullscreenMode;
  final VoidCallback? onToggleFullscreen;

  @override
  ConsumerState<EditorWorkspace> createState() => _EditorWorkspaceState();
}

class _EditorWorkspaceState extends ConsumerState<EditorWorkspace>
    with SingleTickerProviderStateMixin {
  final GlobalKey _addPageKey = GlobalKey();
  final GlobalKey _moreKey = GlobalKey();
  final GlobalKey _shareKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _pageKeys = <String, GlobalKey>{};

  /// Tam ekranda Escape ile çıkış için klavye odağı; normal düzende pasiftir.
  final FocusNode _workspaceFocus = FocusNode(debugLabel: 'editor-workspace');

  bool _sidebarOpen = false;
  SearchCanvasHighlight? _searchHighlight;
  bool _isNarrow = false;
  String? _pendingRevealId;
  String _rulerUnit = 'cm';
  RailCard _railCard = RailCard.none;
  EraserPanelView _eraserView = EraserPanelView.both;
  bool _pageMenuOpen = false;
  bool _rulerBarVisible = false;
  bool _rulerInteractionDown = false;

  /// Çimdikle geri alma tetiklendiğinde üstteki ve tekerdeki Geri Al
  /// ikonlarına nabız sinyali gönderen sayaç.
  final ValueNotifier<int> _undoPulse = ValueNotifier<int>(0);

  double? _toolAnchorX;
  EditorController? _textController;

  // Ergonomi: iki durumlu yazım / kağıt-zoom modu ve tuval dönüşümü.
  late final CanvasErgonomicsController _ergonomics;

  // 1:1 A4 gerçek boyut kilidi: ~200 ms'lik yumuşak matris geçişi.
  late final AnimationController _a4Controller;
  Matrix4 _a4From = Matrix4.identity();
  Matrix4 _a4To = Matrix4.identity();
  BoxConstraints? _lastCanvasConstraints;

  @override
  void initState() {
    super.initState();
    _ergonomics = CanvasErgonomicsController();
    _ergonomics.addListener(_onErgonomicsChanged);
    _a4Controller = AnimationController(
      vsync: this,
      duration: kA4ActualSizeDuration,
    )..addListener(_onA4AnimationTick);
  }

  void _onA4AnimationTick() {
    if (!mounted) return;
    final double t = Curves.easeOutCubic.transform(_a4Controller.value);
    _ergonomics.setMatrix(Matrix4Tween(begin: _a4From, end: _a4To).lerp(t));
  }

  void _onErgonomicsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant EditorWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activePageId != widget.activePageId) {
      _railCard = RailCard.none;
    }
    if (_pendingRevealId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryReveal());
    }
    // Belge menüsünden açıldığında panel önceliği alır, eski vurgu temizlenir.
    if (!oldWidget.searchOpen && widget.searchOpen) {
      _sidebarOpen = false;
      _searchHighlight = null;
    }
    // Tam ekrana girerken yardımcı paneller/kartlar kapanır; ekranda yalnızca
    // kâğıt, teker tetikleyicisi ve çıkış düğmesi kalır.
    if (!oldWidget.isFullscreenMode && widget.isFullscreenMode) {
      _sidebarOpen = false;
      _searchHighlight = null;
      _railCard = RailCard.none;
      _rulerBarVisible = false;
      _pageMenuOpen = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.isFullscreenMode) _workspaceFocus.requestFocus();
      });
    }
    final Set<String> liveIds = widget.pages.map((PageRow p) => p.id).toSet();
    _pageKeys.removeWhere((String id, GlobalKey key) => !liveIds.contains(id));
  }

  @override
  void dispose() {
    _a4Controller.dispose();
    _ergonomics.removeListener(_onErgonomicsChanged);
    _ergonomics.dispose();
    _scrollController.dispose();
    _workspaceFocus.dispose();
    _undoPulse.dispose();
    super.dispose();
  }

  PageRow? _effectiveActivePage() {
    if (widget.pages.isEmpty) return null;
    if (widget.activePageId != null) {
      for (final PageRow page in widget.pages) {
        if (page.id == widget.activePageId) return page;
      }
    }
    return widget.pages.first;
  }

  GlobalKey _keyForPage(String pageId) {
    return _pageKeys.putIfAbsent(
      pageId,
      () => GlobalKey(debugLabel: 'editor-page-$pageId'),
    );
  }

  void _selectAndReveal(String? pageId) {
    widget.onSelectPage(pageId);
    if (pageId == null) return;
    _pendingRevealId = pageId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryReveal());
  }

  // ---------------------------------------------------------------------------
  // S13 — Belge içi arama paneli
  // ---------------------------------------------------------------------------

  void _toggleSidebar() {
    setState(() {
      _sidebarOpen = !_sidebarOpen;
      if (_sidebarOpen) _searchHighlight = null;
    });
    if (_sidebarOpen && widget.searchOpen) {
      widget.onSearchOpenChanged(false);
    }
  }

  void _toggleSearch() {
    if (widget.searchOpen) {
      _closeSearch();
      return;
    }
    setState(() {
      _sidebarOpen = false;
      _searchHighlight = null;
    });
    widget.onSearchOpenChanged(true);
  }

  void _closeSearch({bool keepHighlight = false}) {
    if (!keepHighlight && _searchHighlight != null) {
      setState(() => _searchHighlight = null);
    }
    if (widget.searchOpen) widget.onSearchOpenChanged(false);
  }

  void _handleSearchChanged() {
    if (_searchHighlight == null) return;
    setState(() => _searchHighlight = null);
  }

  bool _objectMatchesSearch(PageObjectRow row, List<String> tokens) {
    if (row.kind == 'text') {
      return matchesSearchTokens(
        TextBoxContent.fromProps(row.props).text,
        tokens,
      );
    }
    if (row.kind == 'sticky') {
      return matchesSearchTokens(
        StickyNoteContent.fromProps(row.props).text,
        tokens,
      );
    }
    return false;
  }

  /// Sonuca dokununca sayfaya kaydırır; yazılı metinse eşleşen nesneleri
  /// çerçeveler, PDF/OCR ise tuval üstünde eşleşme şeridi gösterir.
  Future<void> _handleSearchResult(SearchHit hit, List<String> tokens) async {
    _selectAndReveal(hit.pageId);
    Set<String> matchedIds = const <String>{};
    if (hit.source == 'typed' && tokens.isNotEmpty) {
      final List<PageObjectRow> objects = await ref
          .read(objectRepositoryProvider)
          .getPageObjects(hit.pageId);
      matchedIds = <String>{
        for (final PageObjectRow row in objects)
          if (_objectMatchesSearch(row, tokens)) row.id,
      };
    }
    if (!mounted) return;
    setState(() {
      _searchHighlight = SearchCanvasHighlight.fromHit(
        hit,
        objectIds: matchedIds,
      );
    });
    // Dar düzende panel tuvali örten katman olduğundan sonuçta kapanır;
    // vurgu sayfada kalır.
    if (_isNarrow && widget.searchOpen) {
      widget.onSearchOpenChanged(false);
    }
  }

  KeyEventResult _handleWorkspaceKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      if (widget.searchOpen) {
        _closeSearch();
        return KeyEventResult.handled;
      }
      if (widget.isFullscreenMode) {
        widget.onToggleFullscreen?.call();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  bool get _verticalPdf =>
      widget.document.type == 'pdf' &&
      widget.document.scrollDirection != 'horizontal';

  double get _pageGap => _verticalPdf ? 6 : AppSpacing.xl;
  double? _pinchStartScroll;

  double _pageExtent(PageRow page, BoxConstraints bounds, bool horizontal) {
    final width = _pageWidthFor(context, bounds, page, horizontal: horizontal);
    final height = (page.rotation ~/ 90).isOdd
        ? width * page.width / page.height
        : width * page.height / page.width;
    return (horizontal ? width : height) + _pageGap;
  }

  void _tryReveal() {
    if (!mounted) return;
    final String? id = _pendingRevealId;
    if (id == null) return;
    final bool exists = widget.pages.any((PageRow p) => p.id == id);
    if (!exists) return;
    final BuildContext? targetContext = _pageKeys[id]?.currentContext;
    if (targetContext == null) {
      final bounds = _lastCanvasConstraints;
      if (bounds == null || !_scrollController.hasClients) return;
      final horizontal = widget.document.scrollDirection == 'horizontal';
      double offset = horizontal ? AppSpacing.xl : AppSpacing.huge;
      for (final page in widget.pages) {
        if (page.id == id) break;
        offset += _pageExtent(page, bounds, horizontal);
      }
      _pendingRevealId = null;
      _scrollController.jumpTo(
        offset.clamp(0.0, _scrollController.position.maxScrollExtent),
      );
      return;
    }
    _pendingRevealId = null;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    Scrollable.ensureVisible(
      targetContext,
      alignment: 0.05,
      duration: reduceMotion ? Duration.zero : AppMotion.slow,
      curve: AppMotion.ease,
    );
  }

  String _paperStyleFor(PageRow page, List<TemplateRow> templates) {
    if (page.backgroundKind == 'blank') return 'blank';
    if (page.backgroundKind != 'template') return 'blank';
    final String templateId =
        page.templateId ?? widget.document.templateId ?? 'kareli';
    for (final TemplateRow template in templates) {
      if (template.id == templateId) return template.paperStyle;
    }
    return 'grid';
  }

  TemplateRow? _recentTemplate(
    List<TemplateRow> templates,
    PageRow? activePage,
  ) {
    String? id;
    if (activePage != null && activePage.backgroundKind == 'template') {
      id = activePage.templateId;
    }
    id ??= widget.document.templateId ?? 'kareli';
    for (final TemplateRow template in templates) {
      if (template.id == id) return template;
    }
    return templates.isEmpty ? null : templates.first;
  }

  Future<void> _insertPageFromRequest(
    AddPageRequest request, {
    required PageRow? anchorPage,
    String? templateId,
  }) async {
    final PageRow created = await ref
        .read(pageRepositoryProvider)
        .insertPage(
          widget.document.id,
          anchor: request.anchor,
          anchorPageId: anchorPage?.id,
          templateId: templateId,
        );
    if (!mounted) return;
    _selectAndReveal(created.id);
  }

  Future<void> _openAddPage(
    BuildContext? anchor, {
    required PageAnchor defaultAnchor,
    required PageRow? anchorPage,
  }) async {
    if (anchor == null || !anchor.mounted) return;
    final List<TemplateRow> templates =
        ref.read(templatesProvider).valueOrNull ?? const <TemplateRow>[];
    final TemplateRow? recent = _recentTemplate(templates, anchorPage);
    final AddPageRequest? request = await showAddPagePopover(
      context,
      anchorContext: anchor,
      defaultAnchor: defaultAnchor,
      recentTemplate: recent,
      hasPages: widget.pages.isNotEmpty,
      paperColorKey: widget.document.paperColor,
    );
    if (request == null || !mounted) return;
    try {
      switch (request.choice) {
        case AddPageChoice.template:
          await _insertPageFromRequest(
            request,
            anchorPage: anchorPage,
            templateId: request.templateId,
          );
        case AddPageChoice.moreTemplates:
          final TemplateRow? picked = await showTemplatePickerModal(
            context,
            title: uiText('Sayfa şablonu seç'),
            subtitle: uiText('Yeni sayfanın kâğıt düzenini seç.'),
            selectedTemplateId: recent?.id,
          );
          if (picked == null || !mounted) return;
          await _insertPageFromRequest(
            request,
            anchorPage: anchorPage,
            templateId: picked.id,
          );
        case AddPageChoice.image:
          await _insertImagePageFromPicker(
            request,
            anchorPage: anchorPage,
            camera: false,
          );
        case AddPageChoice.photo:
          await _insertImagePageFromPicker(
            request,
            anchorPage: anchorPage,
            camera: true,
          );
        case AddPageChoice.import:
          final List<PageRow>? pages = await insertPdfPagesIntoDocument(
            context,
            ref,
            documentId: widget.document.id,
            anchor: request.anchor,
            anchorPageId: anchorPage?.id,
          );
          if (pages != null && pages.isNotEmpty && mounted) {
            _selectAndReveal(pages.first.id);
          }
      }
    } catch (_) {
      if (mounted) {
        showAppSnack(
          context,
          uiText('Sayfa eklenemedi. Tekrar dene.'),
          error: true,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // M4 — Resim / çıkartma / metin / yapışkan not girişleri
  // ---------------------------------------------------------------------------

  /// Cihaz galerisi veya kameradan görsel seçer; hata/iptal durumunu yönetir.
  Future<PickedImage?> _pickImage({required bool camera}) async {
    final ImagePickService service = ref.read(imagePickServiceProvider);
    try {
      final PickedImage? picked = camera
          ? await service.captureWithCamera()
          : await service.pickFromGallery();
      return picked;
    } catch (_) {
      if (mounted) {
        showAppSnack(
          context,
          camera
              ? uiText('Kamera açılamadı. Fotoğraf çekilemedi.')
              : uiText('Galeri açılamadı. Resim seçilemedi.'),
          error: true,
        );
      }
      return null;
    }
  }

  /// S27 "Resim ekle" / "Fotoğraf çek": medyayı içe aktarır ve etkin sayfaya
  /// resim nesnesi olarak ekler.
  Future<void> _insertImageFromPicker(
    EditorController? controller, {
    required bool camera,
  }) async {
    if (controller == null) return;
    final PickedImage? picked = await _pickImage(camera: camera);
    if (picked == null || !mounted) return;
    try {
      final media = await ref
          .read(mediaRepositoryProvider)
          .importImage(
            bytes: picked.bytes,
            source: camera ? 'camera' : 'gallery',
            mimeType: picked.mimeType,
            fileName: picked.name,
          );
      if (!mounted) return;
      await controller.insertImage(
        media: media,
        source: camera ? 'camera' : 'gallery',
      );
    } catch (_) {
      if (mounted) {
        showAppSnack(
          context,
          uiText('Resim eklenemedi. Tekrar dene.'),
          error: true,
        );
      }
    }
  }

  /// S23 "Resim" / "Fotoğraf çek": yeni sayfa açar ve görseli sayfaya sığdırır.
  Future<void> _insertImagePageFromPicker(
    AddPageRequest request, {
    required PageRow? anchorPage,
    required bool camera,
  }) async {
    final PickedImage? picked = await _pickImage(camera: camera);
    if (picked == null || !mounted) return;
    final media = await ref
        .read(mediaRepositoryProvider)
        .importImage(
          bytes: picked.bytes,
          source: camera ? 'camera' : 'gallery',
          mimeType: picked.mimeType,
          fileName: picked.name,
        );
    if (!mounted) return;
    final PageRow created = await ref
        .read(pageRepositoryProvider)
        .insertPage(
          widget.document.id,
          anchor: request.anchor,
          anchorPageId: anchorPage?.id,
          templateId: request.templateId,
        );
    await ref
        .read(objectRepositoryProvider)
        .addFittedImage(created, media, camera ? 'camera' : 'gallery');
    if (!mounted) return;
    _selectAndReveal(created.id);
  }

  Future<void> _openImageMenu(
    BuildContext anchor,
    EditorController? controller,
  ) async {
    if (controller == null || !anchor.mounted) return;
    int action = 0;
    await showAppPopover(
      context,
      anchorContext: anchor,
      width: 240,
      alignEnd: false,
      direction: AppPopoverDirection.belowAnchor,
      showArrow: true,
      barrierLabel: uiText('Resim menüsünü kapat'),
      builder: (BuildContext popContext, VoidCallback dismiss) {
        return AppPopoverSurface(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppMenuRow(
                key: const ValueKey<String>('image-insert-gallery'),
                appIcon: AppIconId.image,
                label: uiText('Resim ekle'),
                onTap: () {
                  action = 1;
                  dismiss();
                },
              ),
              AppMenuRow(
                key: const ValueKey<String>('image-insert-camera'),
                icon: legacy.AppIcons.camera,
                label: uiText('Fotoğraf çek'),
                onTap: () {
                  action = 2;
                  dismiss();
                },
              ),
            ],
          ),
        );
      },
    );
    final int chosen = action;
    if (!mounted || chosen == 0) return;
    await _insertImageFromPicker(controller, camera: chosen == 2);
  }

  Future<void> _openElementPicker(
    BuildContext anchor,
    EditorController? controller,
  ) async {
    if (controller == null || !anchor.mounted) return;
    await showElementPickerPopover(
      context,
      anchorContext: anchor,
      onElementSelected: (ref) {
        controller.addElement(element: ref);
      },
    );
  }

  Future<void> _openImageCrop(
    EditorController controller,
    PageObjectRow row,
  ) async {
    final String? mediaId = row.mediaId;
    final media = mediaId == null
        ? null
        : await ref.read(mediaRepositoryProvider).getById(mediaId);
    final Uint8List? bytes = media == null
        ? null
        : await ref.read(mediaRepositoryProvider).readBytes(media);
    if (!mounted) return;
    final double? aspect =
        (media?.width != null && media?.height != null && media!.height! > 0)
        ? media.width! / media.height!
        : null;
    final ImageCrop? crop = await showImageCropDialog(
      context,
      initialCrop: ImageContent.fromProps(row.props).crop,
      imageBytes: bytes,
      aspectRatio: aspect,
    );
    if (crop == null || !mounted) return;
    await controller.cropImage(row.id, crop);
  }

  Future<void> _shareImageObject(PageObjectRow row) async {
    final String? mediaId = row.mediaId;
    final media = mediaId == null
        ? null
        : await ref.read(mediaRepositoryProvider).getById(mediaId);
    final String? path = media == null
        ? null
        : ref.read(mediaRepositoryProvider).filePathFor(media);
    if (path == null) {
      if (mounted) {
        showAppSnack(
          context,
          uiText('Paylaşılacak görsel dosyası bulunamadı.'),
          error: true,
        );
      }
      return;
    }
    try {
      await ref
          .read(shareServiceProvider)
          .shareFile(path: path, text: uiText('X not defterinden görsel'));
    } catch (_) {
      if (mounted) {
        showAppSnack(
          context,
          uiText('Görsel paylaşılamadı. Tekrar dene.'),
          error: true,
        );
      }
    }
  }

  /// PDF içi dış bağlantıyı açar veya aynı PDF'teki hedef sayfaya gider.
  Future<void> _openPdfLink(PdfLinkInfo link, PageRow source) async {
    final String? url = link.url;
    if (url != null && url.isNotEmpty) {
      bool opened = false;
      try {
        opened = await ref.read(pdfLinkServiceProvider).openUrl(url);
      } catch (_) {
        opened = false;
      }
      if (!opened && mounted) {
        showAppSnack(context, uiText('Bağlantı açılamadı.'), error: true);
      }
      return;
    }
    final int? destination = link.destinationPageIndex;
    if (destination == null) return;
    PageRow? target;
    for (final PageRow page in widget.pages) {
      if (page.backgroundKind == 'pdf' &&
          page.pdfPageIndex == destination &&
          page.backgroundMediaId == source.backgroundMediaId) {
        target = page;
        break;
      }
    }
    target ??= widget.pages
        .where(
          (PageRow page) =>
              page.backgroundKind == 'pdf' && page.pdfPageIndex == destination,
        )
        .firstOrNull;
    if (target == null) {
      if (mounted) {
        showAppSnack(
          context,
          uiText('Bağlantılı sayfa bu belgede bulunamadı.'),
        );
      }
      return;
    }
    _selectAndReveal(target.id);
  }

  Future<void> _openPageMenu(
    PageRow page,
    int index,
    BuildContext anchor,
  ) async {
    await showPageOptionsMenu(
      context,
      ref,
      anchorContext: anchor,
      document: widget.document,
      page: page,
      pageIndex: index,
      pages: widget.pages,
      activePageId: _effectiveActivePage()?.id,
      onSelectPage: _selectAndReveal,
      onActualSize: () => _applyA4ActualSize(page),
    );
  }

  Future<void> _openShareExport() async {
    final BuildContext? anchor = _shareKey.currentContext;
    if (anchor == null || !anchor.mounted) return;
    await showShareExportPopover(
      context,
      ref,
      document: widget.document,
      anchorContext: anchor,
    );
  }

  // ---------------------------------------------------------------------------
  // Araç seçenekleri / ekstralar
  // ---------------------------------------------------------------------------

  Future<void> _openToolOptions(
    EditorToolbarItemDef def,
    BuildContext anchor,
    PageRow? activePage,
    EditorController? controller,
  ) async {
    if (!anchor.mounted) return;
    switch (def.key) {
      case 'extras':
        await _openExtrasMenu(anchor);
      case 'elements':
        if (activePage == null || controller == null) return;
        await _openElementPicker(anchor, controller);
      case 'image':
        if (activePage == null || controller == null) return;
        await _openImageMenu(anchor, controller);
      case 'lasso':
        if (activePage == null || controller == null) return;
        controller.setTool(EditorTool.lasso);
        await showLassoOptionsPopover(
          context,
          anchorContext: anchor,
          args: EditorArgs(pageId: activePage.id),
        );
      case 'laser':
        if (activePage == null || controller == null) return;
        controller.setTool(EditorTool.laser);
        await showLaserOptionsPopover(
          context,
          anchorContext: anchor,
          args: EditorArgs(pageId: activePage.id),
        );
      case 'shapes':
        controller?.setTool(EditorTool.shape);
      default:
        if (def.tool != null) controller?.setTool(def.tool!);
    }
  }

  Future<void> _openExtrasMenu(BuildContext anchor) async {
    int action = 0;
    await showAppPopover(
      context,
      anchorContext: anchor,
      width: 300,
      direction: AppPopoverDirection.belowAnchor,
      showArrow: true,
      builder: (BuildContext popContext, VoidCallback dismiss) {
        return AppPopoverSurface(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppMenuRow(
                key: const ValueKey<String>('extras-record'),
                appIcon: AppIconId.mic,
                label: uiText('Kaydet ve özetle'),
                tone: AppIconTone.danger,
                onTap: () {
                  action = 1;
                  dismiss();
                },
              ),
              AppMenuRow(
                key: const ValueKey<String>('extras-recordings'),
                icon: legacy.AppIcons.waveform,
                label: uiText('Kayıtları göster'),
                onTap: () {
                  action = 2;
                  dismiss();
                },
              ),
              const AppMenuDivider(),
              AppMenuRow(
                key: const ValueKey<String>('extras-customize'),
                label: uiText('Araç çubuğunu özelleştirme'),
                onTap: () {
                  action = 3;
                  dismiss();
                },
              ),
            ],
          ),
        );
      },
    );
    if (!mounted || action == 0) return;
    if (action == 1) {
      showAppSnack(
        context,
        uiText('Ses kaydı ve özet sonraki adımda (S2) açılacak.'),
      );
    } else if (action == 2) {
      showAppSnack(context, uiText('Bu belgede henüz ses kaydı yok.'));
    } else if (action == 3) {
      await openToolbarCustomization(context, ref);
    }
  }

  // ---------------------------------------------------------------------------
  // Zoom / pan
  // ---------------------------------------------------------------------------

  void _zoomBy(double factor) {
    _a4Controller.stop();
    final view = _ergonomics.transform;
    final before = view.scale;
    final y = view.translation.dy;
    _ergonomics.zoomBy(factor);
    // Dikey defterde uzaklaştırırken üst kenarı aşağı sürükleme.
    if (widget.document.scrollDirection != 'horizontal' &&
        view.scale < before &&
        view.scale < 1 &&
        view.rotation.abs() < 0.001) {
      final matrix = view.matrix;
      matrix.setEntry(1, 3, y * view.scale / before);
      _ergonomics.setMatrix(matrix);
    }
  }

  void _fitPage(PageRow page, BoxConstraints bounds, bool horizontal) {
    _a4Controller.stop();
    final width = _pageWidthFor(context, bounds, page, horizontal: horizontal);
    final height =
        width *
        ((page.rotation ~/ 90).isOdd
            ? page.width / page.height
            : page.height / page.width);
    final top = bounds.maxWidth < 700 ? 112.0 : 60.0;
    final available = math.max(1.0, bounds.maxHeight - top - AppSpacing.sm);
    final scale = math.min(available / height, (bounds.maxWidth - 16) / width);
    if (scale <= 0) return;
    final box =
        _keyForPage(page.id).currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final viewport = RenderAbstractViewport.of(box);
    final origin = box.localToGlobal(Offset.zero, ancestor: viewport);
    final target = Matrix4.diagonal3Values(scale, scale, 1);
    target.setEntry(
      0,
      3,
      (bounds.maxWidth - width * scale) / 2 - origin.dx * scale,
    );
    target.setEntry(
      1,
      3,
      top + (available - height * scale) / 2 - origin.dy * scale,
    );
    _ergonomics.setMatrix(target);
  }

  void _resetZoom() {
    _a4Controller.stop();
    _ergonomics.resetZoom();
  }

  /// "1:1 A4" boyut kilidi: sayfa genişliği ekranda tam 210 mm (kalibre edilmiş
  /// `pxPerMm` ile) olacak şekilde ~200 ms'lik yumuşak animasyonla yakınlaştırır
  /// ve sayfayı yatayda ortalar.
  void _applyA4ActualSize(PageRow page) {
    final BoxConstraints? constraints = _lastCanvasConstraints;
    if (!mounted || constraints == null || constraints.maxWidth <= 0) return;
    final double pxPerMm = ref.read(pxPerMmProvider);
    if (!pxPerMm.isFinite || pxPerMm <= 0) return;
    final bool horizontal = widget.document.scrollDirection == 'horizontal';
    final double layoutWidth = _pageWidthFor(
      context,
      constraints,
      page,
      horizontal: horizontal,
    );
    final Size viewport = constraints.biggest;
    final double scale = a4ActualSizeScale(
      pageWidthMm: pageWidthToMm(page.width),
      pageWidthLayout: layoutWidth,
      pxPerMm: pxPerMm,
      // 1:1 modu Kağıt/Zoom Modu'na geçer; kağıt katmanı 0.985 ölçeklenir.
      paperScale: page.backgroundKind == 'pdf' ? 1.0 : kPaperTransformModeScale,
    );
    final int pageIndex = widget.pages.indexWhere(
      (PageRow item) => item.id == page.id,
    );
    final double pageCenterX = horizontal
        ? horizontalPageCenterX(
            pageIndex: pageIndex,
            pageWidthLayout: layoutWidth,
            leadingPadding: AppSpacing.xl,
            pageGap: AppSpacing.xl,
          )
        : viewport.width / 2;
    final Matrix4 target = a4ActualSizeMatrix(
      scale: scale,
      viewportWidth: viewport.width,
      pageCenterX: pageCenterX,
      pageTopY: horizontal ? AppSpacing.lg : AppSpacing.huge,
      topInset: AppSpacing.sm,
    );
    _ergonomics.enterTransformMode();
    if (MediaQuery.disableAnimationsOf(context)) {
      _a4Controller.stop();
      _ergonomics.setMatrix(target);
      return;
    }
    _a4From = _ergonomics.transform.matrix;
    _a4To = target;
    _a4Controller.forward(from: 0);
  }

  void _onCanvasPointerDown(PointerDownEvent event) {
    _ergonomics.handlePointerDown(event);
    if (_verticalPdf &&
        _ergonomics.isPinching &&
        _scrollController.hasClients) {
      _pinchStartScroll ??= _scrollController.offset;
    }
  }

  void _onCanvasPointerMove(PointerMoveEvent event) {
    _ergonomics.handlePointerMove(event);
    final start = _pinchStartScroll;
    if (start == null ||
        !_ergonomics.isPinching ||
        !_ergonomics.isCanvasTransformMode ||
        !_scrollController.hasClients ||
        event.kind != PointerDeviceKind.touch) {
      return;
    }
    // Dönüşüm hareketi ilk matrise göre hesaplanır. Dikey ötelemeyi
    // listeye aktararak üstteki sayfaları da görünür ve dokunulur tut.
    final view = _ergonomics.transform;
    final matrix = view.matrix;
    final position = _scrollController.position;
    if (view.rotation.abs() < 0.001) {
      final target = (start - view.translation.dy / view.scale).clamp(
        0.0,
        position.maxScrollExtent,
      );
      if ((target - position.pixels).abs() > 0.01) {
        _scrollController.jumpTo(target);
      }
      matrix.setEntry(1, 3, 0);
    } else {
      matrix.translateByDouble(0, position.pixels - start, 0, 1);
    }
    _ergonomics.setMatrix(matrix);
  }

  void _onCanvasPointerEnd(PointerEvent event) {
    _ergonomics.handlePointerEnd(event);
    if (!_ergonomics.isPinching) _pinchStartScroll = null;
  }

  // ---------------------------------------------------------------------------
  // Sağ dikey araç çubuğu (kalem / silgi modları) ve kartları
  // ---------------------------------------------------------------------------

  RailCard? _railCardForTool(EditorTool tool) => switch (tool) {
    EditorTool.pen => RailCard.pen,
    EditorTool.shape => RailCard.shape,
    EditorTool.pencil => RailCard.pencil,
    EditorTool.highlighter => RailCard.highlighter,
    EditorTool.tape => RailCard.tape,
    EditorTool.eraser => RailCard.eraser,
    _ => null,
  };

  /// Dokunma aracı seçer, basılı tutma ayarları açar.
  void _handleSelectTool(
    EditorTool tool,
    EditorState current,
    EditorController? controller, {

    bool openOptions = false,
  }) {
    if (controller == null) return;
    if (current.tool != tool) controller.setTool(tool);
    setState(() {
      if (current.tool != tool) _rulerBarVisible = false;
      _railCard = openOptions
          ? (_railCardForTool(tool) ?? RailCard.none)
          : RailCard.none;
      if (_railCard == RailCard.eraser) _eraserView = EraserPanelView.both;
    });
  }

  void _handleEraserIconTap(bool advanced) {
    setState(() {
      final EraserPanelView target = advanced
          ? EraserPanelView.advanced
          : EraserPanelView.mode;
      if (_railCard != RailCard.eraser) {
        _railCard = RailCard.eraser;
        _eraserView = target;
      } else if (_eraserView == target) {
        _railCard = RailCard.none;
      } else {
        _eraserView = target;
      }
    });
  }

  void _applyRailColor(
    int argb,
    EditorTool tool,
    EditorController? controller,
  ) {
    if (controller == null) return;
    switch (tool) {
      case EditorTool.highlighter:
        controller.setHighlighterColor(argb);
      case EditorTool.tape:
        controller.setTapeColor(argb);
      case EditorTool.shape:
        controller.setShapeColor(argb);
      default:
        controller.setPenColor(argb);
    }
  }

  void _applyRailWidth(
    double width,
    EditorTool tool,
    EditorController? controller,
  ) {
    if (controller == null) return;
    switch (tool) {
      case EditorTool.highlighter:
        controller.setHighlighterWidth(width);
      case EditorTool.tape:
        controller.setTapeWidth(width);
      case EditorTool.shape:
        controller.setShapeWidth(width);
      default:
        controller.setPenWidth(width);
    }
  }

  Future<void> _openCustomColor(
    BuildContext anchor,
    EditorState current,
    EditorController? controller,
  ) async {
    if (controller == null || !anchor.mounted) return;
    final int initial = switch (current.tool) {
      EditorTool.highlighter => current.highlighterColor,
      EditorTool.tape => current.tapeColor,
      EditorTool.shape => current.shapeColor,
      _ => current.penColor,
    };
    final String title = switch (current.tool) {
      EditorTool.highlighter => uiText('Vurgulayıcı rengi'),
      EditorTool.tape => uiText('Bant rengi'),
      EditorTool.shape => uiText('Şekil rengi'),
      _ => uiText('Kalem rengi'),
    };
    await showColorPickerPopover(
      context,
      anchorContext: anchor,
      initialColor: initial,
      title: title,
      onColorSelected: (int argb) =>
          _applyRailColor(argb, current.tool, controller),
    );
  }

  Future<void> _openPenMovements() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppPalette p = dialogContext.palette;
        return AlertDialog(
          key: const ValueKey<String>('pen-movements-dialog'),
          backgroundColor: p.surfaceRaised,
          title: Text(
            uiText('Kalem hareketleri'),
            style: AppTypography.lg.copyWith(color: p.text, fontSize: 18),
          ),
          content: Text(
            '${uiText('Kalemle çizerken kısa bir duraklama şekil tanımayı başlatır. ')}'
            '${uiText('Basınç duyarlılığı ve çizgi stabilizasyonu kalem kartından ayarlanabilir.')}',
            style: AppTypography.sm.copyWith(color: p.textMuted),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(uiText('Kapat')),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleClearPage(
    EditorState current,
    EditorController? controller,
  ) async {
    if (controller == null || current.objects.isEmpty) return;
    await controller.clearPage();
    if (mounted) showAppSnack(context, uiText('Sayfa temizlendi.'));
  }

  Future<void> _handleClearTapes(EditorController? controller) async {
    if (controller == null) return;
    await controller.removeAllTapes();
    if (mounted) showAppSnack(context, uiText('Bantlar sayfadan kaldırıldı.'));
  }

  void _hideRulerBar() {
    if (!_rulerBarVisible) return;
    setState(() => _rulerBarVisible = false);
  }

  void _noteRulerInteraction() {
    _rulerInteractionDown = true;
  }

  /// Cetvel veya bağlam çubuğu dışındaki boş alana dokunulunca çubuğu gizler.
  void _handleCanvasSurfacePointerDown(PointerDownEvent event) {
    if (!_rulerBarVisible) {
      Future<void>.microtask(() => _rulerInteractionDown = false);
      return;
    }
    Future<void>.microtask(() {
      if (!mounted) return;
      if (_rulerInteractionDown) {
        _rulerInteractionDown = false;
        return;
      }
      if (_rulerBarVisible) setState(() => _rulerBarVisible = false);
    });
  }

  EditorRailActions _railActions(
    EditorState current,
    EditorController? controller,
  ) {
    return EditorRailActions(
      onSelectTool: (EditorTool tool) =>
          _handleSelectTool(tool, current, controller),
      onToolLongPress: (tool) =>
          _handleSelectTool(tool, current, controller, openOptions: true),
      onToggleEraserIcon: _handleEraserIconTap,
      onEraserSizeSelected: (double scale) => controller?.setEraserScale(scale),
      onRailColorSelected: (int argb) =>
          _applyRailColor(argb, current.tool, controller),
      onRailWidthSelected: (double width) =>
          _applyRailWidth(width, current.tool, controller),
      onCustomColor: (BuildContext anchor) =>
          _openCustomColor(anchor, current, controller),
      onPenTypeChanged: (PenType type) => controller?.setPenType(type),
      onPenWidthMmChanged: (double mm) => controller?.setPenWidthMm(mm),
      onPressureChanged: (double value) =>
          controller?.setPressureSensitivity(value),
      onStabilizationChanged: (double value) =>
          controller?.setPenStabilization(value),
      onSharpnessChanged: (double value) => controller?.setTipSharpness(value),
      onDrawAndHoldChanged: (bool value) => controller?.setPenDrawHold(value),
      onPenPatternChanged: (String pattern) =>
          controller?.setPenPattern(pattern),
      onPenMovements: _openPenMovements,
      onPencilDrawAndHoldChanged: (bool value) =>
          controller?.setPencilDrawAndHold(value),
      onHighlighterStabilizationChanged: (double value) =>
          controller?.setHighlighterStabilization(value),
      onHighlighterStraightLineChanged: (bool value) =>
          controller?.setHighlighterStraightLine(value),
      onTapeStraightChanged: (bool value) => controller?.setTapeStraight(value),
      onClearTapes: () => _handleClearTapes(controller),
      onEraserModeChanged: (EraserMode mode) => controller?.setEraserMode(mode),
      onEraserFilterChanged: (String tool, bool enabled) =>
          controller?.setEraserFilter(tool, enabled),
      onEraserAutoDeselectChanged: (bool value) =>
          controller?.setEraserAutoDeselect(value),
      onClearPage: () => _handleClearPage(current, controller),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<TemplateRow> templates =
        ref.watch(templatesProvider).valueOrNull ?? const <TemplateRow>[];
    final AppSettingsRow? settings = ref.watch(settingsProvider).valueOrNull;
    final List<String> toolbarItems = parseToolbarItems(settings?.toolbarItems);
    final bool readOnly = ref.watch(editorReadOnlyProvider);
    ref.watch(pxPerMmProvider);
    final PageRow? activePage = _effectiveActivePage();
    final int activeIndex = activePage == null
        ? -1
        : widget.pages.indexWhere((PageRow p0) => p0.id == activePage.id);
    final Color paperColor = paperColorForKey(
      context,
      widget.document.paperColor,
    );
    final Color lineColor = paperLineColorForKey(
      context,
      widget.document.paperColor,
    );

    EditorState? activeState;
    EditorController? activeController;
    if (activePage != null) {
      final EditorArgs args = EditorArgs(pageId: activePage.id);
      final EditorState watchedState = ref.watch(
        editorControllerProvider(args),
      );
      activeState = watchedState;
      final EditorController controller = ref.read(
        editorControllerProvider(args).notifier,
      );
      activeController = controller;
      if (widget.document.type == 'textdoc' && _textController != controller) {
        _textController = controller;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted ||
              _effectiveActivePage()?.id != args.pageId ||
              ref.read(editorControllerProvider(args).notifier) != controller) {
            return;
          }
          controller.setTool(EditorTool.text);
        });
      }
      controller.setAlignObjects((settings?.alignObjects ?? 1) == 1);
      ref.listen<EditorState>(editorControllerProvider(args), (
        EditorState? previous,
        EditorState next,
      ) {
        final String? message = next.errorMessage;
        if (message != null && previous?.errorMessage != message) {
          showAppSnack(context, message, error: true);
          Future<void>.microtask(controller.clearError);
        }
      });
      if (watchedState.readOnly != readOnly) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !controller.mounted) return;
          controller.setReadOnly(readOnly);
        });
      }
    }

    final Widget sidebar = PageSidebar(
      document: widget.document,
      pages: widget.pages,
      activePageId: activePage?.id,
      onSelectPage: (String pageId) {
        _selectAndReveal(pageId);
        if (_isNarrow && _sidebarOpen) {
          setState(() => _sidebarOpen = false);
        }
      },
      onAddPage: (BuildContext anchor, PageAnchor defaultAnchor) =>
          _openAddPage(
            anchor,
            defaultAnchor: defaultAnchor,
            anchorPage: _effectiveActivePage(),
          ),
      onOpenPageMenu: _openPageMenu,
    );

    return Focus(
      focusNode: _workspaceFocus,
      canRequestFocus: widget.isFullscreenMode,
      skipTraversal: true,
      onKeyEvent: _handleWorkspaceKey,
      child: Column(
        children: <Widget>[
          FullscreenTopBarSlot(
            key: const ValueKey<String>('fullscreen-toolbar-slot'),
            visible: !widget.isFullscreenMode,
            child: Listener(
              onPointerDown: (event) {
                _toolAnchorX = event.localPosition.dx;
              },
              child: EditorToolbar(
                readOnly: readOnly,
                sidebarOpen: _sidebarOpen,
                onToggleSidebar: _toggleSidebar,
                searchOpen: widget.searchOpen,
                onSearch: _toggleSearch,
                showSearch:
                    MediaQuery.sizeOf(context).width >=
                    AppLayout.breakpointMedium,
                toolbarItems: toolbarItems,
                activeTool: activeState?.tool,
                onToolSelected: (EditorTool tool) {
                  _handleSelectTool(
                    tool,
                    activeState ?? const EditorState(),
                    activeController,
                  );
                },
                onToolLongPress: (tool) => _handleSelectTool(
                  tool,
                  activeState ?? const EditorState(),
                  activeController,

                  openOptions: true,
                ),
                onToolUnavailable: (EditorToolbarItemDef def) {
                  showAppSnack(
                    context,
                    (isEnglish
                        ? '${def.label} will be available in a future release.'
                        : '${def.label} aracı sonraki adımda kullanıma açılacak.'),
                  );
                },
                onToolOptions: (EditorToolbarItemDef def, BuildContext anchor) {
                  _openToolOptions(def, anchor, activePage, activeController);
                },
                onAddPage: () => _openAddPage(
                  _addPageKey.currentContext,
                  defaultAnchor: activePage == null
                      ? PageAnchor.append
                      : PageAnchor.after,
                  anchorPage: activePage,
                ),
                onMore: activePage == null
                    ? null
                    : () async {
                        // Sayfa menüsü açıkken sayfa göstergesi menüdeki "1 / 1"
                        // satırıyla çakışmasın diye gizlenir.
                        setState(() => _pageMenuOpen = true);
                        await _openPageMenu(
                          activePage,
                          activeIndex < 0 ? 0 : activeIndex,
                          _moreKey.currentContext!,
                        );
                        if (mounted) setState(() => _pageMenuOpen = false);
                      },
                onShare: _openShareExport,
                showShare: MediaQuery.sizeOf(context).width >= 600,
                addPageKey: _addPageKey,
                moreKey: _moreKey,
                shareKey: _shareKey,
                onToggleFullscreen: widget.onToggleFullscreen,
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                _isNarrow = constraints.maxWidth < 760;
                final Widget canvasArea = _buildCanvasArea(
                  context,
                  constraints,
                  activePage: activePage,
                  activeState: activeState,
                  activeController: activeController,
                  templates: templates,
                  paperColor: paperColor,
                  lineColor: lineColor,
                  readOnly: readOnly,
                );
                Widget buildSearchPanel() => SearchPanel(
                  documentId: widget.document.id,
                  onClose: () => _closeSearch(),
                  onSelectResult: _handleSearchResult,
                  onSearchChanged: _handleSearchChanged,
                );
                final bool searchOpen = widget.searchOpen;
                final double searchWidth = math.min(
                  AppLayout.editorSearchPanelWidth,
                  math.max(280.0, constraints.maxWidth - 48),
                );
                final double sidebarWidth = math.min(
                  AppLayout.editorSidebarWidth,
                  math.max(220.0, constraints.maxWidth - 48),
                );
                if (!_isNarrow) {
                  if (searchOpen) {
                    return Row(
                      children: <Widget>[
                        SizedBox(width: searchWidth, child: buildSearchPanel()),
                        Container(width: 1, color: p.border),
                        Expanded(child: canvasArea),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SidebarPushPanel(
                        key: const ValueKey<String>('sidebar-push-panel'),
                        open: _sidebarOpen,
                        width: sidebarWidth,
                        dividerColor: p.border,
                        builder: (BuildContext context) => sidebar,
                      ),
                      Expanded(child: canvasArea),
                    ],
                  );
                }
                if (!searchOpen && !_sidebarOpen) return canvasArea;
                final Widget panel = searchOpen ? buildSearchPanel() : sidebar;
                final double panelWidth = searchOpen
                    ? searchWidth
                    : sidebarWidth;
                return Stack(
                  children: <Widget>[
                    Positioned.fill(child: canvasArea),
                    Positioned.fill(
                      child: ModalBarrier(
                        color: p.scrim.withValues(alpha: 0.32),
                        dismissible: true,
                        semanticsLabel: searchOpen
                            ? uiText('Arama panelini kapat')
                            : uiText('Sayfa panelini kapat'),
                        onDismiss: () {
                          if (searchOpen) {
                            _closeSearch();
                          } else {
                            setState(() => _sidebarOpen = false);
                          }
                        },
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: panelWidth,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          boxShadow: <BoxShadow>[
                            ...AppShadows.drawer,
                            if (context.isDark) ...AppShadows.darkPop,
                          ],
                        ),
                        child: panel,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  bool _showPaletteBar(EditorTool tool) {
    // Kalem, vurgulayıcı ve silgi ayarları üst çubuktan açılır.
    // alttaki yüzen palet yalnız lazer Nokta/Çizgi seçimi için kalır.
    return tool == EditorTool.laser;
  }

  Widget _buildCanvasArea(
    BuildContext context,
    BoxConstraints constraints, {
    required PageRow? activePage,
    required EditorState? activeState,
    required EditorController? activeController,
    required List<TemplateRow> templates,
    required Color paperColor,
    required Color lineColor,
    required bool readOnly,
  }) {
    final AppPalette p = context.palette;
    _lastCanvasConstraints = constraints;
    _ergonomics.setViewportSize(constraints.biggest);
    _ergonomics.onUndoRequested = () {
      _undoPulse.value++;
      final EditorController? controller = activeController;
      if (controller != null) unawaited(controller.undo());
    };
    final int activeIndex = activePage == null
        ? -1
        : widget.pages.indexWhere((PageRow p0) => p0.id == activePage.id);
    if (widget.pages.isEmpty || activePage == null) {
      return ColoredBox(
        color: context.palette.canvas,
        child: Center(
          child: AppEmptyState(
            icon: legacy.AppIcons.pageAdd,
            title: uiText('Bu defterde henüz sayfa yok'),
            message: uiText('İlk sayfayı ekleyerek yazmaya başla.'),
            actionLabel: readOnly ? null : uiText('Sayfa ekle'),
            onAction: readOnly
                ? null
                : () => _openAddPage(
                    _addPageKey.currentContext,
                    defaultAnchor: PageAnchor.append,
                    anchorPage: null,
                  ),
          ),
        ),
      );
    }

    final bool horizontal = widget.document.scrollDirection == 'horizontal';

    Widget buildPage(BuildContext context, int index) {
      final page = widget.pages[index];
      return Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(
            right: horizontal ? AppSpacing.xl : 0,
            bottom: horizontal ? 0 : _pageGap,
          ),
          child: EditorPageCanvas(
            key: _keyForPage(page.id),
            page: page,
            paperStyle: _paperStyleFor(page, templates),
            paperColor: paperColor,
            lineColor: lineColor,
            pageWidth: _pageWidthFor(
              context,
              constraints,
              page,
              horizontal: horizontal,
            ),
            onSelectPage: widget.onSelectPage,
            onOpenPdfLink: (PdfLinkInfo link) => _openPdfLink(link, page),
            onCanvasInteraction: _hideRulerBar,
            searchHighlightIds: _searchHighlight?.pageId == page.id
                ? _searchHighlight!.objectIds
                : const <String>{},
            transformMode: _ergonomics.isCanvasTransformMode,
          ),
        ),
      );
    }

    // Dönüşümden önce kaydırma alanı, görünen tüm kâğıdı ve
    // kalem hedeflerini kapsamalı. Ek dolgu kaydırma sınırını korur.
    final visible = MatrixUtils.transformRect(
      _ergonomics.transform.inverseMatrix,
      Offset.zero & constraints.biggest,
    );
    final extra = math.max(
      0.0,
      horizontal
          ? visible.right - constraints.maxWidth
          : visible.bottom - constraints.maxHeight,
    );
    final pdfViewport =
        _verticalPdf &&
        _ergonomics.transform.rotation.abs() < 0.001 &&
        _ergonomics.transform.translation.dy.abs() < 0.001;
    final Widget scroll = ListView.builder(
      itemCount: widget.pages.length,
      itemBuilder: buildPage,
      scrollCacheExtent: const ScrollCacheExtent.pixels(800),
      itemExtentBuilder: (index, _) => index < widget.pages.length
          ? _pageExtent(widget.pages[index], constraints, horizontal)
          : null,
      addAutomaticKeepAlives: false,
      key: ValueKey<String>('canvas-scroll-${widget.document.scrollDirection}'),
      controller: _scrollController,
      // Yazım Modu'nda kullanıcı kaydırması tamamen kilitlidir. Kağıt/Zoom
      // Modu'nda sayfa kaydırma açıktır; iki parmaklı dönüşüm hareketi
      // sırasında kaydırma görünümü devre dışı kalır.
      physics: (_ergonomics.isCanvasTransformMode && !_ergonomics.isPinching)
          ? null
          : const NeverScrollableScrollPhysics(),
      scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
      padding: horizontal
          ? EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl + extra,
              AppSpacing.giant,
            )
          : EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.huge,
              AppSpacing.sm,
              pdfViewport ? AppSpacing.sm : AppSpacing.giant * 2 + extra,
            ),
    );

    final Widget transformedCanvas = Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onCanvasPointerDown,
      onPointerMove: _onCanvasPointerMove,
      onPointerUp: _onCanvasPointerEnd,
      onPointerCancel: _onCanvasPointerEnd,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              width: constraints.maxWidth + (horizontal ? extra : 0),
              height: pdfViewport
                  ? constraints.maxHeight / _ergonomics.transform.scale
                  : constraints.maxHeight + (horizontal ? 0 : extra),
              child: Transform(
                key: const ValueKey<String>('canvas-view-transform'),
                transform: _ergonomics.transform.matrix,
                alignment: Alignment.topLeft,
                child: scroll,
              ),
            ),
          ],
        ),
      ),
    );

    final bool rulerActive =
        activeState != null &&
        activeController != null &&
        activeState.tool == EditorTool.ruler &&
        !readOnly;
    final bool shapeActive =
        activeState != null &&
        activeState.tool == EditorTool.shape &&
        !readOnly;
    final bool stickyActive =
        activeState != null &&
        activeState.tool == EditorTool.sticky &&
        !readOnly;
    final bool paletteActive =
        activeState != null && _showPaletteBar(activeState.tool) && !readOnly;
    final bool hasSelectedText =
        activeState != null &&
        activeState.objects.any(
          (PageObjectRow o) =>
              o.kind == 'text' && activeState.selectedIds.contains(o.id),
        );
    final bool textPaletteActive =
        activeState != null &&
        !readOnly &&
        (activeState.tool == EditorTool.text ||
            activeState.editingTextId != null ||
            (activeState.tool == EditorTool.lasso && hasSelectedText));
    final PageObjectRow? singleSelected =
        activeState != null && activeState.selectedIds.length == 1
        ? activeState.objects
              .where((PageObjectRow o) => o.id == activeState.selectedIds.first)
              .firstOrNull
        : null;

    // Yan kapsüller sabit kalır. Orta grup dar tuvalde alt satıra geçer.
    final bool compactControls = constraints.maxWidth < 700;
    final bool showSizeControls =
        !_pageMenuOpen && !(activeState?.hasSelection ?? false);
    final bool showPaste =
        activeState != null &&
        activeController != null &&
        activeState.hasClipboard &&
        !activeState.hasSelection &&
        !readOnly;
    final SearchCanvasHighlight? searchHighlight = _searchHighlight;
    final bool showSearchMatchChip =
        searchHighlight != null &&
        searchHighlight.pageId == activePage.id &&
        !searchHighlight.highlightsObjects;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _handleCanvasSurfacePointerDown,
      child: ColoredBox(
        color: context.palette.canvas,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: <Widget>[
            Positioned.fill(child: transformedCanvas),
            if (rulerActive && !widget.isFullscreenMode)
              Positioned.fill(
                child: RulerOverlay(
                  angleDegrees: activeState.rulerAngle,
                  verticalOffset: activeState.rulerOffset,
                  unitLabel: _rulerUnit,
                  barVisible: _rulerBarVisible,
                  onToggleBar: () =>
                      setState(() => _rulerBarVisible = !_rulerBarVisible),
                  onAngleChanged: (double angle) =>
                      activeController.setRulerAngle(angle, persist: false),
                  onAngleChangeEnd: (double angle) =>
                      activeController.setRulerAngle(angle),
                  onInteractionStart: _noteRulerInteraction,
                  onRotate: () => activeController.rotateRuler(),
                  onMove: activeController.moveRuler,
                  onHide: () {
                    setState(() => _rulerBarVisible = false);
                    activeController.setTool(EditorTool.lasso);
                  },
                  onOptions: () => setState(() {
                    _rulerUnit = _rulerUnit == 'cm' ? uiText('inç') : 'cm';
                  }),
                ),
              ),
            if (activeState != null &&
                activeController != null &&
                !readOnly &&
                !widget.isFullscreenMode)
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: AppUndoRedoPill(
                  onUndo: () => activeController.undo(),
                  onRedo: () => activeController.redo(),
                  canUndo: activeState.canUndo,
                  canRedo: activeState.canRedo,
                  koreIcons: true,
                  undoPulse: _undoPulse,
                ),
              ),
            if (!widget.isFullscreenMode)
              Positioned(
                top: AppSpacing.sm,
                right: AppSpacing.sm,
                child: ZoomControls(
                  scale: _ergonomics.transform.scale,
                  onZoomIn: () => _zoomBy(1.25),
                  onZoomOut: () => _zoomBy(0.8),
                  onFit: () => _fitPage(activePage, constraints, horizontal),
                  onReset: _resetZoom,
                ),
              ),
            if (!widget.isFullscreenMode &&
                (showSizeControls || showSearchMatchChip))
              Positioned(
                top: compactControls || !showSizeControls
                    ? AppSpacing.giant
                    : AppSpacing.sm,
                left: AppSpacing.sm,
                right: AppSpacing.sm,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (showSizeControls)
                      Padding(
                        padding: EdgeInsets.only(
                          left: compactControls && showPaste ? 112 : 0,
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xxs,
                          children: <Widget>[
                            if (_ergonomics.badgeText != null)
                              IgnorePointer(
                                child: _CanvasModeBadge(
                                  text: _ergonomics.badgeText!,
                                  transformMode:
                                      _ergonomics.isCanvasTransformMode,
                                ),
                              ),
                            A4ActualSizeButton(
                              key: const ValueKey<String>(
                                'a4-actual-size-button',
                              ),
                              active: _a4Controller.isAnimating,
                              onPressed: () => _applyA4ActualSize(activePage),
                            ),
                          ],
                        ),
                      ),
                    if (showSearchMatchChip) ...<Widget>[
                      if (showSizeControls)
                        const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AppLayout.editorObjectMenuMaxWidth,
                          ),
                          child: Semantics(
                            key: const ValueKey<String>('search-match-chip'),
                            liveRegion: true,
                            container: true,
                            label:
                                '${(isEnglish ? 'Search result: ${searchHighlight.sourceLabel}, ' : 'Arama sonucu: ${searchHighlight.sourceLabel}, ')}'
                                '${(isEnglish ? 'Page ${searchHighlight.pageNumber}: ' : 'Sayfa ${searchHighlight.pageNumber}: ')}'
                                '${searchHighlight.shortExcerpt}',
                            child: ExcludeSemantics(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: p.surfaceRaised,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                  border: Border.all(color: p.accent),
                                  boxShadow: context.popShadow,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    legacy.AppIcon(
                                      legacy.AppIcons.search,
                                      size: 16,
                                      color: p.accent,
                                    ),
                                    const SizedBox(width: AppSpacing.xxs),
                                    Flexible(
                                      child: Text(
                                        '${searchHighlight.sourceLabel} · '
                                        '${(isEnglish ? 'Page ${searchHighlight.pageNumber}: ' : 'Sayfa ${searchHighlight.pageNumber}: ')}'
                                        '${searchHighlight.shortExcerpt}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.xs.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: p.text,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (activeState != null &&
                activeController != null &&
                activeState.hasSelection &&
                !readOnly &&
                !widget.isFullscreenMode)
              Positioned(
                top: constraints.maxWidth < 700
                    ? AppSpacing.giant
                    : AppSpacing.sm,
                left: AppSpacing.sm,
                right: AppSpacing.sm,
                child: Center(
                  child: ObjectMenuBar(
                    selectedCount: activeState.selectedIds.length,
                    hasClipboard: activeState.hasClipboard,
                    onCut: () => activeController.cutSelection(),
                    onCopy: () => activeController.copySelection(),
                    onPaste: () => activeController.pasteClipboard(),
                    onDuplicate: () => activeController.duplicateSelection(),
                    onDelete: () => activeController.deleteSelection(),
                    onBringForward: () =>
                        activeController.arrangeSelection(ZOrderMove.forward),
                    onSendBackward: () =>
                        activeController.arrangeSelection(ZOrderMove.backward),
                    onBringToFront: () =>
                        activeController.arrangeSelection(ZOrderMove.front),
                    onSendToBack: () =>
                        activeController.arrangeSelection(ZOrderMove.back),
                    onEnlarge: () => activeController.resizeSelection(1.12),
                    onShrink: () => activeController.resizeSelection(1 / 1.12),
                    onRotateCw: () => activeController.rotateSelection(90),
                    onRotateCcw: () => activeController.rotateSelection(-90),
                    onRecolor: (int argb) =>
                        activeController.recolorSelection(argb),
                    onClear: activeController.clearSelection,
                    canEditText:
                        singleSelected != null &&
                        (singleSelected.kind == 'text' ||
                            singleSelected.kind == 'sticky'),
                    onEditText: singleSelected == null
                        ? null
                        : () =>
                              activeController.beginTextEdit(singleSelected.id),
                    canCropImage:
                        singleSelected != null &&
                        singleSelected.kind == 'image',
                    onCropImage:
                        singleSelected == null || singleSelected.kind != 'image'
                        ? null
                        : () =>
                              _openImageCrop(activeController, singleSelected),
                    canShareImage:
                        singleSelected != null &&
                        singleSelected.kind == 'image',
                    onShareImage:
                        singleSelected == null || singleSelected.kind != 'image'
                        ? null
                        : () => _shareImageObject(singleSelected),
                  ),
                ),
              ),
            if (showPaste && !widget.isFullscreenMode)
              Positioned(
                top: constraints.maxWidth < 700
                    ? AppSpacing.giant
                    : AppSpacing.sm,
                left: constraints.maxWidth < 700
                    ? AppSpacing.sm
                    : AppSpacing.sm + 104,
                child: AppButton(
                  key: const ValueKey<String>('paste-clipboard-action'),
                  label: uiText('Yapıştır'),
                  icon: legacy.AppIcons.paste,
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.sm,
                  onPressed: () => activeController.pasteClipboard(),
                ),
              ),
            if (shapeActive && !widget.isFullscreenMode)
              Positioned(
                right: 76,
                top: 0,
                bottom: 0,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(
                        160,
                        constraints.maxHeight - AppSpacing.xl * 2,
                      ),
                    ),
                    child: ShapePalette(
                      selectedKind: activeState.shapeKind,
                      strokeWidth: activeState.shapeWidth,
                      color: activeState.shapeColor,
                      dashed: activeState.shapeDashed,
                      fill: activeState.shapeFill,
                      recognition: activeState.shapeRecognition,
                      onKindSelected: activeController!.setShapeKind,
                      onWidthSelected: activeController.setShapeWidth,
                      onColorSelected: activeController.setShapeColor,
                      onDashedChanged: activeController.setShapeDashed,
                      onFillChanged: activeController.setShapeFill,
                      onRecognitionChanged:
                          activeController.setShapeRecognition,
                    ),
                  ),
                ),
              ),
            if (stickyActive && !widget.isFullscreenMode)
              Positioned(
                right: 76,
                top: 0,
                bottom: 0,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(
                        160,
                        constraints.maxHeight - AppSpacing.xl * 2,
                      ),
                    ),
                    child: StickyPalette(
                      selectedColorKey: activeState.stickyColorKey,
                      onColorSelected: activeController!.setStickyColor,
                    ),
                  ),
                ),
              ),
            if (textPaletteActive && !widget.isFullscreenMode)
              Positioned(
                left: AppSpacing.sm,
                right: AppSpacing.sm,
                bottom: AppSpacing.md,
                child: Center(
                  child: TextPalette(
                    state: activeState,
                    onSizeChanged: activeController!.setTextSize,
                    onColorChanged: activeController.setTextColor,
                    onBoldChanged: activeController.setTextBold,
                    onItalicChanged: activeController.setTextItalic,
                    onUnderlineChanged: activeController.setTextUnderline,
                    onAlignChanged: activeController.setTextAlign,
                    onHighlightChanged: activeController.setTextHighlightColor,
                    onPinnedChanged: activeController.setTextPinned,
                  ),
                ),
              ),
            if (paletteActive && !widget.isFullscreenMode)
              Positioned(
                left: AppSpacing.sm,
                right: AppSpacing.sm,
                bottom: AppSpacing.md,
                child: Center(
                  child: EditorPaletteBar(
                    state: activeState,
                    onPenColorChanged: activeController!.setPenColor,
                    onPenWidthChanged: activeController.setPenWidth,
                    onPenPatternChanged: activeController.setPenPattern,
                    onHighlighterColorChanged:
                        activeController.setHighlighterColor,
                    onHighlighterWidthChanged:
                        activeController.setHighlighterWidth,
                    onEraserModeChanged: activeController.setEraserMode,
                    onEraserFilterChanged: activeController.setEraserFilter,
                    onLaserModeChanged: activeController.setLaserMode,
                  ),
                ),
              ),
            if (activeState != null &&
                !_pageMenuOpen &&
                !widget.isFullscreenMode)
              Positioned(
                left: AppSpacing.md,
                bottom: AppSpacing.md,
                child: _PageIndicator(
                  current: activeIndex < 0 ? 1 : activeIndex + 1,
                  total: widget.pages.length,
                ),
              ),
            if (widget.isFullscreenMode)
              Positioned(
                top: AppSpacing.sm,
                right: AppSpacing.sm,
                child: FullscreenExitButton(
                  onPressed: widget.onToggleFullscreen ?? () {},
                ),
              ),
            if (activeState != null &&
                activeController != null &&
                !readOnly &&
                !widget.isFullscreenMode &&
                _railCard != RailCard.none &&
                _railCardForTool(activeState.tool) == _railCard)
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, space) {
                    final width = math.min(
                      RailMetrics.cardWidth,
                      math.max(0.0, space.maxWidth - 16),
                    );
                    final left =
                        ((_toolAnchorX ?? (space.maxWidth / 2)) - width / 2)
                            .clamp(
                              8.0,
                              math.max(8.0, space.maxWidth - width - 8),
                            )
                            .toDouble();
                    void close() => setState(() => _railCard = RailCard.none);
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: close,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          left: left,
                          child: ToolOptionsPanel(
                            key: const ValueKey<String>(
                              'toolbar-options-panel',
                            ),
                            state: activeState,
                            card: _railCard,
                            eraserView: _eraserView,
                            cardWidth: width,
                            maxCardHeight: math.max(0, space.maxHeight - 16),
                            actions: _railActions(
                              activeState,
                              activeController,
                            ),
                            onClose: close,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            if (activeState != null && activeController != null && !readOnly)
              Positioned.fill(
                key: ValueKey<String>('quick-wheel-slot-${activePage.id}'),
                child: RadialQuickWheelLayer(
                  key: ValueKey<String>('quick-wheel-layer-${activePage.id}'),
                  state: activeState,
                  controller: activeController,
                  undoPulse: _undoPulse,
                ),
              ),
          ],
        ),
      ),
    );
  }

  double _pageWidthFor(
    BuildContext context,
    BoxConstraints constraints,
    PageRow page, {
    required bool horizontal,
  }) {
    final bool odd = (page.rotation ~/ 90) % 2 == 1;
    final double heightFactor = odd
        ? page.width / page.height
        : page.height / page.width;
    if (horizontal) {
      final double reserve = AppSpacing.lg + AppSpacing.giant + AppSpacing.md;
      final double availableHeight = math.max(
        200.0,
        constraints.maxHeight - reserve,
      );
      final double byHeight = availableHeight / heightFactor;
      return math.min(AppLayout.editorPageMaxWidth, math.max(220.0, byHeight));
    }
    final double availableWidth = math.max(
      160.0,
      constraints.maxWidth - AppSpacing.xl * 2,
    );
    return math.min(AppLayout.editorPageMaxWidth, availableWidth);
  }
}

/// Tuvalin üst-ortasında görünen sade mod durumu rozeti.
class _CanvasModeBadge extends StatelessWidget {
  const _CanvasModeBadge({required this.text, required this.transformMode});

  final String text;
  final bool transformMode;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      container: true,
      liveRegion: true,
      label: text,
      child: ExcludeSemantics(
        child: Container(
          key: const ValueKey<String>('canvas-mode-badge'),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: p.surfaceRaised,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: transformMode ? p.accent : p.border),
            boxShadow: context.cardShadow,
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.xs.copyWith(
              color: p.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sol altta yüzen sayfa göstergesi (ör. "1 / 2").
class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      container: true,
      liveRegion: true,
      label: (isEnglish ? 'Page $current / $total' : 'Sayfa $current / $total'),
      child: Container(
        key: const ValueKey<String>('page-indicator'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: p.border),
          boxShadow: context.cardShadow,
        ),
        child: Text(
          '$current / $total',
          style: AppTypography.sm.copyWith(
            color: p.textMuted,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}
