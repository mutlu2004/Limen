/// X — tasarım sistemi primitifleri.
///
/// Ekranlardan önce burada bir kez kurulur; tüm ekranlar yalnızca bu parçaları
/// ve `app_tokens.dart` rollerini kullanır. Ham renk / sihirli ölçü yoktur.
/// Erişilebilirlik: gerçek Material düğmeleri, görünür odak, 48 px dokunma hedefi,
/// ekran okuyucu etiketleri ve renk dışı durum ipuçları.
library;

import 'package:x_notebook/core/ui_text.dart';

import 'package:flutter/material.dart';

import 'app_tokens.dart';
import '../design_system/app_icons.dart';
import 'icons/app_icons.dart' as kore;
import 'micro_motion.dart';

// ---------------------------------------------------------------------------
// Button
// ---------------------------------------------------------------------------

enum AppButtonVariant { primary, secondary, ghost, danger, dangerGhost }

enum AppButtonSize { sm, md, lg }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.fullWidth = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool loading;
  final bool fullWidth;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double height = switch (size) {
      AppButtonSize.sm => 32,
      AppButtonSize.md => 40,
      AppButtonSize.lg => 48,
    };
    final double horizontal = switch (size) {
      AppButtonSize.sm => 14,
      AppButtonSize.md => 18,
      AppButtonSize.lg => 24,
    };
    final double iconSize = size == AppButtonSize.lg ? 20 : 18;
    final bool isDanger = variant == AppButtonVariant.danger;
    final bool isFilled = variant == AppButtonVariant.primary || isDanger;
    final Color dangerFg = context.isDark ? p.bg : p.onAccent;

    Color? foreground(Set<WidgetState> states) {
      final bool disabled = states.contains(WidgetState.disabled);
      switch (variant) {
        case AppButtonVariant.primary:
          return disabled ? p.textMuted : p.onAccent;
        case AppButtonVariant.danger:
          return disabled ? p.textMuted : dangerFg;
        case AppButtonVariant.secondary:
          return disabled ? p.textMuted : p.text;
        case AppButtonVariant.ghost:
          return disabled ? p.textMuted : p.text;
        case AppButtonVariant.dangerGhost:
          return disabled ? p.textMuted : p.danger;
      }
    }

    Color? background(Set<WidgetState> states) {
      final bool disabled = states.contains(WidgetState.disabled);
      if (disabled) {
        return isFilled ? p.border : Colors.transparent;
      }
      if (variant == AppButtonVariant.dangerGhost) {
        if (states.contains(WidgetState.pressed)) return p.dangerSoft;
        if (states.contains(WidgetState.hovered)) {
          return p.dangerSoft.withValues(alpha: 0.65);
        }
        return Colors.transparent;
      }
      if (isFilled) {
        final Color base = isDanger ? p.danger : p.accent;
        if (variant == AppButtonVariant.primary) {
          if (states.contains(WidgetState.pressed)) return p.accentHover;
          if (states.contains(WidgetState.hovered)) return p.accentHover;
        } else {
          if (states.contains(WidgetState.pressed) ||
              states.contains(WidgetState.hovered)) {
            return Color.alphaBlend(Colors.black.withValues(alpha: 0.12), base);
          }
        }
        return base;
      }
      if (variant == AppButtonVariant.secondary) {
        if (states.contains(WidgetState.pressed)) return p.surface;
        return p.surfaceRaised;
      }
      if (states.contains(WidgetState.pressed)) return p.surface;
      if (states.contains(WidgetState.hovered)) {
        return p.text.withValues(alpha: context.isDark ? 0.08 : 0.04);
      }
      return Colors.transparent;
    }

    BorderSide border(Set<WidgetState> states) {
      if (states.contains(WidgetState.focused)) {
        return BorderSide(color: p.focus, width: 2);
      }
      if (variant == AppButtonVariant.secondary) {
        return BorderSide(
          color: states.contains(WidgetState.disabled)
              ? p.border
              : p.borderInput,
        );
      }
      return BorderSide.none;
    }

    final ButtonStyle style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll<Size>(Size(0, height)),
      maximumSize: const WidgetStatePropertyAll<Size>(
        Size(double.infinity, double.infinity),
      ),
      padding: WidgetStatePropertyAll<EdgeInsets>(
        EdgeInsets.symmetric(horizontal: horizontal),
      ),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
      elevation: const WidgetStatePropertyAll<double>(0),
      shadowColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      backgroundColor: WidgetStateProperty.resolveWith<Color?>(background),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>(foreground),
      iconColor: WidgetStateProperty.resolveWith<Color?>(foreground),
      overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      side: WidgetStateProperty.resolveWith<BorderSide?>(border),
      textStyle: WidgetStatePropertyAll<TextStyle>(
        (size == AppButtonSize.lg ? AppTypography.body : AppTypography.sm)
            .copyWith(
              fontFamily: context.texts.labelLarge?.fontFamily,
              fontFamilyFallback: context.texts.labelLarge?.fontFamilyFallback,
              fontWeight: FontWeight.w600,
            ),
      ),
    );

    final bool blocked = loading || onPressed == null;
    final VoidCallback effectiveOnPressed = loading
        ? () {}
        : (onPressed ?? () {});

    Widget content = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (loading) ...<Widget>[
          ExcludeSemantics(
            child: SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground(<WidgetState>{}),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ] else if (icon != null) ...<Widget>[
          AppIcon(icon, size: iconSize),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (trailingIcon != null && !loading) ...<Widget>[
          const SizedBox(width: AppSpacing.xxs),
          AppIcon(trailingIcon, size: iconSize),
        ],
      ],
    );

    if (fullWidth) {
      content = SizedBox(width: double.infinity, child: content);
    }

    final Widget button = switch (variant) {
      AppButtonVariant.primary || AppButtonVariant.danger => FilledButton(
        onPressed: blocked ? null : effectiveOnPressed,
        style: style,
        child: content,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: blocked ? null : effectiveOnPressed,
        style: style,
        child: content,
      ),
      AppButtonVariant.ghost || AppButtonVariant.dangerGhost => TextButton(
        onPressed: blocked ? null : effectiveOnPressed,
        style: style,
        child: content,
      ),
    };

    return Semantics(
      button: true,
      enabled: !blocked,
      label: loading
          ? (isEnglish
                ? '${semanticLabel ?? label}, loading'
                : '${semanticLabel ?? label}, yükleniyor')
          : semanticLabel,
      child: button,
    );
  }
}

// ---------------------------------------------------------------------------
// Icon button
// ---------------------------------------------------------------------------

enum AppIconTone { neutral, chrome, danger }

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    this.icon,
    this.appIcon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
    this.tone = AppIconTone.neutral,
    this.size = 44,
    this.iconPulse,
    this.editorChrome = false,
  }) : assert(icon != null || appIcon != null);

  final IconData? icon;
  final kore.AppIconId? appIcon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool selected;
  final AppIconTone tone;
  final double size;

  /// Verilirse ikon her sinyalde kısa bir ölçek nabzı yapar (ör. Geri Al).
  final Listenable? iconPulse;
  final bool editorChrome;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool onChrome = tone == AppIconTone.chrome;

    Color baseFg() {
      if (tone == AppIconTone.danger) return p.danger;
      if (onChrome) return p.chromeMuted;
      return p.text;
    }

    Color? fg(Set<WidgetState> states) {
      if (states.contains(WidgetState.disabled)) {
        return (onChrome ? p.chromeMuted : p.textMuted).withValues(
          alpha: editorChrome ? 0.38 : 0.45,
        );
      }
      if (selected) return onChrome ? p.activeText : p.accent;
      if (states.contains(WidgetState.hovered) ||
          states.contains(WidgetState.pressed)) {
        return onChrome ? p.chromeText : p.text;
      }
      return baseFg();
    }

    Color? bg(Set<WidgetState> states) {
      if (states.contains(WidgetState.disabled)) return Colors.transparent;
      if (selected) return onChrome ? p.activeSurface : p.accentSoft;
      if (states.contains(WidgetState.pressed)) {
        return onChrome
            ? p.chromeText.withValues(alpha: 0.20)
            : p.text.withValues(alpha: 0.08);
      }
      if (states.contains(WidgetState.hovered)) {
        return onChrome
            ? p.chromeText.withValues(alpha: 0.12)
            : p.text.withValues(alpha: 0.05);
      }
      return Colors.transparent;
    }

    BorderSide border(Set<WidgetState> states) {
      if (states.contains(WidgetState.focused)) {
        return BorderSide(color: onChrome ? p.chromeAccent : p.focus, width: 2);
      }
      return BorderSide.none;
    }

    final Widget glyph = appIcon != null
        ? kore.AppIcon(
            appIcon!,
            size: appIcon == kore.AppIconId.chevronDown ? 18 : 21,
            strokeWidth: editorChrome && selected && onPressed != null
                ? 1.5
                : 1.25,
            active: selected && (!editorChrome || onPressed != null),
          )
        : AppIcon(icon, size: 22);
    final Widget iconChild = iconPulse == null
        ? glyph
        : PulseOnNotify(listenable: iconPulse, child: glyph);

    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      isSelected: selected,
      icon: onPressed == null
          ? Opacity(opacity: 0.4, child: iconChild)
          : iconChild,
      style: ButtonStyle(
        fixedSize: WidgetStatePropertyAll<Size>(Size.square(size)),
        minimumSize: WidgetStatePropertyAll<Size>(
          Size.square(AppLayout.touchTarget),
        ),
        maximumSize: WidgetStatePropertyAll<Size>(
          Size.square(AppLayout.touchTarget),
        ),
        padding: const WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.zero),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: const WidgetStatePropertyAll<OutlinedBorder>(CircleBorder()),
        foregroundColor: WidgetStateProperty.resolveWith<Color?>(fg),
        iconColor: WidgetStateProperty.resolveWith<Color?>(fg),
        backgroundColor: WidgetStateProperty.resolveWith<Color?>(bg),
        overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
        surfaceTintColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
        side: WidgetStateProperty.resolveWith<BorderSide?>(border),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tool button (document toolbar)
// ---------------------------------------------------------------------------

class AppToolButton extends StatelessWidget {
  const AppToolButton({
    super.key,
    this.icon,
    this.appIcon,
    required this.label,
    required this.onPressed,
    this.onMenu,
    this.onLongPress,
    this.selected = false,
    this.showChevron = false,
    this.highlightBackground = true,
  }) : assert(icon != null || appIcon != null);

  final IconData? icon;
  final kore.AppIconId? appIcon;
  final String label;
  final VoidCallback onPressed;
  final VoidCallback? onMenu;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool showChevron;

  /// Seçili arka planı bu düğme mi çizsin? Kayan vurgu kullanan araç
  /// çubukları bunu kapatır; vurgu tek bir kayan katman olarak çizilir.
  final bool highlightBackground;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color fg = selected ? p.activeText : p.chromeText;
    final bool hasMenu = onMenu != null;
    final bool paintSelected = selected && highlightBackground;

    const OutlinedBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(11)),
    );
    return PressScale(
      child: Semantics(
        selected: selected,
        child: Material(
          color: paintSelected ? p.activeSurface : Colors.transparent,
          elevation: paintSelected ? 1 : 0,
          shadowColor: Colors.black.withValues(alpha: 0.28),
          surfaceTintColor: Colors.transparent,
          animationDuration: const Duration(milliseconds: 150),
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: 40,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Tooltip(
                  message: label,
                  triggerMode: onLongPress == null
                      ? null
                      : TooltipTriggerMode.manual,
                  child: InkWell(
                    onTap: onPressed,
                    onLongPress: onLongPress,
                    customBorder: shape,
                    overlayColor: WidgetStateProperty.resolveWith<Color?>(
                      (Set<WidgetState> states) => selected
                          ? p.activeText.withValues(alpha: 0.08)
                          : p.chromeText.withValues(
                              alpha: states.contains(WidgetState.pressed)
                                  ? 0.22
                                  : 0.12,
                            ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: 4,
                        right: hasMenu ? 0 : 4,
                        top: 2,
                        bottom: 2,
                      ),
                      child: appIcon != null
                          ? kore.AppIcon(
                              appIcon!,
                              size: 36,
                              active: selected,
                              color: fg,
                              toolbar: true,
                            )
                          : AppIcon(
                              icon,
                              size: 22,
                              color: fg,
                              semanticLabel: label,
                            ),
                    ),
                  ),
                ),
                if (hasMenu)
                  Tooltip(
                    message: (isEnglish
                        ? '$label options'
                        : '$label seçenekleri'),
                    child: InkWell(
                      onTap: onMenu,
                      customBorder: shape,
                      overlayColor: WidgetStateProperty.resolveWith<Color?>(
                        (Set<WidgetState> states) => selected
                            ? p.activeText.withValues(alpha: 0.08)
                            : p.chromeText.withValues(
                                alpha: states.contains(WidgetState.pressed)
                                    ? 0.22
                                    : 0.12,
                              ),
                      ),
                      child: appIcon != null
                          ? SizedBox(
                              width: 26,
                              height: 40,
                              child: Center(
                                child: kore.AppIcon(
                                  kore.AppIconId.chevronDown,
                                  size: 18,
                                  color: fg,
                                  active: selected,
                                ),
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.only(
                                left: 2,
                                right: 10,
                                top: 12,
                                bottom: 12,
                              ),
                              child: AppIcon(
                                AppIcons.expandMore,
                                size: 16,
                                color: fg,
                              ),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Search field
// ---------------------------------------------------------------------------

class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    this.controller,
    this.hintText = 'Ara',
    this.semanticLabel,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
    this.width,
    this.focusNode,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hintText;
  final String? semanticLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final bool autofocus;
  final double? width;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  TextEditingController? _inner;
  bool _hasText = false;

  TextEditingController get _controller =>
      widget.controller ?? (_inner ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _hasText = _controller.text.isNotEmpty;
    _controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant AppSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _inner)?.removeListener(_onTextChanged);
      _inner?.dispose();
      _inner = null;
      _controller.addListener(_onTextChanged);
      _hasText = _controller.text.isNotEmpty;
    }
  }

  void _onTextChanged() {
    final bool next = _controller.text.isNotEmpty;
    if (next != _hasText && mounted) setState(() => _hasText = next);
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    widget.onClear?.call();
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _inner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final TextStyle style = AppTypography.sm.copyWith(
      fontWeight: FontWeight.w400,
      color: p.text,
    );
    final OutlineInputBorder base = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      borderSide: BorderSide(color: p.borderInput),
    );

    final Widget field = TextField(
      controller: _controller,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      style: style,
      cursorColor: p.accent,
      decoration: InputDecoration(
        hintText: uiText(widget.hintText),
        hintStyle: style.copyWith(color: p.textMuted),
        filled: true,
        fillColor: p.surfaceRaised,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 16,
        ),
        constraints: const BoxConstraints(minHeight: AppLayout.touchTarget),
        prefixIcon: AppIcon(AppIcons.search, size: 20, color: p.textMuted),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 44,
          minHeight: 40,
        ),
        suffixIcon: _hasText
            ? IconButton(
                tooltip: uiText('Aramayı temizle'),
                onPressed: _clear,
                icon: AppIcon(AppIcons.close, size: 18, color: p.textMuted),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(40),
                  maximumSize: const Size.square(40),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.padded,
                  overlayColor: p.text.withValues(alpha: 0.06),
                ),
              )
            : null,
        suffixIconConstraints: const BoxConstraints(
          minWidth: 44,
          minHeight: 40,
        ),
        border: base,
        enabledBorder: base,
        disabledBorder: base.copyWith(borderSide: BorderSide(color: p.border)),
        focusedBorder: base.copyWith(
          borderSide: BorderSide(color: p.focus, width: 2),
        ),
        errorBorder: base.copyWith(
          borderSide: BorderSide(color: p.danger, width: 2),
        ),
      ),
    );

    return Semantics(
      label: widget.semanticLabel,
      textField: true,
      child: SizedBox(width: widget.width, child: field),
    );
  }
}

// ---------------------------------------------------------------------------
// Toggle row
// ---------------------------------------------------------------------------

class AppToggleRow extends StatelessWidget {
  const AppToggleRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.description,
    this.enabled = true,
  });

  final String title;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool interactive = enabled && onChanged != null;

    return Semantics(
      container: true,
      toggled: value,
      enabled: interactive,
      label: description == null ? title : '$title. $description',
      onTap: interactive ? () => onChanged!(!value) : null,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: interactive ? () => onChanged!(!value) : null,
            borderRadius: BorderRadius.circular(AppRadii.md),
            overlayColor: WidgetStatePropertyAll<Color>(
              p.text.withValues(alpha: 0.04),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppLayout.touchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.xs,
                  horizontal: AppSpacing.xxs,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                              color: interactive ? p.text : p.textMuted,
                            ),
                          ),
                          if (description != null) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              description!,
                              style: AppTypography.sm.copyWith(
                                fontWeight: FontWeight.w400,
                                color: interactive
                                    ? p.textMuted
                                    : p.textMuted.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Switch(
                        value: value,
                        onChanged: interactive ? onChanged : null,
                        thumbColor: WidgetStateProperty.resolveWith<Color?>((
                          Set<WidgetState> states,
                        ) {
                          if (states.contains(WidgetState.disabled)) {
                            return p.surface;
                          }
                          return states.contains(WidgetState.selected)
                              ? p.onAccent
                              : p.bg;
                        }),
                        trackColor: WidgetStateProperty.resolveWith<Color?>((
                          Set<WidgetState> states,
                        ) {
                          if (states.contains(WidgetState.disabled)) {
                            return p.border;
                          }
                          return states.contains(WidgetState.selected)
                              ? p.accent
                              : p.surface;
                        }),
                        trackOutlineColor:
                            WidgetStateProperty.resolveWith<Color?>((
                              Set<WidgetState> states,
                            ) {
                              if (states.contains(WidgetState.disabled)) {
                                return p.border;
                              }
                              return states.contains(WidgetState.selected)
                                  ? p.accent
                                  : p.borderInput;
                            }),
                        overlayColor: WidgetStatePropertyAll<Color>(
                          p.accent.withValues(alpha: 0.12),
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Segmented control
// ---------------------------------------------------------------------------

class AppSegment<T> {
  const AppSegment({
    required this.value,
    required this.label,
    this.icon,
    this.semanticLabel,
  });
  final T value;
  final String label;
  final IconData? icon;

  /// Görsel etiket boşken (yalnız simge) ekran okuyucu ve ipucu metni.
  final String? semanticLabel;
}

class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expanded = true,
    this.semanticLabel,
  });

  final List<AppSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expanded;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        height: 48,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          children: segments
              .map((AppSegment<T> segment) {
                final bool isSelected = segment.value == selected;
                final String segmentSemantic =
                    segment.semanticLabel ?? segment.label;
                Widget item = Semantics(
                  button: true,
                  selected: isSelected,
                  label: segmentSemantic,
                  child: Material(
                    color: isSelected ? p.surfaceRaised : Colors.transparent,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onChanged(segment.value),
                      customBorder: const StadiumBorder(),
                      focusColor: p.focus.withValues(alpha: 0.24),
                      hoverColor: p.text.withValues(
                        alpha: context.isDark ? 0.08 : 0.04,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            if (segment.icon != null) ...<Widget>[
                              AppIcon(
                                segment.icon,
                                size: 18,
                                color: isSelected ? p.accent : p.textMuted,
                              ),
                              if (segment.label.isNotEmpty)
                                const SizedBox(width: 6),
                            ],
                            if (segment.label.isNotEmpty)
                              Flexible(
                                child: Text(
                                  segment.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.sm.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isSelected ? p.accent : p.textMuted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                if (segment.label.isEmpty) {
                  item = Tooltip(message: segmentSemantic, child: item);
                }
                return expanded ? Expanded(child: item) : item;
              })
              .toList(growable: false),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Badge
// ---------------------------------------------------------------------------

enum AppBadgeTone { neutral, accent, success, warning, danger }

class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
    this.icon,
  });

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final (Color fg, Color bg) = switch (tone) {
      AppBadgeTone.neutral => (p.textMuted, p.surface),
      AppBadgeTone.accent => (p.accent, p.accentSoft),
      AppBadgeTone.success => (p.success, p.successSoft),
      AppBadgeTone.warning => (p.warning, p.warningSoft),
      AppBadgeTone.danger => (p.danger, p.dangerSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            AppIcon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.xs.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Popover / menu rows
// ---------------------------------------------------------------------------

class AppPopoverSurface extends StatelessWidget {
  const AppPopoverSurface({
    super.key,
    required this.child,
    this.width,
    this.padding = const EdgeInsets.all(AppSpacing.xs),
  });

  final Widget child;
  final double? width;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      width: width ?? 280,
      padding: padding,
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: p.border),
        boxShadow: context.popShadow,
      ),
      child: child,
    );
  }
}

class AppMenuRow extends StatelessWidget {
  const AppMenuRow({
    super.key,
    required this.label,
    this.onTap,
    this.onLongPress,
    this.icon,
    this.subtitle,
    this.badge,
    this.trailingText,
    this.trailingIcon,
    this.appIcon,
    this.selected = false,
    this.tone = AppIconTone.neutral,
    this.enabled = true,
    this.showChevron = false,
  });

  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final IconData? icon;
  final kore.AppIconId? appIcon;
  final String? subtitle;
  final String? badge;
  final String? trailingText;
  final IconData? trailingIcon;
  final bool selected;
  final AppIconTone tone;
  final bool enabled;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool danger = tone == AppIconTone.danger;
    final Color fg = !enabled ? p.textMuted : (danger ? p.danger : p.text);
    final Color secondary = !enabled
        ? p.textMuted
        : (danger ? p.danger : p.textMuted);

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled && onTap != null,
      label: subtitle == null ? label : '$label. $subtitle',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          onLongPress: enabled ? onLongPress : null,
          borderRadius: BorderRadius.circular(AppRadii.md),
          focusColor: p.focus.withValues(alpha: 0.20),
          hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  if (appIcon != null || icon != null) ...<Widget>[
                    if (appIcon != null)
                      kore.AppIcon(
                        appIcon!,
                        size: 20,
                        color: secondary,
                        active: selected,
                      )
                    else
                      AppIcon(icon, size: 20, color: secondary),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          label,
                          style: AppTypography.sm.copyWith(
                            fontWeight: FontWeight.w500,
                            color: fg,
                          ),
                        ),
                        if (subtitle != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: AppTypography.xs.copyWith(
                              fontWeight: FontWeight.w400,
                              color: secondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (badge != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    AppBadge(label: badge!, tone: AppBadgeTone.accent),
                  ],
                  if (trailingText != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      trailingText!,
                      style: AppTypography.xs.copyWith(
                        color: p.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  if (trailingIcon != null) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    AppIcon(
                      trailingIcon,
                      size: 20,
                      color: selected ? p.accent : secondary,
                    ),
                  ],
                  if (showChevron) ...<Widget>[
                    const SizedBox(width: AppSpacing.xxs),
                    AppIcon(AppIcons.chevronRight, size: 20, color: secondary),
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

class AppMenuSectionLabel extends StatelessWidget {
  const AppMenuSectionLabel(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.xs.copyWith(
          color: context.palette.textMuted,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class AppMenuDivider extends StatelessWidget {
  const AppMenuDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Divider(height: 1, thickness: 1, color: context.palette.border),
    );
  }
}

// ---------------------------------------------------------------------------
// Modal
// ---------------------------------------------------------------------------

Future<T?> showAppModal<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final AppPalette p = context.palette;
  return showDialog<T>(
    context: context,
    barrierColor: p.scrim.withValues(alpha: 0.42),
    builder: (BuildContext dialogContext) {
      final Size size = MediaQuery.sizeOf(dialogContext);
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: AppLayout.modalMaxWidth,
            maxHeight: size.height - AppSpacing.huge,
          ),
          child: builder(dialogContext),
        ),
      );
    },
  );
}

class AppModalSurface extends StatelessWidget {
  const AppModalSurface({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.onClose,
    this.actions = const <Widget>[],
    this.leadingAction,
    this.maxWidth = AppLayout.modalMaxWidth,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final VoidCallback? onClose;
  final List<Widget> actions;
  final Widget? leadingAction;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Material(
        color: p.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        shadowColor: Colors.transparent,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.xl),
            boxShadow: <BoxShadow>[
              ...AppShadows.modal,
              if (context.isDark) ...AppShadows.darkPop,
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (leadingAction != null) ...<Widget>[
                      leadingAction!,
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: AppTypography.lg.copyWith(color: p.text),
                            ),
                          ),
                          if (subtitle != null) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: AppTypography.sm.copyWith(
                                fontWeight: FontWeight.w400,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (onClose != null)
                      AppIconButton(
                        icon: AppIcons.close,
                        tooltip: uiText('Kapat'),
                        onPressed: onClose,
                      ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: p.border),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: child,
                ),
              ),
              if (actions.isNotEmpty) ...<Widget>[
                Divider(height: 1, thickness: 1, color: p.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      for (int i = 0; i < actions.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: AppSpacing.sm),
                        actions[i],
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Side drawer surface
// ---------------------------------------------------------------------------

class AppSideDrawer extends StatelessWidget {
  const AppSideDrawer({
    super.key,
    required this.title,
    required this.child,
    this.onClose,
    this.backLabel,
    this.onBack,
    this.footer,
    this.width = AppLayout.drawerWidth,
  });

  final String title;
  final Widget child;
  final VoidCallback? onClose;
  final String? backLabel;
  final VoidCallback? onBack;
  final Widget? footer;
  final double width;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double effectiveWidth = width > screenWidth - 24
        ? screenWidth - 24
        : width;

    return Material(
      color: p.surfaceRaised,
      elevation: 0,
      shadowColor: Colors.transparent,
      child: Container(
        width: effectiveWidth,
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: const BorderRadiusDirectional.horizontal(
            start: Radius.circular(AppRadii.xl),
          ),
          boxShadow: <BoxShadow>[
            ...AppShadows.drawer,
            if (context.isDark) ...AppShadows.darkPop,
          ],
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Row(
                  children: <Widget>[
                    if (onBack != null) ...<Widget>[
                      AppIconButton(
                        icon: AppIcons.arrowLeft,
                        tooltip: backLabel ?? uiText('Geri'),
                        onPressed: onBack,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                    ],
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.lg.copyWith(color: p.text),
                        ),
                      ),
                    ),
                    if (onClose != null)
                      AppIconButton(
                        icon: AppIcons.close,
                        tooltip: uiText('Kapat'),
                        onPressed: onClose,
                      ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: p.border),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.xl,
                  ),
                  child: child,
                ),
              ),
              if (footer != null) ...<Widget>[
                Divider(height: 1, thickness: 1, color: p.border),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: footer,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showAppSideDrawer<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final AppPalette p = context.palette;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: uiText('Yan paneli kapat'),
    barrierColor: p.scrim.withValues(alpha: 0.42),
    transitionDuration: AppMotion.base,
    pageBuilder:
        (BuildContext ctx, Animation<double> a1, Animation<double> a2) {
          return Align(
            alignment: AlignmentDirectional.centerEnd,
            child: builder(ctx),
          );
        },
    transitionBuilder:
        (
          BuildContext ctx,
          Animation<double> animation,
          Animation<double> secondary,
          Widget child,
        ) {
          if (MediaQuery.disableAnimationsOf(ctx)) return child;
          final Animation<Offset> slide =
              Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: AppMotion.ease,
                  reverseCurve: AppMotion.exit,
                ),
              );
          return SlideTransition(position: slide, child: child);
        },
  );
}

// ---------------------------------------------------------------------------
// Empty state
// ---------------------------------------------------------------------------

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                  ),
                  child: AppIcon(icon, size: 34, color: p.accent),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.lg.copyWith(color: p.text),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.sm.copyWith(
                  fontWeight: FontWeight.w400,
                  color: p.textMuted,
                ),
              ),
              if (actionLabel != null && onAction != null) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  variant: AppButtonVariant.secondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cover + document card
// ---------------------------------------------------------------------------

class AppCoverPreview extends StatelessWidget {
  const AppCoverPreview({
    super.key,
    this.color,
    this.width = AppLayout.docCardCoverWidth,
    this.height = AppLayout.docCardCoverHeight,
  });

  final Color? color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color cover = color ?? p.cover;
    final Color ink = Color.alphaBlend(
      p.coverInk.withValues(alpha: 0.58),
      cover,
    );

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: cover,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: p.border.withValues(alpha: 0.55)),
        boxShadow: context.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 30, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(height: 1, color: ink.withValues(alpha: 0.7)),
            const Spacer(),
            for (int i = 0; i < 3; i++) ...<Widget>[
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: 34 + (i == 0 ? 14 : 0),
                  height: 1,
                  color: ink.withValues(alpha: i == 2 ? 0.45 : 0.7),
                ),
              ),
              if (i < 2) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class AppDocumentCard extends StatelessWidget {
  const AppDocumentCard({
    super.key,
    required this.title,
    required this.timestamp,
    required this.onTap,
    this.onMenu,
    this.onFavorite,
    this.cover,
    this.favorite = false,
    this.selected = false,
    this.menuTooltip = 'Belge seçenekleri',
    this.tinted = false,
    this.width = AppLayout.docCardWidth,
  });

  final String title;
  final String timestamp;
  final VoidCallback onTap;
  final VoidCallback? onMenu;
  final VoidCallback? onFavorite;
  final Widget? cover;
  final bool favorite;
  final bool selected;
  final String menuTooltip;
  final bool tinted;
  final double width;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    final Widget star = DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xA6000000),
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: AppIcon(
          favorite ? AppIcons.starFilled : AppIcons.star,
          size: 20,
          color: Colors.white,
        ),
      ),
    );
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            button: true,
            selected: selected,
            label: '$title. $timestamp${favorite ? '. Favori' : ''}',
            hint: onMenu == null ? null : uiText('Uzun basarak seçenekleri aç'),
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppMotion.base,
              curve: AppMotion.ease,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: selected
                    ? p.accentSoft
                    : (tinted ? p.surfaceRaised : Colors.transparent),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(
                  color: selected
                      ? p.accent.withValues(alpha: 0.35)
                      : Colors.transparent,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.md),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  onLongPress: onMenu,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  focusColor: p.focus.withValues(alpha: 0.20),
                  hoverColor: p.text.withValues(
                    alpha: context.isDark ? 0.08 : 0.04,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        ExcludeSemantics(
                          child: cover ?? const AppCoverPreview(),
                        ),
                        Positioned(
                          top: 1,
                          right: 1,
                          child: onFavorite == null
                              ? IgnorePointer(
                                  child: SizedBox.square(
                                    dimension: 44,
                                    child: Center(child: star),
                                  ),
                                )
                              : Tooltip(
                                  message: favorite
                                      ? uiText('Favorilerden çıkar')
                                      : uiText('Favorilere ekle'),
                                  excludeFromSemantics: true,
                                  child: Semantics(
                                    button: true,
                                    container: true,
                                    toggled: favorite,
                                    label: (isEnglish
                                        ? '$title, favorite'
                                        : '$title favori'),
                                    child: InkWell(
                                      onTap: onFavorite,
                                      customBorder: const CircleBorder(),
                                      focusColor: p.focus.withValues(
                                        alpha: 0.24,
                                      ),
                                      child: SizedBox.square(
                                        dimension: 44,
                                        child: Center(child: star),
                                      ),
                                    ),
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
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 6, top: 4),
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sm.copyWith(
                      fontWeight: FontWeight.w600,
                      color: selected ? p.accent : p.text,
                    ),
                  ),
                ),
              ),
              if (onMenu != null)
                Tooltip(
                  message: uiText(menuTooltip),
                  child: Semantics(
                    button: true,
                    label: '$title — ${uiText(menuTooltip)}',
                    child: InkWell(
                      onTap: onMenu,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      focusColor: p.focus.withValues(alpha: 0.20),
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: AppIcon(
                          AppIcons.expandMore,
                          size: 20,
                          color: selected ? p.accent : p.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 6, top: 2),
            child: Text(
              timestamp,
              softWrap: true,
              style: AppTypography.xs.copyWith(
                fontWeight: FontWeight.w400,
                color: p.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Library rail item
// ---------------------------------------------------------------------------

class AppRailItem extends StatelessWidget {
  const AppRailItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? p.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          focusColor: p.focus.withValues(alpha: 0.20),
          hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppLayout.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: <Widget>[
                  AppIcon(icon, size: 22, color: selected ? p.accent : p.text),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: p.text,
                      ),
                    ),
                  ),
                  ?badge,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Undo / redo pill
// ---------------------------------------------------------------------------

class AppUndoRedoPill extends StatelessWidget {
  const AppUndoRedoPill({
    super.key,
    required this.onUndo,
    required this.onRedo,
    this.canUndo = true,
    this.canRedo = false,
    this.koreIcons = false,
    this.undoPulse,
  });

  final VoidCallback? onUndo;
  final VoidCallback? onRedo;
  final bool canUndo;
  final bool canRedo;

  /// Editörde Kore geometrik ikon setini kullanır; tasarım sistemi vitrini
  /// varsayılan Phosphor ikonlarıyla kalır.
  final bool koreIcons;

  /// Çimdikle geri alma gibi dış sinyallerde Geri Al ikonunu nabızlatır.
  final Listenable? undoPulse;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: p.border),
        boxShadow: context.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (koreIcons) ...<Widget>[
            AppIconButton(
              appIcon: kore.AppIconId.undo,
              tooltip: uiText('Geri al'),
              onPressed: canUndo ? onUndo : null,
              iconPulse: undoPulse,
            ),
            AppIconButton(
              appIcon: kore.AppIconId.redo,
              tooltip: uiText('İleri al'),
              onPressed: canRedo ? onRedo : null,
            ),
          ] else ...<Widget>[
            AppIconButton(
              icon: AppIcons.undo,
              tooltip: uiText('Geri al'),
              onPressed: canUndo ? onUndo : null,
              iconPulse: undoPulse,
            ),
            AppIconButton(
              icon: AppIcons.redo,
              tooltip: uiText('İleri al'),
              onPressed: canRedo ? onRedo : null,
            ),
          ],
        ],
      ),
    );
  }
}
