import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../app/widgets/app_popover.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'ink_palette.dart';
import '../../design_system/app_icons.dart';

/// S18 — Nesne menüsü: kes, kopyala, çoğalt, sil, katman sırası, boyutlandır,
/// döndür ve renklendir. Seçim varken tuvalin üstünde yüzer.
class ObjectMenuBar extends StatelessWidget {
  const ObjectMenuBar({
    super.key,
    required this.selectedCount,
    required this.hasClipboard,
    required this.onCut,
    required this.onCopy,
    required this.onPaste,
    required this.onDuplicate,
    required this.onDelete,
    required this.onBringForward,
    required this.onSendBackward,
    required this.onBringToFront,
    required this.onSendToBack,
    required this.onEnlarge,
    required this.onShrink,
    required this.onRotateCw,
    required this.onRotateCcw,
    required this.onRecolor,
    required this.onClear,
    this.canEditText = false,
    this.onEditText,
    this.canCropImage = false,
    this.onCropImage,
    this.canShareImage = false,
    this.onShareImage,
  });

  final int selectedCount;
  final bool hasClipboard;
  final VoidCallback onCut;
  final VoidCallback onCopy;
  final VoidCallback onPaste;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onBringForward;
  final VoidCallback onSendBackward;
  final VoidCallback onBringToFront;
  final VoidCallback onSendToBack;
  final VoidCallback onEnlarge;
  final VoidCallback onShrink;
  final VoidCallback onRotateCw;
  final VoidCallback onRotateCcw;
  final ValueChanged<int> onRecolor;
  final VoidCallback onClear;

  /// M4 — tek metin/yapışkan seçiliyken düzenleme; resimde kırpma/paylaşma.
  final bool canEditText;
  final VoidCallback? onEditText;
  final bool canCropImage;
  final VoidCallback? onCropImage;
  final bool canShareImage;
  final VoidCallback? onShareImage;

  Future<void> _openRecolorPalette(
    BuildContext context,
    BuildContext anchorContext,
  ) async {
    await showAppPopover(
      context,
      anchorContext: anchorContext,
      width: 248,
      alignEnd: false,
      builder: (BuildContext popContext, VoidCallback dismiss) {
        final AppPalette p = popContext.palette;
        return AppPopoverSurface(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                uiText('Nesne rengi'),
                style: AppTypography.sm.copyWith(
                  color: p.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: <Widget>[
                  for (final InkColorOption option in InkPalette.colors)
                    Semantics(
                      button: true,
                      label: (isEnglish
                          ? 'Object color: ${option.name}'
                          : 'Nesne rengi: ${option.name}'),
                      child: Tooltip(
                        message: (isEnglish
                            ? 'Object color: ${option.name}'
                            : 'Nesne rengi: ${option.name}'),
                        child: InkWell(
                          key: ValueKey<String>(
                            'object-recolor-${option.name}',
                          ),
                          onTap: () {
                            onRecolor(option.argb);
                            dismiss();
                          },
                          customBorder: const CircleBorder(),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xxs),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: option.color,
                                shape: BoxShape.circle,
                                border: Border.all(color: p.border),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      container: true,
      label: (isEnglish
          ? 'Object menu, ${englishCount(selectedCount, 'object')} selected'
          : 'Nesne menüsü, $selectedCount nesne seçili'),
      child: Container(
        key: const ValueKey<String>('object-menu'),
        constraints: const BoxConstraints(
          maxWidth: AppLayout.editorObjectMenuMaxWidth,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: p.border),
          boxShadow: context.popShadow,
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(
                  (isEnglish
                      ? englishCount(selectedCount, 'object')
                      : '$selectedCount nesne'),
                  style: AppTypography.xs.copyWith(
                    color: p.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-cut'),
                icon: AppIcons.cut,
                tooltip: uiText('Kes'),
                size: 40,
                onPressed: onCut,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-copy'),
                icon: AppIcons.copy,
                tooltip: uiText('Kopyala'),
                size: 40,
                onPressed: onCopy,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-paste'),
                icon: AppIcons.paste,
                tooltip: uiText('Yapıştır'),
                size: 40,
                onPressed: hasClipboard ? onPaste : null,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-duplicate'),
                icon: AppIcons.copyAll,
                tooltip: uiText('Çoğalt'),
                size: 40,
                onPressed: onDuplicate,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-delete'),
                icon: AppIcons.delete,
                tooltip: uiText('Sil'),
                tone: AppIconTone.danger,
                size: 40,
                onPressed: onDelete,
              ),
              if (canEditText || canCropImage || canShareImage)
                _MenuSeparator(color: p.border),
              if (canEditText)
                AppIconButton(
                  key: const ValueKey<String>('object-action-edit-text'),
                  icon: AppIcons.editNote,
                  tooltip: uiText('Metni düzenle'),
                  size: 40,
                  onPressed: onEditText,
                ),
              if (canCropImage)
                AppIconButton(
                  key: const ValueKey<String>('object-action-crop'),
                  icon: AppIcons.crop,
                  tooltip: uiText('Kırp'),
                  size: 40,
                  onPressed: onCropImage,
                ),
              if (canShareImage)
                AppIconButton(
                  key: const ValueKey<String>('object-action-share'),
                  icon: AppIcons.share,
                  tooltip: uiText('Paylaş'),
                  size: 40,
                  onPressed: onShareImage,
                ),
              _MenuSeparator(color: p.border),
              AppIconButton(
                key: const ValueKey<String>('object-action-front'),
                icon: AppIcons.flipToFront,
                tooltip: uiText('Öne getir'),
                size: 40,
                onPressed: onBringToFront,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-forward'),
                icon: AppIcons.arrowUp,
                tooltip: uiText('Bir kat öne'),
                size: 40,
                onPressed: onBringForward,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-backward'),
                icon: AppIcons.arrowDown,
                tooltip: uiText('Bir kat arkaya'),
                size: 40,
                onPressed: onSendBackward,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-back'),
                icon: AppIcons.flipToBack,
                tooltip: uiText('Arkaya gönder'),
                size: 40,
                onPressed: onSendToBack,
              ),
              _MenuSeparator(color: p.border),
              AppIconButton(
                key: const ValueKey<String>('object-action-enlarge'),
                icon: AppIcons.zoomIn,
                tooltip: uiText('Büyüt'),
                size: 40,
                onPressed: onEnlarge,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-shrink'),
                icon: AppIcons.zoomOut,
                tooltip: uiText('Küçült'),
                size: 40,
                onPressed: onShrink,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-rotate-cw'),
                icon: AppIcons.rotateRight,
                tooltip: uiText('Saat yönünde döndür'),
                size: 40,
                onPressed: onRotateCw,
              ),
              AppIconButton(
                key: const ValueKey<String>('object-action-rotate-ccw'),
                icon: AppIcons.rotateLeft,
                tooltip: uiText('Ters yöne döndür'),
                size: 40,
                onPressed: onRotateCcw,
              ),
              Builder(
                builder: (BuildContext anchorContext) {
                  return AppIconButton(
                    key: const ValueKey<String>('object-action-recolor'),
                    icon: AppIcons.palette,
                    tooltip: uiText('Renklendir'),
                    size: 40,
                    onPressed: () =>
                        _openRecolorPalette(context, anchorContext),
                  );
                },
              ),
              _MenuSeparator(color: p.border),
              AppIconButton(
                key: const ValueKey<String>('object-action-clear'),
                icon: AppIcons.close,
                tooltip: uiText('Seçimi bırak'),
                size: 40,
                onPressed: onClear,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuSeparator extends StatelessWidget {
  const _MenuSeparator({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      color: color,
    );
  }
}
