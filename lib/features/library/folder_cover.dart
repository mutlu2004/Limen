import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/palette_keys.dart';
import '../../design_system/primitives.dart';
import '../../design_system/app_icons.dart';

/// Klasör kapağı için özel renk anahtarları (could: renkli kapaklar).
class FolderColorOption {
  const FolderColorOption(this.key, this._label);
  final String key;
  final String _label;
  String get label => uiText(_label);
}

const List<FolderColorOption> folderColorOptions = <FolderColorOption>[
  FolderColorOption('blue', 'Mavi'),
  FolderColorOption('green', 'Yeşil'),
  FolderColorOption('amber', 'Sarı'),
  FolderColorOption('rose', 'Kırmızı'),
  FolderColorOption('navy', 'Lacivert'),
  FolderColorOption('sand', 'Kum'),
];

String folderColorLabel(String? key) {
  for (final FolderColorOption option in folderColorOptions) {
    if (option.key == key) return option.label;
  }
  return 'Varsayılan';
}

Color folderColorForKey(BuildContext context, String? key) {
  final AppPalette p = context.palette;
  return switch (key) {
    'green' => p.success,
    'amber' => p.warning,
    'rose' => p.danger,
    'navy' => p.chrome,
    'sand' => p.cover,
    _ => p.accent,
  };
}

/// Kendi çizdiğimiz renkli klasör kapağı: yumuşak zemin, klasör silueti ve
/// iki ince çizgi. Görsel özgün; Goodnotes illüstrasyonları kullanılmaz.
class FolderCover extends StatelessWidget {
  const FolderCover({
    super.key,
    this.colorKey,
    this.width = AppLayout.docCardCoverWidth,
    this.height = AppLayout.docCardCoverHeight,
  });

  final String? colorKey;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color base = folderColorForKey(context, colorKey);
    final Color soft = Color.alphaBlend(
      base.withValues(alpha: context.isDark ? 0.42 : 0.24),
      p.surfaceRaised,
    );
    final Color ink = Color.alphaBlend(
      base.withValues(alpha: 0.9),
      p.surfaceRaised,
    );
    final Color line = Color.alphaBlend(
      base.withValues(alpha: context.isDark ? 0.72 : 0.58),
      soft,
    );

    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: soft,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: p.border.withValues(alpha: 0.55)),
          boxShadow: context.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 26, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AppIcon(AppIcons.folder, size: 34, color: ink),
                  const Spacer(),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: base.withValues(alpha: 0.75),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(height: 3, width: width * 0.42, color: line),
              const SizedBox(height: 8),
              Container(
                height: 3,
                width: width * 0.58,
                color: line.withValues(alpha: 0.75),
              ),
              const SizedBox(height: 8),
              Container(
                height: 3,
                width: width * 0.32,
                color: line.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Belge türüne göre kapak: defter varsayılan taupe kapak, beyaz tahta ve
/// metin belgesi kendi ikonlu kapaklarını kullanır.
class DocumentCover extends StatelessWidget {
  const DocumentCover({
    super.key,
    required this.type,
    this.paperStyle = 'grid',
    this.coverKey,
  });

  final String type;
  final String paperStyle;
  final String? coverKey;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (type == 'notebook' || type == 'pdf') {
      return AppCoverPreview(color: coverColorForKey(context, coverKey));
    }
    final bool whiteboard = type == 'whiteboard';
    return ExcludeSemantics(
      child: Container(
        width: AppLayout.docCardCoverWidth,
        height: AppLayout.docCardCoverHeight,
        decoration: BoxDecoration(
          color: whiteboard ? p.surface : p.accentSoft,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: p.border.withValues(alpha: 0.55)),
          boxShadow: context.cardShadow,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AppIcon(
              whiteboard ? AppIcons.dashboard : AppIcons.notes,
              size: 38,
              color: whiteboard ? p.textMuted : p.accent,
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(width: 44, height: 3, color: p.border),
            const SizedBox(height: 6),
            Container(width: 30, height: 3, color: p.border),
          ],
        ),
      ),
    );
  }
}
