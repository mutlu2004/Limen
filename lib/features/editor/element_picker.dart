import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../app/widgets/app_popover.dart';
import '../../data/models/element_catalog.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'object_painters.dart';
import '../../design_system/app_icons.dart' as legacy;
import '../../design_system/icons/app_icons.dart';

/// S27 — Çıkartmalar / GIF'ler sekmeli, 5 kategori çipli, paket başlıklı ve
/// 3 sütunlu çıkartma seçici popover'ı.
Future<void> showElementPickerPopover(
  BuildContext context, {
  required BuildContext anchorContext,
  required ValueChanged<ElementRef> onElementSelected,
}) {
  return showAppPopover(
    context,
    anchorContext: anchorContext,
    width: AppLayout.editorElementPickerWidth,
    alignEnd: false,
    direction: AppPopoverDirection.belowAnchor,
    showArrow: true,
    barrierLabel: uiText('Çıkartma seçiciyi kapat'),
    builder: (BuildContext popContext, VoidCallback dismiss) {
      return AppPopoverSurface(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.md,
        ),
        child: _ElementPickerContent(
          onElementSelected: (ElementRef ref) {
            dismiss();
            onElementSelected(ref);
          },
        ),
      );
    },
  );
}

class _ElementPickerContent extends StatefulWidget {
  const _ElementPickerContent({required this.onElementSelected});

  final ValueChanged<ElementRef> onElementSelected;

  @override
  State<_ElementPickerContent> createState() => _ElementPickerContentState();
}

class _ElementPickerContentState extends State<_ElementPickerContent> {
  ElementTab _tab = ElementTab.stickers;
  String _category = 'tumu';

  AppIconId? _categoryAppIcon(String key) {
    switch (key) {
      case 'dostlar':
        return AppIconId.sticker;
      case 'notlar':
        return AppIconId.stickyNote;
      case 'tumu':
      case 'simgeler':
      case 'doga':
        return null;
      default:
        return AppIconId.shapes;
    }
  }

  IconData _categoryIcon(String key) {
    switch (key) {
      case 'tumu':
        return legacy.AppIcons.schedule;
      case 'simgeler':
        return legacy.AppIcons.star;
      case 'doga':
        return legacy.AppIcons.cloud;
      default:
        return legacy.AppIcons.shapes;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<ElementRef> items = ElementCatalog.list(
      _tab,
      category: _category,
    );
    // Paket başlığına göre grupla (katalog sırası korunur).
    final List<({ElementRef head, List<ElementRef> items})> groups =
        <({ElementRef head, List<ElementRef> items})>[];
    for (final ElementRef ref in items) {
      if (groups.isNotEmpty && groups.last.head.packKey == ref.packKey) {
        groups.last.items.add(ref);
      } else {
        groups.add((head: ref, items: <ElementRef>[ref]));
      }
    }

    return Column(
      key: const ValueKey<String>('element-picker'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppSegmentedControl<ElementTab>(
          semanticLabel: uiText('Çıkartma sekmesi'),
          segments: <AppSegment<ElementTab>>[
            AppSegment<ElementTab>(
              value: ElementTab.stickers,
              label: uiText('Çıkartmalar'),
            ),
            AppSegment<ElementTab>(
              value: ElementTab.gifs,
              label: uiText('GIF\'ler'),
            ),
          ],
          selected: _tab,
          onChanged: (ElementTab tab) => setState(() => _tab = tab),
        ),
        const SizedBox(height: AppSpacing.xs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (final ElementCategory category in kElementCategories)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: _CategoryChip(
                    key: ValueKey<String>('element-category-${category.key}'),
                    appIcon: _categoryAppIcon(category.key),
                    icon: _categoryAppIcon(category.key) == null
                        ? _categoryIcon(category.key)
                        : null,
                    label: category.label,
                    selected: _category == category.key,
                    onTap: () => setState(() => _category = category.key),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: AppSpacing.lg, color: Color(0x00000000)),
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Text(
              uiText('Bu kategoride öğe yok.'),
              textAlign: TextAlign.center,
              style: AppTypography.sm.copyWith(color: p.textMuted),
            ),
          )
        else
          for (final ({ElementRef head, List<ElementRef> items}) group
              in groups) ...<Widget>[
            Text(
              group.head.packName,
              style: AppTypography.sm.copyWith(
                color: p.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              group.head.packSubtitle,
              style: AppTypography.xs.copyWith(color: p.textMuted),
            ),
            const SizedBox(height: AppSpacing.xs),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                const int columns = 3;
                const double spacing = AppSpacing.xs;
                final double tileWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: <Widget>[
                    for (final ElementRef ref in group.items)
                      _ElementTile(
                        key: ValueKey<String>('element-tile-${ref.elementKey}'),
                        element: ref,
                        width: tileWidth,
                        onTap: () => widget.onElementSelected(ref),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    super.key,
    this.appIcon,
    this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  }) : assert(appIcon != null || icon != null);

  final AppIconId? appIcon;
  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish ? '$label category' : '$label kategorisi'),
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: Container(
            width: 44,
            height: 40,
            decoration: BoxDecoration(
              color: selected ? p.accentSoft : p.surface,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(
                color: selected ? p.accent : p.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: appIcon != null
                ? AppIcon(
                    appIcon!,
                    size: 20,
                    color: selected ? p.accent : p.textMuted,
                    active: selected,
                  )
                : legacy.AppIcon(
                    icon,
                    size: 22,
                    color: selected ? p.accent : p.textMuted,
                  ),
          ),
        ),
      ),
    );
  }
}

class _ElementTile extends StatelessWidget {
  const _ElementTile({
    super.key,
    required this.element,
    required this.width,
    required this.onTap,
  });

  final ElementRef element;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      label: (isEnglish
          ? '${element.name} sticker'
          : '${element.name} çıkartması'),
      child: Tooltip(
        message: element.name,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.md),
          focusColor: p.focus.withValues(alpha: 0.20),
          hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
          child: Container(
            width: width,
            height: 86,
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: p.border),
            ),
            child: CustomPaint(
              painter: _ElementPreviewPainter(elementKey: element.elementKey),
              size: Size(width - 16, 86 - 16),
            ),
          ),
        ),
      ),
    );
  }
}

class _ElementPreviewPainter extends CustomPainter {
  const _ElementPreviewPainter({required this.elementKey});
  final String elementKey;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = size.shortestSide;
    final Rect rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    paintElementArt(canvas, rect, elementKey);
  }

  @override
  bool shouldRepaint(covariant _ElementPreviewPainter oldDelegate) =>
      oldDelegate.elementKey != elementKey;
}
