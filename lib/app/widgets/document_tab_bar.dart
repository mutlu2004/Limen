import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../data/models/library_models.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../../design_system/app_icons.dart' as legacy;
import '../../design_system/icons/app_icons.dart';

/// Üst belge sekme çubuğu: kitaplık bağlamı (açık zemin) veya editör (lacivert).
class DocumentTabBar extends StatelessWidget {
  const DocumentTabBar({
    super.key,
    required this.tabs,
    required this.onHome,
    required this.onSelect,
    required this.onClose,
    required this.onNewTab,
    this.onDocumentMenu,
    this.activeDocumentId,
    this.libraryContext = false,
  });

  final List<OpenTabView> tabs;
  final VoidCallback onHome;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onClose;
  final VoidCallback onNewTab;
  final void Function(String documentId, BuildContext anchor)? onDocumentMenu;
  final String? activeDocumentId;
  final bool libraryContext;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color bg = libraryContext ? p.bg : p.chromeStrong;
    final Color fg = libraryContext ? p.text : p.chromeText;
    final Color muted = libraryContext ? p.textMuted : p.chromeMuted;

    return Container(
      key: const ValueKey<String>('document-tab-bar'),
      height: AppLayout.tabBarHeight,
      decoration: BoxDecoration(
        color: bg,
        border: libraryContext
            ? Border(bottom: BorderSide(color: p.border))
            : null,
      ),
      child: Row(
        children: <Widget>[
          const SizedBox(width: AppSpacing.xxs),
          AppIconButton(
            appIcon: AppIconId.home,
            tooltip: libraryContext
                ? uiText('Kitaplık')
                : uiText('Kitaplığa dön'),
            tone: libraryContext ? AppIconTone.neutral : AppIconTone.chrome,
            selected: libraryContext,
            onPressed: onHome,
          ),
          if (tabs.isNotEmpty) const SizedBox(width: AppSpacing.xxs),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  for (final OpenTabView tab in tabs)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xxs),
                      child: _TabChip(
                        tab: tab,
                        selected: activeDocumentId != null
                            ? tab.documentId == activeDocumentId
                            : false,
                        libraryContext: libraryContext,
                        foreground: fg,
                        muted: muted,
                        onSelect: () => onSelect(tab.documentId),
                        onClose: () => onClose(tab.documentId),
                        onMenu: onDocumentMenu == null
                            ? null
                            : (BuildContext anchor) =>
                                  onDocumentMenu!(tab.documentId, anchor),
                      ),
                    ),
                ],
              ),
            ),
          ),
          AppIconButton(
            icon: libraryContext ? legacy.AppIcons.plus : null,
            appIcon: libraryContext ? null : AppIconId.newTab,
            tooltip: uiText('Yeni sekme'),
            tone: libraryContext ? AppIconTone.neutral : AppIconTone.chrome,
            onPressed: onNewTab,
          ),
          const SizedBox(width: AppSpacing.xxs),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.tab,
    required this.selected,
    required this.libraryContext,
    required this.foreground,
    required this.muted,
    required this.onSelect,
    required this.onClose,
    this.onMenu,
  });

  final OpenTabView tab;
  final bool selected;
  final bool libraryContext;
  final Color foreground;
  final Color muted;
  final VoidCallback onSelect;
  final VoidCallback onClose;
  final ValueChanged<BuildContext>? onMenu;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool mergedTab = selected && !libraryContext;
    final Color background = selected
        ? (libraryContext ? p.surface : p.chrome)
        : Colors.transparent;
    final Color textColor = selected || libraryContext ? foreground : muted;
    final double tabHeight = libraryContext ? 38 : AppLayout.tabBarHeight;

    return Semantics(
      button: true,
      selected: selected,
      label: tab.title,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: mergedTab
              ? const BorderRadius.vertical(top: Radius.circular(12))
              : BorderRadius.circular(AppRadii.md),
          side: libraryContext ? BorderSide(color: p.border) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: tabHeight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              InkWell(
                onTap: onSelect,
                focusColor: p.focus.withValues(alpha: 0.24),
                hoverColor: p.text.withValues(alpha: 0.06),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 180,
                    minHeight: tabHeight,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        tab.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sm.copyWith(
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (onMenu != null && selected)
                Builder(
                  builder: (BuildContext anchorContext) {
                    return Tooltip(
                      message: uiText('Belge menüsü'),
                      child: Semantics(
                        button: true,
                        label: (isEnglish
                            ? 'Document menu for ${tab.title}'
                            : '${tab.title} belge menüsü'),
                        child: InkWell(
                          onTap: () => onMenu!(anchorContext),
                          focusColor: p.focus.withValues(alpha: 0.24),
                          hoverColor: p.text.withValues(alpha: 0.06),
                          child: SizedBox(
                            width: 28,
                            height: tabHeight,
                            child: libraryContext
                                ? legacy.AppIcon(
                                    legacy.AppIcons.expandMore,
                                    size: 18,
                                    color: muted,
                                  )
                                : Center(
                                    child: AppIcon(
                                      AppIconId.chevronDown,
                                      size: 18,
                                      color: foreground,
                                      active: true,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              Tooltip(
                message: (isEnglish
                    ? 'Close ${tab.title} tab'
                    : '${tab.title} sekmesini kapat'),
                child: Semantics(
                  button: true,
                  label: (isEnglish
                      ? 'Close ${tab.title} tab'
                      : '${tab.title} sekmesini kapat'),
                  child: InkWell(
                    onTap: onClose,
                    focusColor: p.focus.withValues(alpha: 0.24),
                    hoverColor: p.text.withValues(alpha: 0.06),
                    child: SizedBox(
                      width: libraryContext ? 32 : AppLayout.touchTarget,
                      height: tabHeight,
                      child: libraryContext
                          ? legacy.AppIcon(
                              legacy.AppIcons.close,
                              size: 18,
                              color: muted,
                            )
                          : Center(
                              child: AppIcon(
                                AppIconId.closeTab,
                                size: 18,
                                color: selected ? foreground : muted,
                                active: selected,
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
