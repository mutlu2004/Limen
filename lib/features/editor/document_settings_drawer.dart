import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/widgets/app_feedback.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/settings_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'toolbar_customization_dialog.dart';
import '../../design_system/app_icons.dart';

/// S26 — Belge ayarları sağ çekmecesi.
Future<void> showDocumentSettingsDrawer(BuildContext context) {
  return showAppSideDrawer<void>(
    context,
    builder: (BuildContext ctx) {
      return SizedBox(
        height: MediaQuery.sizeOf(ctx).height,
        child: AppSideDrawer(
          title: uiText('Belge ayarları'),
          backLabel: uiText('Geri'),
          onBack: () => Navigator.of(ctx).pop(),
          onClose: () => Navigator.of(ctx).pop(),
          child: const DocumentSettingsPanel(),
        ),
      );
    },
  );
}

/// Çekmece ve `/document-settings` rotasının ortak içeriği.
class DocumentSettingsPanel extends ConsumerWidget {
  const DocumentSettingsPanel({super.key});

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    AppSettingsPatch patch,
  ) async {
    try {
      await ref.read(settingsRepositoryProvider).update(patch);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(
          context,
          uiText('Ayar kaydedilemedi. Tekrar dene.'),
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette p = context.palette;
    final AsyncValue<AppSettingsRow> settingsAsync = ref.watch(
      settingsProvider,
    );
    final AppSettingsRow? settings = settingsAsync.valueOrNull;

    if (settingsAsync.hasError && settings == null) {
      return AppEmptyState(
        icon: AppIcons.errorOutline,
        title: uiText('Ayarlar okunamadı'),
        message: uiText('Belge tercihleri bu cihazdan okunamadı.'),
        actionLabel: uiText('Tekrar dene'),
        onAction: () => ref.invalidate(settingsProvider),
      );
    }
    if (settings == null) {
      return Semantics(
        label: uiText('Belge ayarları yükleniyor'),
        liveRegion: true,
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < 3; i++) ...<Widget>[
                Container(
                  height: 12,
                  width: 96,
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                ),
                Container(
                  height: 64,
                  margin: const EdgeInsets.only(bottom: AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppMenuSectionLabel(uiText('Hızlı sürdür')),
        AppToggleRow(
          key: const ValueKey<String>('quick-resume-toggle'),
          title: uiText('Bıraktığın yerden devam et'),
          description: uiText(
            'Bu seçenek açıkken uygulama son kullandığın belge ve sayfayla başlar.',
          ),
          value: settings.quickResume == 1,
          onChanged: (bool value) =>
              _update(context, ref, AppSettingsPatch(quickResume: value)),
        ),
        const SizedBox(height: AppSpacing.md),
        AppMenuSectionLabel(uiText('Araç çubuğu')),
        AppMenuRow(
          key: const ValueKey<String>('document-toolbar-customize-row'),
          icon: AppIcons.tune,
          label: uiText('Araç çubuğunu özelleştirme'),
          subtitle: uiText('Görünen araçları seç ve sırala'),
          showChevron: true,
          onTap: () => openToolbarCustomization(context, ref),
        ),
        const SizedBox(height: AppSpacing.md),
        AppMenuSectionLabel(uiText('Sekmeler')),
        AppToggleRow(
          key: const ValueKey<String>('open-as-tabs-toggle'),
          title: uiText('Belgeleri sekme olarak aç'),
          description: uiText(
            'Bu seçenek açıkken her belge üst çubukta ayrı bir sekmede açılır.',
          ),
          value: settings.openAsTabs == 1,
          onChanged: (bool value) =>
              _update(context, ref, AppSettingsPatch(openAsTabs: value)),
        ),
        const SizedBox(height: AppSpacing.xl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: p.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppIcon(AppIcons.info, size: 18, color: p.textMuted),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  uiText(
                    'Bu tercihler uygulama genelindedir; belgenin içeriğini değiştirmez.',
                  ),
                  style: AppTypography.xs.copyWith(
                    fontWeight: FontWeight.w400,
                    color: p.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// `/document-settings` rotası için tam sayfa sarmalayıcı.
class DocumentSettingsScreen extends StatelessWidget {
  const DocumentSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            SizedBox(
              height: AppLayout.tabBarHeight,
              child: Row(
                children: <Widget>[
                  const SizedBox(width: AppSpacing.xs),
                  AppIconButton(
                    icon: AppIcons.arrowLeft,
                    tooltip: uiText('Geri'),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        uiText('Belge ayarları'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.lg.copyWith(color: p.text),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ),
            ),
            Divider(height: 1, color: p.border),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: const DocumentSettingsPanel(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
