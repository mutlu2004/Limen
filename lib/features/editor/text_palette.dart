import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../data/models/object_content.dart';
import '../../design_system/app_tokens.dart';
import 'editor_state.dart';
import 'ink_palette.dart';
import '../../design_system/app_icons.dart';

/// Metin aracı / seçili metin kutusu için alt biçimlendirme paleti:
/// kalın, italik, altı çizili, boyut, hizalama, renk, vurgu ve sabitleme.
class TextPalette extends StatelessWidget {
  const TextPalette({
    super.key,
    required this.state,
    required this.onSizeChanged,
    required this.onColorChanged,
    required this.onBoldChanged,
    required this.onItalicChanged,
    required this.onUnderlineChanged,
    required this.onAlignChanged,
    required this.onHighlightChanged,
    required this.onPinnedChanged,
  });

  final EditorState state;
  final ValueChanged<double> onSizeChanged;
  final ValueChanged<int> onColorChanged;
  final ValueChanged<bool> onBoldChanged;
  final ValueChanged<bool> onItalicChanged;
  final ValueChanged<bool> onUnderlineChanged;
  final ValueChanged<String> onAlignChanged;
  final ValueChanged<int?> onHighlightChanged;
  final ValueChanged<bool> onPinnedChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final keyboard =
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
        View.of(context).viewInsets.bottom > 0;
    final tools = Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xxs,
      runSpacing: AppSpacing.xxs,
      children: <Widget>[
        _FormatToggle(
          key: const ValueKey<String>('text-toggle-bold'),
          icon: AppIcons.bold,
          tooltip: isEnglish ? 'Bold' : 'Kalın',
          selected: state.textBold,
          onTap: () => onBoldChanged(!state.textBold),
        ),
        _FormatToggle(
          key: const ValueKey<String>('text-toggle-italic'),
          icon: AppIcons.italic,
          tooltip: uiText('İtalik'),
          selected: state.textItalic,
          onTap: () => onItalicChanged(!state.textItalic),
        ),
        _FormatToggle(
          key: const ValueKey<String>('text-toggle-underline'),
          icon: AppIcons.underline,
          tooltip: uiText('Altı çizili'),
          selected: state.textUnderline,
          onTap: () => onUnderlineChanged(!state.textUnderline),
        ),
        _PaletteDivider(color: p.border),
        for (int i = 0; i < kTextSizeOptions.length; i++)
          _TextSizeChoice(
            key: ValueKey<String>('text-size-$i'),
            option: kTextSizeOptions[i],
            selected: state.textSize == kTextSizeOptions[i].size,
            onTap: () => onSizeChanged(kTextSizeOptions[i].size),
          ),
        _PaletteDivider(color: p.border),
        _FormatToggle(
          key: const ValueKey<String>('text-align-left'),
          icon: AppIcons.alignLeft,
          tooltip: uiText('Sola hizala'),
          selected: state.textAlign == 'left',
          onTap: () => onAlignChanged('left'),
        ),
        _FormatToggle(
          key: const ValueKey<String>('text-align-center'),
          icon: AppIcons.alignCenter,
          tooltip: uiText('Ortala'),
          selected: state.textAlign == 'center',
          onTap: () => onAlignChanged('center'),
        ),
        _FormatToggle(
          key: const ValueKey<String>('text-align-right'),
          icon: AppIcons.alignRight,
          tooltip: uiText('Sağa hizala'),
          selected: state.textAlign == 'right',
          onTap: () => onAlignChanged('right'),
        ),
        _PaletteDivider(color: p.border),
        for (final InkColorOption option in InkPalette.colors)
          _RoundSwatch(
            key: ValueKey<String>('text-color-${option.name}'),
            color: option.color,
            tooltip: (isEnglish
                ? 'Text color: ${option.name}'
                : 'Metin rengi: ${option.name}'),
            semanticLabel: (isEnglish
                ? 'Text color: ${option.name}'
                : 'Metin rengi: ${option.name}'),
            selected: state.textColor == option.argb,
            onTap: () => onColorChanged(option.argb),
          ),
        _PaletteDivider(color: p.border),
        _HighlightSwatch(
          key: const ValueKey<String>('text-highlight-yok'),
          color: null,
          tooltip: uiText('Vurgu yok'),
          semanticLabel: uiText('Vurgu yok'),
          selected: state.textHighlightColor == null,
          onTap: () => onHighlightChanged(null),
        ),
        for (final TextHighlightOption option in kTextHighlightOptions)
          _HighlightSwatch(
            key: ValueKey<String>('text-highlight-${option.key}'),
            color: Color(option.argb),
            tooltip: (isEnglish
                ? 'Highlight: ${option.name}'
                : 'Vurgu: ${option.name}'),
            semanticLabel: (isEnglish
                ? 'Highlight: ${option.name}'
                : 'Vurgu: ${option.name}'),
            selected: state.textHighlightColor == option.argb,
            onTap: () => onHighlightChanged(option.argb),
          ),
        _PaletteDivider(color: p.border),
        _FormatToggle(
          key: const ValueKey<String>('text-toggle-pinned'),
          icon: state.textPinned ? AppIcons.pinFilled : AppIcons.pin,
          tooltip: state.textPinned
              ? uiText('Sabitlemeyi kaldır')
              : uiText('Sabitle'),
          selected: state.textPinned,
          onTap: () => onPinnedChanged(!state.textPinned),
        ),
      ],
    );
    return Semantics(
      container: true,
      label: uiText('Metin paleti'),
      child: Container(
        key: const ValueKey<String>('text-palette'),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: p.border),
          boxShadow: context.popShadow,
        ),
        child: keyboard
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: tools,
              )
            : tools,
      ),
    );
  }
}

class _PaletteDivider extends StatelessWidget {
  const _PaletteDivider({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      color: color,
    );
  }
}

class _FormatToggle extends StatelessWidget {
  const _FormatToggle({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      toggled: selected,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: selected ? p.accentSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(
                color: selected ? p.accent : Colors.transparent,
              ),
            ),
            child: AppIcon(icon, size: 20, color: selected ? p.accent : p.text),
          ),
        ),
      ),
    );
  }
}

class _TextSizeChoice extends StatelessWidget {
  const _TextSizeChoice({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final TextSizeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish
          ? 'Text size: ${option.name}'
          : 'Metin boyutu: ${option.name}'),
      child: Tooltip(
        message: (isEnglish
            ? 'Text size: ${option.name}'
            : 'Metin boyutu: ${option.name}'),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? p.accentSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: selected ? p.accent : Colors.transparent,
              ),
            ),
            child: Text(
              option.name,
              style: AppTypography.xs.copyWith(
                color: selected ? p.accent : p.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundSwatch extends StatelessWidget {
  const _RoundSwatch({
    super.key,
    required this.color,
    required this.tooltip,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String tooltip;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? p.accent : p.border,
                    width: selected ? 2.5 : 1,
                  ),
                ),
                child: selected
                    ? AppIcon(AppIcons.check, size: 14, color: p.chromeText)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HighlightSwatch extends StatelessWidget {
  const _HighlightSwatch({
    super.key,
    required this.color,
    required this.tooltip,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final Color? color;
  final String tooltip;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          focusColor: p.focus.withValues(alpha: 0.20),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(
              child: Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color ?? p.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: selected ? p.accent : p.border,
                    width: selected ? 2.5 : 1,
                  ),
                ),
                child: color == null
                    ? AppIcon(AppIcons.prohibit, size: 17, color: p.textMuted)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
