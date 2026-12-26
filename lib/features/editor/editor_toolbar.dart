import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../app/widgets/app_popover.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/micro_motion.dart';
import '../../design_system/primitives.dart';
import 'editor_state.dart';
import 'editor_toolbar_items.dart';
import 'fullscreen_controls.dart';
import '../../design_system/app_icons.dart' as legacy;
import '../../design_system/icons/app_icons.dart';

/// S10 — Belge araç çubuğu: tam/yatay sığan araçlar, taşma oku ve salt
/// okunur varyantı.
class EditorToolbar extends StatefulWidget {
  const EditorToolbar({
    super.key,
    required this.sidebarOpen,
    required this.onToggleSidebar,
    required this.searchOpen,
    required this.onSearch,
    this.showSearch = true,
    required this.toolbarItems,
    required this.activeTool,
    required this.onToolSelected,
    this.onToolLongPress,
    required this.onToolUnavailable,
    required this.onToolOptions,
    required this.onAddPage,
    required this.onMore,
    required this.onShare,
    required this.addPageKey,
    required this.moreKey,
    required this.shareKey,
    this.showShare = true,
    this.readOnly = false,
    this.onToggleFullscreen,
  });

  final bool sidebarOpen;
  final VoidCallback onToggleSidebar;
  final bool searchOpen;
  final VoidCallback onSearch;
  final bool showSearch;
  final List<String> toolbarItems;
  final EditorTool? activeTool;
  final ValueChanged<EditorTool> onToolSelected;
  final ValueChanged<EditorTool>? onToolLongPress;
  final ValueChanged<EditorToolbarItemDef> onToolUnavailable;
  final void Function(EditorToolbarItemDef def, BuildContext anchor)
  onToolOptions;
  final VoidCallback? onAddPage;
  final VoidCallback? onMore;
  final VoidCallback? onShare;
  final Key addPageKey;
  final Key moreKey;
  final Key shareKey;
  final bool showShare;
  final bool readOnly;

  /// Tek tık tam ekran (odak modu) geçişi; `null` ise düğme gösterilmez.
  final VoidCallback? onToggleFullscreen;

  @override
  State<EditorToolbar> createState() => _EditorToolbarState();
}

class _EditorToolbarState extends State<EditorToolbar> {
  static const double _gap = 2;

  /// Dar ekranda üst çubuktaki ikon düğmeleri ve taşma oku biraz küçülür;
  /// böylece Tam Ekran düğmesi eklenirken görünür araçlar kaybolmaz.
  bool _compact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < AppLayout.breakpointMedium;

  // 390 px'de üç araç ve beş işlem düğmesi için yer bırak.
  double _buttonSize(BuildContext context) {
    if (!_compact(context)) return AppLayout.touchTarget;
    return (38 + (MediaQuery.sizeOf(context).width - 390) / 5)
        .clamp(38.0, AppLayout.touchTarget)
        .toDouble();
  }

  Widget _chromeIconButton(
    BuildContext context, {
    Key? key,
    required AppIconId appIcon,
    required String tooltip,
    required VoidCallback? onPressed,
    bool selected = false,
  }) {
    final Widget button = AppIconButton(
      editorChrome: true,
      key: key,
      appIcon: appIcon,
      tooltip: tooltip,
      tone: AppIconTone.chrome,
      selected: selected,
      onPressed: onPressed,
    );
    if (!_compact(context)) return button;
    return SizedBox(
      width: _buttonSize(context),
      height: AppLayout.touchTarget,
      child: button,
    );
  }

  double _itemWidth(EditorToolbarItemDef def) => def.hasOptions ? 66 : 44;

  bool _supportsPanel(EditorTool? tool) => switch (tool) {
    EditorTool.pen ||
    EditorTool.pencil ||
    EditorTool.eraser ||
    EditorTool.highlighter ||
    EditorTool.tape ||
    EditorTool.shape => true,
    _ => false,
  };

  Future<void> _openOverflow(
    BuildContext anchor,
    List<EditorToolbarItemDef> hidden,
  ) async {
    EditorToolbarItemDef? chosen;
    bool options = false;
    await showAppPopover(
      context,
      anchorContext: anchor,
      width: 260,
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
              for (final EditorToolbarItemDef def in hidden)
                AppMenuRow(
                  key: ValueKey<String>('toolbar-overflow-${def.key}'),
                  appIcon: def.icon,
                  label: def.label,
                  selected: def.tool != null && def.tool == widget.activeTool,
                  trailingIcon:
                      def.tool != null && def.tool == widget.activeTool
                      ? legacy.AppIcons.check
                      : null,
                  onLongPress:
                      _supportsPanel(def.tool) && widget.onToolLongPress != null
                      ? () {
                          options = true;
                          chosen = def;
                          dismiss();
                        }
                      : null,
                  onTap: () {
                    chosen = def;
                    dismiss();
                  },
                ),
            ],
          ),
        );
      },
    );
    if (!mounted || chosen == null || !anchor.mounted) return;
    if (options) {
      widget.onToolLongPress?.call(chosen!.tool!);
      return;
    }
    _handleDef(chosen!, anchor);
  }

  void _handleDef(EditorToolbarItemDef def, BuildContext anchorContext) {
    if (!def.implemented) {
      widget.onToolUnavailable(def);
      return;
    }
    if (def.hasOptions) {
      widget.onToolOptions(def, anchorContext);
      return;
    }
    if (def.tool != null) {
      widget.onToolSelected(def.tool!);
      return;
    }
    widget.onToolOptions(def, anchorContext);
  }

  Widget _buildToolItem(EditorToolbarItemDef def) {
    return Builder(
      builder: (BuildContext anchorContext) {
        return AppToolButton(
          key: ValueKey<String>('toolbar-item-${def.key}'),
          appIcon: def.icon,
          label: def.label,
          selected: def.tool != null && def.tool == widget.activeTool,
          highlightBackground: false,
          onPressed: () => _handleDef(def, anchorContext),
          onLongPress:
              _supportsPanel(def.tool) && widget.onToolLongPress != null
              ? () => widget.onToolLongPress!(def.tool!)
              : null,
          onMenu: def.hasOptions
              ? () {
                  if (def.implemented) {
                    widget.onToolOptions(def, anchorContext);
                  } else {
                    widget.onToolUnavailable(def);
                  }
                }
              : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (widget.readOnly) return _buildReadOnly(context);
    final bool compact = _compact(context);
    final double buttonSize = _buttonSize(context);
    final List<EditorToolbarItemDef> defs = <EditorToolbarItemDef>[
      for (final String key in widget.toolbarItems)
        if (toolbarItemDef(key) != null) toolbarItemDef(key)!,
    ];

    return Semantics(
      container: true,
      label: uiText('Araç çubuğu'),
      child: Container(
        height: AppLayout.toolbarHeight,
        color: p.chrome,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
        child: Row(
          children: <Widget>[
            _chromeIconButton(
              context,
              appIcon: AppIconId.sidebar,
              tooltip: widget.sidebarOpen
                  ? uiText('Sayfa panelini kapat')
                  : uiText('Sayfa panelini aç'),
              selected: widget.sidebarOpen,
              onPressed: widget.onToggleSidebar,
            ),
            if (widget.showSearch)
              AppIconButton(
                editorChrome: true,
                key: const ValueKey<String>('editor-search-button'),
                appIcon: AppIconId.search,
                tooltip: uiText('Belgede ara'),
                tone: AppIconTone.chrome,
                selected: widget.searchOpen,
                onPressed: widget.onSearch,
              ),
            Container(
              width: 1,
              height: 24,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
              color: p.chromeMuted.withValues(alpha: 0.35),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double available = constraints.maxWidth;
                  double total = 0;
                  for (final EditorToolbarItemDef def in defs) {
                    total += _itemWidth(def) + _gap;
                  }
                  final bool fits = total - _gap <= available;
                  final List<EditorToolbarItemDef> visible =
                      <EditorToolbarItemDef>[];
                  final List<EditorToolbarItemDef> hidden =
                      <EditorToolbarItemDef>[];
                  double lastSlot = 0;
                  if (fits) {
                    visible.addAll(defs);
                  } else {
                    final double budget = available - buttonSize;
                    // Son yuvayı en geniş seçilebilir araç için ayır.
                    final double maxSlot =
                        defs
                            .where((d) => d.tool != null)
                            .any((d) => d.hasOptions)
                        ? 66
                        : 44;
                    double used = 0;
                    bool overflowed = false;
                    for (final EditorToolbarItemDef def in defs) {
                      final double w = _itemWidth(def) + _gap;
                      final double slot = _itemWidth(def) > maxSlot
                          ? _itemWidth(def)
                          : maxSlot;
                      if (!overflowed && used + slot + _gap <= budget) {
                        lastSlot = slot;
                        visible.add(def);
                        used += w;
                      } else {
                        overflowed = true;
                        hidden.add(def);
                      }
                    }
                    // Etkin araç taşmada kalmasın: son görünür yuvayla yer değiştir.
                    final EditorToolbarItemDef? activeDef =
                        widget.activeTool == null
                        ? null
                        : defs
                              .where(
                                (EditorToolbarItemDef d) =>
                                    d.tool == widget.activeTool,
                              )
                              .firstOrNull;
                    if (activeDef != null &&
                        hidden.contains(activeDef) &&
                        visible.isNotEmpty) {
                      final EditorToolbarItemDef swapped = visible.removeLast();
                      hidden.remove(activeDef);
                      hidden.insert(0, swapped);
                      visible.add(activeDef);
                    }
                  }
                  // Seçili araç vurgusu tek bir kapsül olarak ikonlar arasında
                  // 180 ms easeOutCubic ile kayar; ışınlanma olmaz.
                  double rowWidth = 0;
                  double highlightLeft = 0;
                  double highlightWidth = 0;
                  bool hasHighlight = false;
                  for (final EditorToolbarItemDef def in visible) {
                    final double itemWidth = _itemWidth(def);
                    final double slotWidth = lastSlot > 0 && def == visible.last
                        ? lastSlot
                        : itemWidth;
                    if (!hasHighlight &&
                        def.tool != null &&
                        def.tool == widget.activeTool) {
                      highlightLeft = rowWidth + (slotWidth - itemWidth) / 2;
                      highlightWidth = itemWidth;
                      hasHighlight = true;
                    }
                    rowWidth += slotWidth + _gap;
                  }
                  if (!hasHighlight && visible.isNotEmpty) {
                    highlightWidth = _itemWidth(visible.first);
                  }
                  return Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        AnimatedPositioned(
                          key: const ValueKey<String>('toolbar-tool-highlight'),
                          duration: motionDuration(
                            context,
                            AppMotion.railHighlight,
                          ),
                          curve: AppMotion.easeOutCubic,
                          left: highlightLeft,
                          top: 0,
                          bottom: 0,
                          width: highlightWidth,
                          child: IgnorePointer(
                            child: Center(
                              child: AnimatedOpacity(
                                duration: motionDuration(
                                  context,
                                  AppMotion.railSlot,
                                ),
                                curve: AppMotion.easeOutCubic,
                                opacity: hasHighlight ? 1 : 0,
                                child: SizedBox(
                                  height: 40,
                                  width: double.infinity,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: p.activeSurface,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (final EditorToolbarItemDef def
                                in visible) ...<Widget>[
                              if (lastSlot > 0 && def == visible.last)
                                SizedBox(
                                  width: lastSlot,
                                  child: Center(child: _buildToolItem(def)),
                                )
                              else
                                _buildToolItem(def),
                              if (def != visible.last || hidden.isNotEmpty)
                                const SizedBox(width: _gap),
                            ],
                            if (hidden.isNotEmpty)
                              Builder(
                                builder: (BuildContext anchorContext) {
                                  return _chromeIconButton(
                                    context,
                                    appIcon: AppIconId.chevronDown,
                                    tooltip: uiText('Diğer araçlar'),
                                    onPressed: () =>
                                        _openOverflow(anchorContext, hidden),
                                  );
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (!compact)
              Container(
                width: 1,
                height: 24,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
                color: p.chromeMuted.withValues(alpha: 0.35),
              ),
            _chromeIconButton(
              context,
              key: widget.addPageKey,
              appIcon: AppIconId.newPage,
              tooltip: uiText('Sayfa ekle'),
              onPressed: widget.onAddPage,
            ),
            if (widget.showShare)
              AppIconButton(
                editorChrome: true,
                key: widget.shareKey,
                appIcon: AppIconId.share,
                tooltip: uiText('Paylaş ve dışa aktar'),
                tone: AppIconTone.chrome,
                onPressed: widget.onShare,
              ),
            if (widget.onToggleFullscreen != null)
              SizedBox(
                width: compact ? buttonSize : null,
                height: compact ? AppLayout.touchTarget : null,
                child: FullscreenEnterButton(
                  onPressed: widget.onToggleFullscreen!,
                  compact: compact,
                ),
              ),
            _chromeIconButton(
              context,
              key: widget.moreKey,
              appIcon: AppIconId.more,
              tooltip: uiText('Sayfa seçenekleri'),
              onPressed: widget.onMore,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadOnly(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      container: true,
      label: uiText('Salt okunur araç çubuğu'),
      child: Container(
        height: AppLayout.toolbarHeight,
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          border: Border(bottom: BorderSide(color: p.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
        child: Row(
          children: <Widget>[
            AppIconButton(
              editorChrome: true,
              appIcon: AppIconId.sidebar,
              tooltip: widget.sidebarOpen
                  ? uiText('Sayfa panelini kapat')
                  : uiText('Sayfa panelini aç'),
              selected: widget.sidebarOpen,
              onPressed: widget.onToggleSidebar,
            ),
            if (widget.showSearch)
              AppIconButton(
                editorChrome: true,
                key: const ValueKey<String>('editor-search-button'),
                appIcon: AppIconId.search,
                tooltip: uiText('Belgede ara'),
                selected: widget.searchOpen,
                onPressed: widget.onSearch,
              ),
            const SizedBox(width: AppSpacing.xs),
            Container(
              key: const ValueKey<String>('read-only-pill'),
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                border: Border.all(color: p.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  legacy.AppIcon(legacy.AppIcons.lock, size: 18, color: p.text),
                  const SizedBox(width: AppSpacing.xxs),
                  Text(
                    uiText('Salt okunur'),
                    style: AppTypography.sm.copyWith(
                      color: p.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (widget.showShare)
              AppIconButton(
                editorChrome: true,
                key: widget.shareKey,
                appIcon: AppIconId.share,
                tooltip: uiText('Paylaş ve dışa aktar'),
                onPressed: widget.onShare,
              ),
            if (widget.onToggleFullscreen != null)
              FullscreenEnterButton(
                onPressed: widget.onToggleFullscreen!,
                compact: _compact(context),
              ),
            AppIconButton(
              editorChrome: true,
              key: widget.moreKey,
              appIcon: AppIconId.more,
              tooltip: uiText('Sayfa seçenekleri'),
              onPressed: widget.onMore,
            ),
          ],
        ),
      ),
    );
  }
}
