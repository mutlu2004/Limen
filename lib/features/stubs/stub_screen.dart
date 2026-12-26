import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import '../../design_system/app_icons.dart';

/// Envanterdeki henüz yapılmamış ekranlar için yönlendirmeli yer tutucu.
class StubScreen extends StatelessWidget {
  const StubScreen({super.key, required this.screenId, required this.title});

  final String screenId;
  final String title;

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
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.lg.copyWith(color: p.text),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.border),
            Expanded(
              child: AppEmptyState(
                icon: AppIcons.construction,
                title: '$screenId · $title',
                message: uiText(
                  'Bu bölüm sonraki yapı taşında gelecek. Şimdilik kitaplığa dönebilirsin.',
                ),
                actionLabel: uiText('Kitaplığa dön'),
                onAction: () =>
                    Navigator.of(context)
                        .popUntil((Route<dynamic> route) => route.isFirst),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
