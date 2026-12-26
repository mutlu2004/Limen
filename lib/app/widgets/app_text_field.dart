import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/app_icons.dart';

/// Görünür etiketli, 48 px hedefli tek satır metin alanı.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.errorText,
    this.autofocus = false,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.onChanged,
    this.enabled = true,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final String? errorText;
  final bool autofocus;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final TextStyle style = AppTypography.body.copyWith(color: p.text);
    final OutlineInputBorder base = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.md),
      borderSide: BorderSide(color: p.borderInput),
    );
    final bool hasError = errorText != null && errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: AppTypography.sm.copyWith(
            fontWeight: FontWeight.w600,
            color: p.text,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          label: label,
          textField: true,
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            enabled: enabled,
            textInputAction: textInputAction,
            onSubmitted: onSubmitted,
            onChanged: onChanged,
            style: style,
            cursorColor: p.accent,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: style.copyWith(color: p.textMuted),
              filled: true,
              fillColor: p.surfaceRaised,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 13,
                horizontal: AppSpacing.md,
              ),
              constraints: const BoxConstraints(
                minHeight: AppLayout.touchTarget,
              ),
              border: base,
              enabledBorder: base.copyWith(
                borderSide: BorderSide(
                  color: hasError ? p.danger : p.borderInput,
                ),
              ),
              disabledBorder: base.copyWith(
                borderSide: BorderSide(color: p.border),
              ),
              focusedBorder: base.copyWith(
                borderSide: BorderSide(
                  color: hasError ? p.danger : p.focus,
                  width: 2,
                ),
              ),
              errorText: null,
            ),
          ),
        ),
        if (hasError) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppIcon(AppIcons.errorOutline, size: 16, color: p.danger),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(
                    errorText!,
                    style: AppTypography.xs.copyWith(
                      color: p.danger,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
