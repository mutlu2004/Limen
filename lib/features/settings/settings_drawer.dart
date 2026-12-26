import 'package:x_notebook/core/ui_text.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/editor_system_bars.dart';
import '../../app/routes.dart';
import '../../app/ui_font.dart';
import '../../app/limen_theme.dart';
import '../../app/widgets/app_feedback.dart';
import '../../app/widgets/app_text_field.dart';
import '../../core/text/turkish.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/settings_repository.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/palette_keys.dart';
import '../../design_system/primitives.dart';
import '../templates/default_template_modal.dart';
import '../../design_system/app_icons.dart';

ThemeMode themeModeFromKey(String? key) {
  return switch (key) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

String themeKeyFromMode(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };
}

/// S19 — Hesap ve ayarlar sağ çekmecesi (M1 iskeleti + tema).
Future<void> showSettingsDrawer(BuildContext context) {
  return showAppSideDrawer<void>(
    context,
    builder: (BuildContext ctx) {
      return SizedBox(
        height: MediaQuery.sizeOf(ctx).height,
        child: AppSideDrawer(
          title: uiText('Hesap ve ayarlar'),
          onClose: () => Navigator.of(ctx).pop(),
          child: const SettingsPanel(),
        ),
      );
    },
  );
}

void _showInfoModal(
  BuildContext context, {
  required String title,
  required String body,
}) {
  showAppModal<void>(
    context,
    builder: (BuildContext modalContext) {
      final AppPalette p = modalContext.palette;
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: AppModalSurface(
            title: title,
            onClose: () => Navigator.of(modalContext).pop(),
            actions: <Widget>[
              AppButton(
                label: uiText('Tamam'),
                onPressed: () => Navigator.of(modalContext).pop(),
              ),
            ],
            child: Text(
              body,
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
}

/// S19 içeriği: yerel profil, görünüm/tema, kitaplık kısayolları, yardım/hakkında.
class SettingsPanel extends ConsumerWidget {
  const SettingsPanel({super.key});

  Future<void> _setTheme(
    BuildContext context,
    WidgetRef ref,
    ThemeMode mode,
  ) async {
    try {
      await ref
          .read(settingsRepositoryProvider)
          .update(AppSettingsPatch(theme: themeKeyFromMode(mode)));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(uiText('Tema kaydedilemedi. Tekrar dene.'))),
      );
    }
  }

  void _openTrash(BuildContext context) {
    final NavigatorState navigator = Navigator.of(context);
    final NavigatorState root = Navigator.of(context, rootNavigator: true);
    if (navigator.canPop()) navigator.pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      root.pushNamed(AppRoutes.trash);
    });
  }

  Future<void> _editProfile(
    BuildContext context,
    WidgetRef ref,
    AppSettingsRow settings,
  ) async {
    final _ProfileDraft? draft = await showAppModal<_ProfileDraft>(
      context,
      builder: (BuildContext modalContext) => _ProfileEditDialog(
        displayName: settings.displayName,
        avatarInitial: settings.avatarInitial,
      ),
    );
    if (draft == null || !context.mounted) return;
    try {
      await ref
          .read(settingsRepositoryProvider)
          .update(
            AppSettingsPatch(
              displayName: draft.displayName,
              avatarInitial: draft.avatarInitial,
            ),
          );
      if (context.mounted) showAppSnack(context, uiText('Profil güncellendi.'));
    } catch (_) {
      if (context.mounted) {
        showAppSnack(
          context,
          uiText('Profil güncellenemedi. Tekrar dene.'),
          error: true,
        );
      }
    }
  }

  Future<void> _manageDefaultTemplate(BuildContext context) async {
    final AppSettingsRow? saved = await showDefaultTemplateModal(context);
    if (saved != null && context.mounted) {
      showAppSnack(context, uiText('Varsayılan defter şablonu kaydedildi.'));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppPalette p = context.palette;
    final AsyncValue<AppSettingsRow> settingsAsync = ref.watch(
      settingsProvider,
    );
    final AsyncValue<List<TemplateRow>> templatesAsync = ref.watch(
      templatesProvider,
    );
    final AppSettingsRow? settings = settingsAsync.valueOrNull;
    final List<TemplateRow> templates =
        templatesAsync.valueOrNull ?? const <TemplateRow>[];

    if (settingsAsync.hasError && settings == null) {
      return AppEmptyState(
        icon: AppIcons.errorOutline,
        title: uiText('Ayarlar okunamadı'),
        message: uiText('Bu cihazdaki profil ve tercihler yüklenemedi.'),
        actionLabel: uiText('Tekrar dene'),
        onAction: () => ref.invalidate(settingsProvider),
      );
    }

    final String displayName =
        settings?.displayName ?? uiText('Yerel Kullanıcı');
    final String initial = (() {
      final String? custom = settings?.avatarInitial?.trim();
      if (custom != null && custom.isNotEmpty) {
        return upperTurkish(custom.characters.first);
      }
      if (displayName.trim().isEmpty) return 'Y';
      return upperTurkish(displayName.trim().characters.first);
    })();
    final ThemeMode themeMode = themeModeFromKey(settings?.theme);
    final font = ref.watch(uiFontsProvider);
    final style = ref.watch(limenThemeProvider);
    final String templateId = settings?.defaultTemplateId ?? 'kareli';
    final String templateName =
        templates
            .where((TemplateRow t) => t.id == templateId)
            .map((TemplateRow t) => uiText(t.name))
            .firstOrNull ??
        uiText('Kareli kağıt');
    final String coverLabel = coverLabelForKey(settings?.defaultCoverKey);
    final String paperLabel = paperColorLabelForKey(
      settings?.defaultPaperColor ?? 'yellow',
    );
    final String languageLabel = templateLanguageLabel(
      settings?.defaultLanguage ?? 'tr',
    );
    final String orientation = orientationLabel(
      settings?.defaultOrientation ?? 'portrait',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Tooltip(
          message: uiText('Profili düzenle'),
          child: Semantics(
            button: true,
            label: (isEnglish
                ? '$displayName, local profile, this device only. Edit profile'
                : '$displayName, yerel profil, yalnızca bu cihaz. Profili düzenle'),
            child: Material(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: settings == null
                    ? null
                    : () => _editProfile(context, ref, settings),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                focusColor: p.focus.withValues(alpha: 0.2),
                hoverColor: p.text.withValues(alpha: 0.04),
                child: ExcludeSemantics(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: p.accentSoft,
                          child: Text(
                            initial,
                            style: AppTypography.lg.copyWith(color: p.accent),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: p.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                uiText('Yerel profil · yalnızca bu cihaz'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.xs.copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: p.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        AppBadge(
                          label: uiText('Çevrimdışı'),
                          tone: AppBadgeTone.success,
                          icon: AppIcons.offline,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        AppMenuSectionLabel(uiText('Görünüm')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                uiText('Tema'),
                style: AppTypography.sm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                style == LimenTheme.classic
                    ? uiText('Açık, koyu veya cihazının sistem ayarı.')
                    : uiText(
                        'Klasik temaya dönünce önceki görünüm ayarın korunur.',
                      ),
                style: AppTypography.xs.copyWith(
                  fontWeight: FontWeight.w400,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final item in LimenTheme.values)
                    ChoiceChip(
                      showCheckmark: true,
                      avatar: CircleAvatar(
                        backgroundColor:
                            (item.palette ?? AppPalette.light).chrome,
                      ),
                      label: Text(item.label),
                      selected: style == item,
                      onSelected: (selected) async {
                        if (!selected) return;
                        try {
                          await ref
                              .read(limenThemeProvider.notifier)
                              .select(item);
                        } on FileSystemException {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(uiText('Tema kaydedilemedi.')),
                              ),
                            );
                          }
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (style == LimenTheme.classic)
                AppSegmentedControl<ThemeMode>(
                  semanticLabel: uiText('Tema seçimi'),
                  segments: <AppSegment<ThemeMode>>[
                    AppSegment<ThemeMode>(
                      value: ThemeMode.light,
                      label: uiText('Açık'),
                      icon: AppIcons.themeLight,
                    ),
                    AppSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      label: uiText('Koyu'),
                      icon: AppIcons.themeDark,
                    ),
                    AppSegment<ThemeMode>(
                      value: ThemeMode.system,
                      label: uiText('Sistem'),
                      icon: AppIcons.themeSystem,
                    ),
                  ],
                  selected: themeMode,
                  onChanged: (ThemeMode mode) => _setTheme(context, ref, mode),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (Theme.of(context).platform == TargetPlatform.android)
          AppMenuRow(
            icon: AppIcons.fitScreen,
            label: uiText('Editörde sistem çubuklarını gizle'),
            subtitle: uiText('Kenardan kaydırarak geçici olarak göster'),
            trailingText: ref.watch(hideEditorBarsProvider)
                ? (isEnglish ? 'On' : 'Açık')
                : uiText('Kapalı'),
            onTap: () async {
              try {
                await ref.read(hideEditorBarsProvider.notifier).toggle();
              } on FileSystemException {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(uiText('Tercih kaydedilemedi.'))),
                  );
                }
              }
            },
          ),
        AppMenuRow(
          icon: AppIcons.text,
          label: uiText('Yazı tipi'),
          subtitle: uiText('Uygulama arayüzü'),
          trailingText: font.label,
          showChevron: true,
          onTap: () async {
            final selected = await showDialog<UiFont>(
              context: context,
              builder: (dialog) => SimpleDialog(
                title: Text(uiText('Yazı tipi')),
                children: [
                  for (final choice in UiFont.values)
                    ListTile(
                      selected: choice == font,
                      title: Text(
                        choice.label,
                        style: AppTypography.body.copyWith(
                          fontFamily: choice.family,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        uiText('İğne, ışık, ölçü ve çizim • 0123456789'),
                        style: AppTypography.sm.copyWith(
                          fontFamily: choice.family,
                        ),
                      ),
                      trailing: choice == font ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(dialog, choice),
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, 12, 24, 4),
                    child: Text(
                      uiText('Notların ve PDF’lerin yazı tipi değişmez.'),
                    ),
                  ),
                ],
              ),
            );
            if (selected == null || !context.mounted) return;
            try {
              await ref.read(uiFontsProvider.notifier).select(selected);
            } catch (_) {
              if (context.mounted) {
                showAppSnack(
                  context,
                  uiText('Yazı tipi kaydedilemedi.'),
                  error: true,
                );
              }
            }
          },
        ),
        AppMenuRow(
          icon: AppIcons.translate,
          label: uiText('Uygulama dili'),
          subtitle: uiText('Arayüz dili'),
          trailingText: isEnglish ? 'English' : 'Türkçe',
          onTap: () async {
            final choice = await showDialog<String>(
              context: context,
              builder: (dialog) => SimpleDialog(
                title: Text(uiText('Uygulama dili')),
                children: [
                  for (final entry in const {
                    'tr': 'Türkçe',
                    'en': 'English',
                  }.entries)
                    ListTile(
                      title: Text(entry.value),
                      selected: entry.key == settings?.locale,
                      trailing: entry.key == settings?.locale
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.pop(dialog, entry.key),
                    ),
                ],
              ),
            );
            if (!context.mounted ||
                choice == null ||
                choice == settings?.locale) {
              return;
            }
            try {
              await ref
                  .read(settingsRepositoryProvider)
                  .update(AppSettingsPatch(locale: choice));
              if (context.mounted) Navigator.of(context).maybePop();
            } catch (_) {
              if (context.mounted) {
                showAppSnack(
                  context,
                  uiText('Tercih kaydedilemedi.'),
                  error: true,
                );
              }
            }
          },
        ),
        AppMenuSectionLabel(uiText('Kitaplık')),
        AppMenuRow(
          icon: AppIcons.book,
          label: uiText('Varsayılan defter şablonu'),
          subtitle:
              '$templateName · $coverLabel · $paperLabel · $languageLabel · $orientation',
          showChevron: true,
          onTap: () => _manageDefaultTemplate(context),
        ),
        AppMenuRow(
          icon: AppIcons.delete,
          label: uiText('Çöp kutusu'),
          subtitle: uiText('Silinen öğeleri geri al veya kalıcı olarak kaldır'),
          tone: AppIconTone.danger,
          showChevron: true,
          onTap: () => _openTrash(context),
        ),
        AppMenuSectionLabel(uiText('Yardım')),
        AppMenuRow(
          icon: AppIcons.help,
          label: uiText('Yardım'),
          subtitle: uiText('Kısa kullanım notları'),
          showChevron: true,
          onTap: () => _showInfoModal(
            context,
            title: uiText('Yardım'),
            body:
                '${uiText('• Defterlerin, klasörlerin ve ayarların bu cihazda saklanır.\n')}'
                '${uiText('• Bir kartın yıldızına dokunarak Sık Kullanılanlar\'a ekleyebilirsin.\n')}'
                '${uiText('• Çöpe attığın öğeleri geri alabilir ya da kalıcı olarak silebilirsin.\n')}'
                '${uiText('• Çöpteki öğeler 30 gün sonra otomatik olarak temizlenir.')}',
          ),
        ),
        AppMenuRow(
          icon: AppIcons.info,
          label: uiText('Hakkında'),
          subtitle: uiText('Sürüm ve çevrimdışı veri notu'),
          showChevron: true,
          onTap: () => _showInfoModal(
            context,
            title: uiText('Limen hakkında'),
            body:
                '${uiText('Limen 0.1.0 · kişisel, çevrimdışı not defteri.\n\n')}'
                '${uiText('Flutter ve yerel SQLite ile çalışır. Hesap, abonelik, bulut senkronizasyonu veya reklam yoktur.')}',
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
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
              AppIcon(AppIcons.lock, size: 18, color: p.textMuted),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  uiText(
                    'Veriler yalnızca bu cihazda kalır. Çıkış yapılacak bir hesap ya da sunucu yoktur.',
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

/// `/settings` rotası için tam sayfa sarmalayıcı (çekmeceyle aynı içerik).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                        uiText('Hesap ve ayarlar'),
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
                    child: const SettingsPanel(),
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

class _ProfileDraft {
  const _ProfileDraft({required this.displayName, required this.avatarInitial});

  final String displayName;
  final String avatarInitial;
}

class _ProfileEditDialog extends StatefulWidget {
  const _ProfileEditDialog({
    required this.displayName,
    required this.avatarInitial,
  });

  final String displayName;
  final String? avatarInitial;

  @override
  State<_ProfileEditDialog> createState() => _ProfileEditDialogState();
}

class _ProfileEditDialogState extends State<_ProfileEditDialog> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.displayName,
  );
  late final TextEditingController _initialController = TextEditingController(
    text: widget.avatarInitial ?? '',
  );
  String? _nameError;

  @override
  void dispose() {
    _nameController.dispose();
    _initialController.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = uiText('Görünen ad boş bırakılamaz.'));
      return;
    }
    final String rawInitial = _initialController.text.trim();
    final String initial = rawInitial.isEmpty
        ? upperTurkish(name.characters.first)
        : upperTurkish(rawInitial.characters.first);
    Navigator.of(context)
        .pop(_ProfileDraft(displayName: name, avatarInitial: initial));
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: AppModalSurface(
          title: uiText('Profili düzenle'),
          subtitle: uiText('Bu ad ve baş harf yalnızca bu cihazda saklanır.'),
          onClose: () => Navigator.of(context).pop(),
          actions: <Widget>[
            AppButton(
              label: uiText('Vazgeç'),
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(
              label: uiText('Kaydet'),
              icon: AppIcons.check,
              onPressed: _submit,
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AppTextField(
                key: const ValueKey<String>('profile-name-field'),
                label: uiText('Görünen ad'),
                controller: _nameController,
                textInputAction: TextInputAction.next,
                errorText: _nameError,
                onChanged: (_) {
                  if (_nameError != null) setState(() => _nameError = null);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                key: const ValueKey<String>('profile-initial-field'),
                label: uiText('Avatar baş harfi (isteğe bağlı)'),
                hintText: uiText('Adın ilk harfi kullanılır'),
                controller: _initialController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
