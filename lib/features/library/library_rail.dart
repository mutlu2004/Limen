import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../settings/settings_drawer.dart';
import 'library_section.dart';
import '../../design_system/app_icons.dart';

/// Kitaplık yan rayı: Belgeler, Sık kullanılanlar, Çöp ve Ayarlar.
class LibraryRail extends StatelessWidget {
  const LibraryRail({super.key, this.selected = LibrarySection.documents});

  final LibrarySection selected;

  void _openSection(
    BuildContext context,
    LibrarySection section,
    String route,
  ) {
    final ScaffoldState? scaffold = Scaffold.maybeOf(context);
    if (selected == section) {
      if (scaffold?.isDrawerOpen ?? false) {
        scaffold?.closeDrawer();
        return;
      }
      if (section == LibrarySection.documents) {
        Navigator.of(context).popUntil((Route<dynamic> r) => r.isFirst);
      }
      return;
    }
    if (scaffold?.isDrawerOpen ?? false) {
      scaffold?.closeDrawer();
    }
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      color: p.surface,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.md,
            ),
            child: Semantics(
              header: true,
              child: Text(
                'Limen',
                style: AppTypography.lg.copyWith(color: p.text),
              ),
            ),
          ),
          AppRailItem(
            icon: AppIcons.folder,
            label: uiText('Belgeler'),
            selected: selected == LibrarySection.documents,
            onTap: () => _openSection(
              context,
              LibrarySection.documents,
              AppRoutes.library,
            ),
          ),
          const SizedBox(height: 2),
          AppRailItem(
            icon: AppIcons.star,
            label: uiText('Sık kullanılanlar'),
            selected: selected == LibrarySection.favorites,
            onTap: () => _openSection(
              context,
              LibrarySection.favorites,
              AppRoutes.favorites,
            ),
          ),
          const SizedBox(height: 2),
          AppRailItem(
            icon: AppIcons.delete,
            label: uiText('Çöp'),
            selected: selected == LibrarySection.trash,
            onTap: () =>
                _openSection(context, LibrarySection.trash, AppRoutes.trash),
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: p.border),
          const SizedBox(height: AppSpacing.sm),
          AppRailItem(
            icon: AppIcons.settings,
            label: uiText('Ayarlar'),
            selected: false,
            onTap: () => showSettingsDrawer(context),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Text(
              uiText('Tüm veriler bu cihazda kalır.'),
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
