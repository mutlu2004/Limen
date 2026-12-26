import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../data/models/object_content.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/app_icons.dart';

/// S27 — Sağ kenarda dikey yapışkan not paleti: 9 renk + genişletme oku.
class StickyPalette extends StatefulWidget {
  const StickyPalette({
    super.key,
    required this.selectedColorKey,
    required this.onColorSelected,
  });

  final String selectedColorKey;
  final ValueChanged<String> onColorSelected;

  @override
  State<StickyPalette> createState() => _StickyPaletteState();
}

class _StickyPaletteState extends State<StickyPalette> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      container: true,
      label: uiText('Yapışkan not paleti'),
      child: Container(
        key: const ValueKey<String>('sticky-palette'),
        width: _expanded
            ? AppLayout.editorStickyPaletteExpandedWidth
            : AppLayout.editorStickyPaletteWidth,
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.xs,
          horizontal: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(color: p.border),
          boxShadow: context.popShadow,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final StickyColorOption option in kStickyColorOptions)
                _StickySwatchRow(
                  key: ValueKey<String>('sticky-color-${option.key}'),
                  option: option,
                  selected: widget.selectedColorKey == option.key,
                  expanded: _expanded,
                  onTap: () => widget.onColorSelected(option.key),
                ),
              const SizedBox(height: AppSpacing.xxs),
              Center(
                child: Semantics(
                  button: true,
                  expanded: _expanded,
                  label: _expanded
                      ? uiText('Yapışkan renklerini daralt')
                      : uiText('Yapışkan renklerini genişlet'),
                  child: Tooltip(
                    message: _expanded
                        ? uiText('Yapışkan renklerini daralt')
                        : uiText('Yapışkan renklerini genişlet'),
                    child: InkWell(
                      key: const ValueKey<String>('sticky-palette-expand'),
                      onTap: () => setState(() => _expanded = !_expanded),
                      customBorder: const CircleBorder(),
                      focusColor: p.focus.withValues(alpha: 0.20),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: p.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.border),
                        ),
                        child: AppIcon(
                          _expanded ? AppIcons.chevronUp : AppIcons.chevronDown,
                          size: 22,
                          color: p.text,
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

class _StickySwatchRow extends StatelessWidget {
  const _StickySwatchRow({
    super.key,
    required this.option,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  final StickyColorOption option;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color swatch = Color(option.argb);
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish
          ? 'Sticky note color: ${option.name}'
          : 'Yapışkan rengi: ${option.name}'),
      child: Tooltip(
        message: (isEnglish
            ? 'Sticky note color: ${option.name}'
            : 'Yapışkan rengi: ${option.name}'),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          focusColor: p.focus.withValues(alpha: 0.20),
          hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xxs,
                vertical: AppSpacing.xxs,
              ),
              child: Row(
                mainAxisAlignment: expanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: swatch,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      border: Border.all(
                        color: selected ? p.accent : p.border,
                        width: selected ? 2.5 : 1,
                      ),
                      boxShadow: selected
                          ? <BoxShadow>[
                              BoxShadow(
                                color: p.accent.withValues(alpha: 0.28),
                                blurRadius: 0,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: selected
                        ? AppIcon(AppIcons.check, size: 17, color: p.text)
                        : null,
                  ),
                  if (expanded) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        option.name,
                        style: AppTypography.sm.copyWith(
                          color: p.text,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
