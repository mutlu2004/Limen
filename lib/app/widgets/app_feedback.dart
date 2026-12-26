import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';

/// Uygulama genelinde kısa geri bildirim şeridi (hata veya bilgi).
void showAppSnack(
  BuildContext context,
  String message, {
  bool error = false,
  SnackBarAction? action,
  Duration duration = const Duration(seconds: 4),
}) {
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final AppPalette p = context.palette;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppTypography.sm.copyWith(
            color: p.surfaceRaised,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: error ? p.danger : p.text,
        behavior: SnackBarBehavior.floating,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        margin: const EdgeInsets.all(AppSpacing.lg),
        action: action,
      ),
    );
}

/// İki seçenekli onay modalı. `danger` doğruysa onay düğmesi kırmızıdır.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Vazgeç',
  bool danger = true,
}) async {
  final bool? result = await showAppModal<bool>(
    context,
    builder: (BuildContext modalContext) {
      final AppPalette p = modalContext.palette;
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AppModalSurface(
            title: title,
            onClose: () => Navigator.of(modalContext).pop(false),
            actions: <Widget>[
              AppButton(
                label: uiText(cancelLabel),
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(modalContext).pop(false),
              ),
              AppButton(
                label: confirmLabel,
                variant: danger
                    ? AppButtonVariant.danger
                    : AppButtonVariant.primary,
                onPressed: () => Navigator.of(modalContext).pop(true),
              ),
            ],
            child: Text(
              message,
              style: AppTypography.sm.copyWith(
                fontWeight: FontWeight.w400,
                color: p.text,
              ),
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}
