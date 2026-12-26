import 'package:x_notebook/core/ui_text.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/widgets/app_popover.dart';
import '../../data/models/editor_preferences.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'editor_controller.dart';
import 'editor_providers.dart';
import 'editor_state.dart';
import '../../design_system/app_icons.dart' as legacy;
import '../../design_system/icons/app_icons.dart';

/// S27 — Lasso seçenekleri: tür kartları (Serbest/Dikdörtgen) + 7 filtre.
Future<void> showLassoOptionsPopover(
  BuildContext context, {
  required BuildContext anchorContext,
  required EditorArgs args,
}) {
  return showAppPopover(
    context,
    anchorContext: anchorContext,
    width: AppLayout.editorPopoverWidth,
    alignEnd: false,
    direction: AppPopoverDirection.belowAnchor,
    showArrow: true,
    builder: (BuildContext popContext, VoidCallback dismiss) {
      return AppPopoverSurface(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Consumer(
          builder: (BuildContext context, WidgetRef ref, Widget? child) {
            final EditorState state = ref.watch(editorControllerProvider(args));
            final EditorController controller = ref.read(
              editorControllerProvider(args).notifier,
            );
            return Column(
              key: const ValueKey<String>('lasso-options'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  uiText('Lasso Seçimi'),
                  style: AppTypography.lg.copyWith(color: context.palette.text),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppMenuSectionLabel(uiText('Lasso türü')),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _LassoTypeCard(
                        key: const ValueKey<String>('lasso-type-freehand'),
                        label: uiText('Serbest'),
                        appIcon: AppIconId.lasso,
                        selected: state.lassoType == LassoType.freehand,
                        onTap: () =>
                            controller.setLassoType(LassoType.freehand),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: _LassoTypeCard(
                        key: const ValueKey<String>('lasso-type-rectangular'),
                        label: uiText('Dikdörtgen'),
                        icon: legacy.AppIcons.square,
                        selected: state.lassoType == LassoType.rectangular,
                        onTap: () =>
                            controller.setLassoType(LassoType.rectangular),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                AppMenuSectionLabel(uiText('Seçime dahil olanlar')),
                for (final String key in kLassoFilterKeys)
                  _CompactFilterToggle(
                    key: ValueKey<String>('lasso-filter-$key'),
                    label: kLassoFilterLabels[key] ?? key,
                    value: state.lassoFilter[key] ?? false,
                    onChanged: (bool value) =>
                        controller.setLassoFilter(key, value),
                  ),
              ],
            );
          },
        ),
      );
    },
  );
}

/// S27 — Lazer işaretçi seçenekleri: Nokta / Çizgi.
Future<void> showLaserOptionsPopover(
  BuildContext context, {
  required BuildContext anchorContext,
  required EditorArgs args,
}) {
  return showAppPopover(
    context,
    anchorContext: anchorContext,
    width: 328,
    alignEnd: true,
    direction: AppPopoverDirection.belowAnchor,
    showArrow: true,
    builder: (BuildContext popContext, VoidCallback dismiss) {
      return AppPopoverSurface(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Consumer(
          builder: (BuildContext context, WidgetRef ref, Widget? child) {
            final EditorState state = ref.watch(editorControllerProvider(args));
            final EditorController controller = ref.read(
              editorControllerProvider(args).notifier,
            );
            return Column(
              key: const ValueKey<String>('laser-options'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  uiText('Lazer İşaretçi'),
                  style: AppTypography.lg.copyWith(color: context.palette.text),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _LaserModeCard(
                        key: const ValueKey<String>('laser-mode-dot'),
                        label: uiText('Nokta'),
                        mode: LaserMode.dot,
                        selected: state.laserMode == LaserMode.dot,
                        onTap: () {
                          controller.setTool(EditorTool.laser);
                          controller.setLaserMode(LaserMode.dot);
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: _LaserModeCard(
                        key: const ValueKey<String>('laser-mode-line'),
                        label: uiText('Çizgi'),
                        mode: LaserMode.line,
                        selected: state.laserMode == LaserMode.line,
                        onTap: () {
                          controller.setTool(EditorTool.laser);
                          controller.setLaserMode(LaserMode.line);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );
    },
  );
}

class _LassoTypeCard extends StatelessWidget {
  const _LassoTypeCard({
    super.key,
    required this.label,
    this.appIcon,
    this.icon,
    required this.selected,
    required this.onTap,
  }) : assert(appIcon != null || icon != null);

  final String label;
  final AppIconId? appIcon;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? p.surfaceRaised : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          focusColor: p.focus.withValues(alpha: 0.18),
          hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: selected ? p.accent : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (appIcon != null)
                  AppIcon(appIcon!, size: 20, color: p.text, active: selected)
                else
                  legacy.AppIcon(icon, size: 24, color: p.text),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  label,
                  style: AppTypography.sm.copyWith(
                    color: p.text,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactFilterToggle extends StatelessWidget {
  const _CompactFilterToggle({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      container: true,
      toggled: value,
      label: (isEnglish ? '$label filter' : '$label filtresi'),
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onChanged(!value),
            borderRadius: BorderRadius.circular(AppRadii.sm),
            focusColor: p.focus.withValues(alpha: 0.18),
            hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        label,
                        style: AppTypography.sm.copyWith(
                          color: p.text,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Switch(
                      value: value,
                      onChanged: onChanged,
                      thumbColor: WidgetStateProperty.resolveWith<Color?>((
                        Set<WidgetState> states,
                      ) {
                        return states.contains(WidgetState.selected)
                            ? p.onAccent
                            : p.bg;
                      }),
                      trackColor: WidgetStateProperty.resolveWith<Color?>((
                        Set<WidgetState> states,
                      ) {
                        return states.contains(WidgetState.selected)
                            ? p.accent
                            : p.surface;
                      }),
                      trackOutlineColor:
                          WidgetStateProperty.resolveWith<Color?>((
                            Set<WidgetState> states,
                          ) {
                            return states.contains(WidgetState.selected)
                                ? p.accent
                                : p.borderInput;
                          }),
                      overlayColor: WidgetStatePropertyAll<Color>(
                        p.accent.withValues(alpha: 0.12),
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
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

class _LaserModeCard extends StatelessWidget {
  const _LaserModeCard({
    super.key,
    required this.label,
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final LaserMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: (isEnglish ? 'Laser: $label' : 'Lazer: $label'),
      child: Material(
        color: selected ? p.surfaceRaised : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          focusColor: p.focus.withValues(alpha: 0.18),
          hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
          child: Container(
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: selected ? p.accent : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                SizedBox(
                  width: 36,
                  height: 24,
                  child: CustomPaint(
                    painter: _LaserPreviewPainter(mode: mode, color: p.danger),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  label,
                  style: AppTypography.sm.copyWith(
                    color: p.text,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LaserPreviewPainter extends CustomPainter {
  const _LaserPreviewPainter({required this.mode, required this.color});

  final LaserMode mode;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (mode == LaserMode.dot) {
      final Offset center = size.center(Offset.zero);
      canvas.drawCircle(
        center,
        7,
        Paint()..color = color.withValues(alpha: 0.22),
      );
      canvas.drawCircle(
        center,
        3.5,
        Paint()..color = color.withValues(alpha: 0.85),
      );
      return;
    }
    final Path path = Path()..moveTo(4, size.height * 0.7);
    path.quadraticBezierTo(
      size.width * 0.35,
      size.height * 0.1,
      size.width * 0.55,
      size.height * 0.55,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height * 0.95,
      size.width - 4,
      size.height * 0.35,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    final double angle = math.pi / 4;
    canvas.save();
    canvas.translate(size.width - 5, size.height * 0.35);
    canvas.rotate(angle);
    canvas.drawLine(
      Offset.zero,
      const Offset(-5, 0),
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LaserPreviewPainter oldDelegate) {
    return oldDelegate.mode != mode || oldDelegate.color != color;
  }
}
