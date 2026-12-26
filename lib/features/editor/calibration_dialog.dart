import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/units/paper_units.dart';
import '../../design_system/app_icons.dart';
import '../../design_system/app_tokens.dart';
import '../../design_system/primitives.dart';
import 'calibration_reference.dart';
import 'display_calibration.dart';

/// Kalibrasyon penceresinde gösterilecek fiziksel referans türü.
enum CalibrationReference { card, ruler }

/// "Gerçek Boyut Kalibrasyonu (1:1 A4)" penceresini açar.
///
/// Kullanıcı ekrandaki kartı (85,6 mm) veya 10 cm cetveli gerçek bir kart /
/// cetvelle karşılaştırıp sürgüyü eşleştirir. "Kaydet" seçilen `pxPerMm`
/// değerini kalıcı olarak SQLite'a yazar. Kaydedilirse `true` döner.
Future<bool> showDisplayCalibrationDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final bool? saved = await showAppModal<bool>(
    context,
    builder: (BuildContext modalContext) {
      return _CalibrationDialog(
        initialPxPerMm: ref.read(pxPerMmProvider),
        onSave: (double value) =>
            ref.read(pxPerMmProvider.notifier).save(value),
      );
    },
  );
  return saved ?? false;
}

class _CalibrationDialog extends StatefulWidget {
  const _CalibrationDialog({
    required this.initialPxPerMm,
    required this.onSave,
  });

  final double initialPxPerMm;
  final Future<void> Function(double pxPerMm) onSave;

  @override
  State<_CalibrationDialog> createState() => _CalibrationDialogState();
}

class _CalibrationDialogState extends State<_CalibrationDialog> {
  late double _pxPerMm;
  CalibrationReference _reference = CalibrationReference.card;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pxPerMm = clampPxPerMm(widget.initialPxPerMm);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_pxPerMm);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = uiText('Kalibrasyon kaydedilemedi. Lütfen tekrar dene.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double a4WidthPx = kA4WidthMm * _pxPerMm;

    return AppModalSurface(
      key: const ValueKey<String>('calibration-dialog'),
      title: uiText('Gerçek Boyut Kalibrasyonu (1:1 A4)'),
      maxWidth: 640,
      onClose: _saving ? null : () => Navigator.of(context).pop(false),
      actions: <Widget>[
        AppButton(
          key: const ValueKey<String>('calibration-cancel'),
          label: uiText('Vazgeç'),
          variant: AppButtonVariant.secondary,
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
        ),
        AppButton(
          key: const ValueKey<String>('calibration-save'),
          label: uiText('Kaydet'),
          loading: _saving,
          onPressed: _saving ? null : _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '${uiText('Standart banka/kimlik kartını (85.6 mm) veya cetvelin 10 cm\'ini ')}'
            '${uiText('ekrana daya, sürgüyle tam eşleştir.')}',
            style: AppTypography.sm.copyWith(
              color: p.text,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: _ReferenceTab(
                  key: const ValueKey<String>('calibration-reference-card-tab'),
                  label: uiText('Kart (85,6 mm)'),
                  icon: AppIcons.crop,
                  selected: _reference == CalibrationReference.card,
                  onTap: () =>
                      setState(() => _reference = CalibrationReference.card),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _ReferenceTab(
                  key: const ValueKey<String>(
                    'calibration-reference-ruler-tab',
                  ),
                  label: uiText('Cetvel (10 cm)'),
                  icon: AppIcons.ruler,
                  selected: _reference == CalibrationReference.ruler,
                  onTap: () =>
                      setState(() => _reference = CalibrationReference.ruler),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: p.border),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: _reference == CalibrationReference.card
                  ? CalibrationCardReference(pxPerMm: _pxPerMm)
                  : CalibrationRulerReference(pxPerMm: _pxPerMm),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: 2,
            children: <Widget>[
              Text(
                '1 mm = ${_pxPerMm.toStringAsFixed(2)} px',
                key: const ValueKey<String>('calibration-px-per-mm'),
                style: AppTypography.sm.copyWith(
                  color: p.text,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              Text(
                (isEnglish
                    ? 'A4 width ≈ ${a4WidthPx.round()} px'
                    : 'A4 genişliği ≈ ${a4WidthPx.round()} px'),
                key: const ValueKey<String>('calibration-a4-width-px'),
                style: AppTypography.xs.copyWith(color: p.textMuted),
              ),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: p.accent,
              inactiveTrackColor: p.textMuted.withValues(alpha: 0.35),
              thumbColor: p.accent,
              overlayColor: p.accent.withValues(alpha: 0.14),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
              showValueIndicator: ShowValueIndicator.never,
            ),
            child: Slider(
              key: const ValueKey<String>('calibration-slider'),
              value: _pxPerMm.clamp(kMinPxPerMm, kMaxPxPerMm),
              min: kMinPxPerMm,
              max: kMaxPxPerMm,
              divisions: ((kMaxPxPerMm - kMinPxPerMm) / 0.05).round(),
              onChanged: _saving
                  ? null
                  : (double value) => setState(() => _pxPerMm = value),
            ),
          ),
          Text(
            '${(isEnglish ? 'Default: 160 dpi (≈ ${kDefaultPxPerMm.toStringAsFixed(2)} px/mm). ' : 'Varsayılan: 160 dpi (≈ ${kDefaultPxPerMm.toStringAsFixed(2)} px/mm). ')}'
            '${uiText('Kalibrasyon yalnızca bu cihazda saklanır.')}',
            style: AppTypography.xs.copyWith(color: p.textMuted),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _error!,
              key: const ValueKey<String>('calibration-error'),
              style: AppTypography.xs.copyWith(color: p.danger),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReferenceTab extends StatelessWidget {
  const _ReferenceTab({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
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
        color: selected ? p.accentSoft : p.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(color: selected ? p.accent : p.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(icon, size: 17, color: selected ? p.accent : p.textMuted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.xs.copyWith(
                      color: selected ? p.accent : p.text,
                      fontWeight: FontWeight.w600,
                    ),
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
