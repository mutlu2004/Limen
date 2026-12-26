import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/app_icons.dart' as legacy;

/// Üst araç çubuğundaki tek tıkla tam ekran (odak modu) düğmesi.
///
/// Mevcut üst çubuk renklerini (`chromeMuted` / `chromeText`) kullanır.
/// Geniş düzende ikon + "Tam Ekran" etiketi, dar düzende yer kazanmak için
/// yalnızca ikon (ipucu ve anlamsal etiket yine "Tam Ekran") gösterilir.
class FullscreenEnterButton extends StatelessWidget {
  const FullscreenEnterButton({
    super.key,
    required this.onPressed,
    this.compact = false,
  });

  final VoidCallback onPressed;

  /// Dar üst çubukta etiketsiz, ikon boyutunda kompakt düğme.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Widget icon = legacy.AppIcon(
      legacy.AppIcons.fitScreen,
      size: compact ? 20 : 17,
      color: p.chromeMuted,
    );
    return Tooltip(
      message: uiText('Tam Ekran'),
      child: Semantics(
        button: true,
        label: uiText('Tam Ekran'),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey<String>('editor-fullscreen-button'),
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            overlayColor: WidgetStateProperty.resolveWith<Color?>(
              (Set<WidgetState> states) => p.chromeText.withValues(
                alpha: states.contains(WidgetState.pressed) ? 0.20 : 0.12,
              ),
            ),
            child: compact
                ? SizedBox(width: 38, height: 38, child: Center(child: icon))
                : SizedBox(
                    height: 40,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          icon,
                          const SizedBox(width: AppSpacing.xxs),
                          Text(
                            uiText('Tam Ekran'),
                            maxLines: 1,
                            softWrap: false,
                            style: AppTypography.sm.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.chromeMuted,
                              height: 1,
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

/// Tam ekran modunda sağ üst köşede duran küçük, yarı saydam çıkış düğmesi.
class FullscreenExitButton extends StatelessWidget {
  const FullscreenExitButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      label: uiText('Tam Ekrandan Çık'),
      child: Tooltip(
        message: uiText('Tam Ekrandan Çık'),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey<String>('fullscreen-exit-button'),
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            child: Opacity(
              opacity: 0.86,
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: p.surfaceRaised.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(color: p.border.withValues(alpha: 0.85)),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: p.scrim.withValues(
                        alpha: context.isDark ? 0.28 : 0.10,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    legacy.AppIcon(
                      legacy.AppIcons.close,
                      size: 14,
                      color: p.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(
                      uiText('Tam Ekrandan Çık'),
                      maxLines: 1,
                      softWrap: false,
                      style: AppTypography.xs.copyWith(
                        fontWeight: FontWeight.w600,
                        color: p.text,
                        height: 1,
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
