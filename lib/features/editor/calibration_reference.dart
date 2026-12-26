import 'package:x_notebook/core/ui_text.dart';
import 'package:flutter/material.dart';

import '../../design_system/app_tokens.dart';

/// Ekranda gerçek boyutta gösterilen referans kart (85,6 mm × 53,98 mm).
///
/// Genişlik/yükseklik mantıksal piksel olarak `mm × pxPerMm` hesaplanır;
/// kullanıcı fiziksel kartını ekrana dayayıp sürgüyle eşleştirir.
class CalibrationCardReference extends StatelessWidget {
  const CalibrationCardReference({super.key, required this.pxPerMm});

  final double pxPerMm;

  static const double widthMm = 85.6;
  static const double heightMm = 53.98;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double height = heightMm * pxPerMm;
    return Container(
      key: const ValueKey<String>('calibration-reference-card'),
      width: widthMm * pxPerMm,
      height: height,
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(height * 0.06),
        border: Border.all(color: p.accent, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        uiText('85,6 mm'),
        style: AppTypography.sm.copyWith(
          color: p.accent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Ekranda 100 mm (10 cm) uzunluğunda cetvel referansı.
class CalibrationRulerReference extends StatelessWidget {
  const CalibrationRulerReference({super.key, required this.pxPerMm});

  final double pxPerMm;

  static const double widthMm = 100.0;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox(
      key: const ValueKey<String>('calibration-reference-ruler'),
      width: widthMm * pxPerMm,
      height: 58,
      child: CustomPaint(
        painter: _RulerReferencePainter(
          color: p.text,
          accent: p.accent,
          pxPerMm: pxPerMm,
        ),
      ),
    );
  }
}

/// 100 mm'lik cetvel: her mm kısa, her 5 mm orta, her 10 mm (1 cm) uzun çentik.
class _RulerReferencePainter extends CustomPainter {
  const _RulerReferencePainter({
    required this.color,
    required this.accent,
    required this.pxPerMm,
  });

  final Color color;
  final Color accent;
  final double pxPerMm;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint base = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final double top = size.height * 0.42;
    canvas.drawLine(Offset(0, top), Offset(size.width, top), base);
    for (int mm = 0; mm <= 100; mm++) {
      final double x = (mm * pxPerMm).clamp(0.0, size.width);
      final bool major = mm % 10 == 0;
      final bool mid = mm % 5 == 0;
      final double tick = major ? 24 : (mid ? 17 : 10);
      final Paint tickPaint = Paint()
        ..color = major ? accent : color
        ..strokeWidth = major ? 2 : 1.2;
      canvas.drawLine(Offset(x, top - tick), Offset(x, top), tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RulerReferencePainter oldDelegate) =>
      oldDelegate.pxPerMm != pxPerMm ||
      oldDelegate.color != color ||
      oldDelegate.accent != accent;
}
