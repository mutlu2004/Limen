import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../data/models/editor_preferences.dart';
import '../../design_system/app_tokens.dart';
import 'editor_rail_actions.dart';
import 'editor_rail_common.dart';
import 'editor_state.dart';
import 'rail_panel_controls.dart';
import '../../design_system/icons/app_icons.dart';

/// Silgi kartı: mod seçimi (Standart Silgi / Darbe Silgisi + Hassas / Tüm
/// çizgi) ve gelişmiş ayarlar (filtreler, otomatik seçim kaldırma, sayfayı
/// temizleme). [view] ile yalnız mod ya da yalnız gelişmiş bölüm gösterilir.
class EraserPanelCard extends StatelessWidget {
  const EraserPanelCard({
    super.key,
    required this.state,
    required this.width,
    required this.view,
    required this.actions,
  });

  final EditorState state;
  final double width;
  final EraserPanelView view;
  final EditorRailActions actions;

  static String modeTitle(EraserMode mode) => switch (mode) {
    EraserMode.precision => uiText('Hassas Silgi'),
    EraserMode.standard => uiText('Standart Silgi'),
    EraserMode.stroke => uiText('Tüm Çizgi'),
    EraserMode.dab => uiText('Darbe Silgisi'),
  };

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool showModes = view != EraserPanelView.advanced;
    final bool showAdvanced = view != EraserPanelView.mode;
    return Semantics(
      container: true,
      label: uiText('Silgi seçenekleri'),
      child: RailPanelSurface(
        key: const ValueKey<String>('eraser-panel-card'),
        width: width,
        padding: const EdgeInsets.fromLTRB(20, 16, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RailPanelTitle(
              showModes
                  ? modeTitle(state.eraserMode)
                  : uiText('Gelişmiş Ayarlar'),
            ),
            const SizedBox(height: 8),
            if (showModes) ...<Widget>[
              _modeTiles(p),
              const SizedBox(height: 4),
              Text(
                uiText('İz bırakmadan etkili silme'),
                textAlign: TextAlign.center,
                style: AppTypography.xs.copyWith(color: p.textMuted),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  _ModeChip(
                    key: const ValueKey<String>('eraser-mode-precision'),
                    label: uiText('Hassas'),
                    selected: state.eraserMode == EraserMode.precision,
                    onTap: () =>
                        actions.onEraserModeChanged(EraserMode.precision),
                  ),
                  const SizedBox(width: 6),
                  _ModeChip(
                    key: const ValueKey<String>('eraser-mode-standard-chip'),
                    label: uiText('Standart'),
                    selected: state.eraserMode == EraserMode.standard,
                    onTap: () =>
                        actions.onEraserModeChanged(EraserMode.standard),
                  ),
                  const SizedBox(width: 6),
                  _ModeChip(
                    key: const ValueKey<String>('eraser-mode-stroke'),
                    label: uiText('Tüm çizgi'),
                    selected: state.eraserMode == EraserMode.stroke,
                    onTap: () => actions.onEraserModeChanged(EraserMode.stroke),
                  ),
                ],
              ),
            ],
            if (showModes && showAdvanced) const RailDivider(margin: 12),
            if (showAdvanced) ...<Widget>[
              if (showModes) ...<Widget>[
                Text(
                  uiText('Gelişmiş Ayarlar'),
                  style: AppTypography.lg.copyWith(
                    color: p.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              PanelCaption(uiText('SİLGİ FİLTRESİ'), letterSpacing: 0.4),
              const SizedBox(height: 2),
              for (final String key in kEraserFilterKeys)
                _FilterRow(
                  key: ValueKey<String>('eraser-filter-$key'),
                  label: kEraserFilterLabels[key] ?? key,
                  icon: _filterIcon(key),
                  value: state.eraserFilter.contains(key),
                  onChanged: (bool enabled) =>
                      actions.onEraserFilterChanged(key, enabled),
                ),
              const SizedBox(height: 4),
              Text(
                uiText('Silgi, listede devre dışı bırakılan araçları silmez.'),
                style: AppTypography.xs.copyWith(
                  color: p.textMuted,
                  height: 1.45,
                ),
              ),
              const RailDivider(margin: 10),
              _FilterRow(
                key: const ValueKey<String>('eraser-auto-deselect'),
                label: uiText('Seçimi otomatik kaldır'),
                value: state.eraserAutoDeselect,
                onChanged: actions.onEraserAutoDeselectChanged,
              ),
              const SizedBox(height: 2),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const ValueKey<String>('eraser-clear-page'),
                  onTap: actions.onClearPage,
                  borderRadius: BorderRadius.circular(8),
                  focusColor: p.focus.withValues(alpha: 0.16),
                  hoverColor: p.danger.withValues(alpha: 0.06),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 38),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      uiText('Sayfayı Temizle'),
                      style: AppTypography.sm.copyWith(
                        fontSize: 15,
                        color: p.danger,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _modeTiles(AppPalette p) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _EraserModeTile(
            key: const ValueKey<String>('eraser-mode-standard'),
            label: uiText('Standart Silgi'),
            icon: AppIconId.eraser,
            selected: state.eraserMode == EraserMode.standard,
            onTap: () => actions.onEraserModeChanged(EraserMode.standard),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _EraserModeTile(
            key: const ValueKey<String>('eraser-mode-dab'),
            label: uiText('Darbe Silgisi'),
            icon: AppIconId.strokeEraser,
            selected: state.eraserMode == EraserMode.dab,
            onTap: () => actions.onEraserModeChanged(EraserMode.dab),
          ),
        ),
      ],
    );
  }

  static AppIconId _filterIcon(String key) => switch (key) {
    'pen' => AppIconId.pen,
    'pencil' => AppIconId.pencil,
    'highlighter' => AppIconId.highlighter,
    'tape' => AppIconId.tape,
    _ => AppIconId.pen,
  };
}

class _EraserModeTile extends StatelessWidget {
  const _EraserModeTile({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final AppIconId icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: selected ? p.surfaceRaised : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            focusColor: p.focus.withValues(alpha: 0.18),
            hoverColor: p.text.withValues(alpha: context.isDark ? 0.08 : 0.04),
            child: Container(
              height: 96,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? p.border : Colors.transparent,
                ),
                boxShadow: selected
                    ? <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  AppIcon(icon, size: 20, color: p.text, active: selected),
                  const SizedBox(height: 6),
                  // Dar sütun, referanstaki gibi "Standart / Silgi" ve
                  // "Darbe / Silgisi" biçiminde iki satıra sarar.
                  SizedBox(
                    width: 66,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: AppTypography.sm.copyWith(
                        fontSize: 15,
                        height: 1.25,
                        color: p.text,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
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
        color: selected ? p.accentSoft : p.surfaceRaised,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? p.accent : p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          focusColor: p.focus.withValues(alpha: 0.18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            child: Text(
              label,
              style: AppTypography.xs.copyWith(
                color: selected ? p.accent : p.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    super.key,
    required this.label,
    this.icon,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final AppIconId? icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(8),
        focusColor: p.focus.withValues(alpha: 0.16),
        hoverColor: p.text.withValues(alpha: context.isDark ? 0.06 : 0.03),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            children: <Widget>[
              if (icon != null) ...<Widget>[
                AppIcon(icon!, size: 20, color: p.text, active: value),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.sm.copyWith(
                    fontSize: 15,
                    color: p.text,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              PanelSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
