import 'package:flutter/material.dart';

import '../../../design_system/app_tokens.dart';

/// Hızlı araç tekeri yardımcı panellerinin ortak yüzeyi.
class RadialPanelShell extends StatelessWidget {
  const RadialPanelShell({super.key, required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
        boxShadow: context.popShadow,
      ),
      child: child,
    );
  }
}

/// Panel başlığı ve isteğe bağlı sağdaki durum etiketi.
Widget radialPanelHeader(
  BuildContext context,
  String title, {
  String? trailing,
}) {
  final AppPalette p = context.palette;
  return Row(
    children: <Widget>[
      Expanded(
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.xs.copyWith(
            color: p.text,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      if (trailing != null)
        Text(
          trailing,
          style: AppTypography.xs.copyWith(
            color: p.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
    ],
  );
}
