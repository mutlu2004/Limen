import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/units/paper_units.dart';

/// Sayfa arka planı: 18 tohum şablonun tüm desenleri.
///
/// Desenler gerçek A4 (210 mm × 297 mm) oranına göre milimetre cinsinden
/// ölçeklenir: kareli şablon 5 mm, çizgili şablonlar 7 mm aralıklıdır.
class PaperPainter extends CustomPainter {
  const PaperPainter({
    required this.paperStyle,
    required this.paperColor,
    required this.lineColor,
  });

  final String paperStyle;
  final Color paperColor;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paperColor);

    // A4 genişliği (210 mm) tuval genişliğine eşlendiğinde 1 mm'lik çizim birimi.
    final double mm = size.width / kA4WidthMm;
    final double unit = mm * 8.75;
    final double lineWidth = math.max(0.75, size.width / 600.0);
    final Paint line = Paint()
      ..color = lineColor
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    final Paint fill = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    void horizontal(double spacing, {double from = 0, double to = 1}) {
      for (double y = spacing; y < size.height; y += spacing) {
        canvas.drawLine(
          Offset(size.width * from, y),
          Offset(size.width * to, y),
          line,
        );
      }
    }

    void vertical(double spacing, {double from = 0, double to = 1}) {
      for (double x = spacing; x < size.width; x += spacing) {
        canvas.drawLine(
          Offset(x, size.height * from),
          Offset(x, size.height * to),
          line,
        );
      }
    }

    void grid(double spacing) {
      vertical(spacing);
      horizontal(spacing);
    }

    void dotGrid(double spacing) {
      final double radius = math.max(0.8, lineWidth * 0.9);
      for (double y = spacing; y < size.height; y += spacing) {
        for (double x = spacing; x < size.width; x += spacing) {
          canvas.drawCircle(Offset(x, y), radius, fill);
        }
      }
    }

    void box(double left, double top, double width, double height) {
      canvas.drawRect(Rect.fromLTWH(left, top, width, height), line);
    }

    void stave(
      double top,
      int lines,
      double gap, {
      double from = 0,
      double to = 1,
    }) {
      for (int i = 0; i < lines; i++) {
        final double y = top + i * gap;
        if (y >= size.height) break;
        canvas.drawLine(
          Offset(size.width * from, y),
          Offset(size.width * to, y),
          line,
        );
      }
    }

    switch (paperStyle) {
      case 'blank':
        break;
      case 'dotted':
        dotGrid(unit);
        break;
      case 'narrow_lined':
        horizontal(kLinedSpacingMm * mm);
        break;
      case 'wide_lined':
        horizontal(kLinedSpacingMm * mm);
        break;
      case 'grid':
        grid(kGridSpacingMm * mm);
        break;
      case 'cornell':
        horizontal(kLinedSpacingMm * mm);
        canvas.drawLine(
          Offset(size.width * 0.25, 0),
          Offset(size.width * 0.25, size.height),
          line,
        );
        canvas.drawLine(
          Offset(0, size.height * 0.18),
          Offset(size.width, size.height * 0.18),
          line,
        );
        break;
      case 'legal':
        horizontal(kLinedSpacingMm * mm);
        canvas.drawLine(
          Offset(size.width * 0.16, 0),
          Offset(size.width * 0.16, size.height),
          line,
        );
        canvas.drawLine(
          Offset(size.width * 0.12, 0),
          Offset(size.width * 0.12, size.height),
          Paint()
            ..color = lineColor.withValues(alpha: 0.55)
            ..strokeWidth = lineWidth,
        );
        break;
      case 'single_col':
        horizontal(unit * 0.9);
        vertical(size.width * 0.1);
        break;
      case 'single_col_mixed':
        horizontal(unit * 0.9);
        vertical(size.width / 3);
        vertical(size.width * 2 / 3);
        break;
      case 'three_col':
        vertical(size.width / 3);
        vertical(size.width * 2 / 3);
        horizontal(unit);
        break;
      case 'accounting':
        horizontal(unit * 0.8);
        for (final double fraction in <double>[0.08, 0.38, 0.62, 0.82]) {
          final double x = size.width * fraction;
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
        }
        canvas.drawLine(
          Offset(0, size.height * 0.12),
          Offset(size.width, size.height * 0.12),
          line,
        );
        break;
      case 'monthly_planner_b':
        box(
          size.width * 0.05,
          size.height * 0.04,
          size.width * 0.9,
          size.height * 0.07,
        );
        for (int i = 1; i < 7; i++) {
          final double x = size.width * (0.05 + 0.9 * i / 7);
          canvas.drawLine(
            Offset(x, size.height * 0.11),
            Offset(x, size.height * 0.94),
            line,
          );
        }
        for (int i = 0; i < 6; i++) {
          final double y = size.height * (0.11 + 0.83 * i / 6);
          canvas.drawLine(
            Offset(size.width * 0.05, y),
            Offset(size.width * 0.95, y),
            line,
          );
        }
        break;
      case 'monthly_planner_c':
        box(
          size.width * 0.05,
          size.height * 0.04,
          size.width * 0.9,
          size.height * 0.07,
        );
        horizontal(unit * 1.55, from: 0.05, to: 0.95);
        for (double y = unit * 1.55; y < size.height * 0.94; y += unit * 1.55) {
          box(size.width * 0.08, y + unit * 0.2, unit * 0.55, unit * 0.55);
        }
        break;
      case 'todo':
        for (double y = unit * 1.2; y < size.height * 0.94; y += unit * 1.6) {
          box(size.width * 0.07, y, unit * 0.8, unit * 0.8);
          canvas.drawLine(
            Offset(size.width * 0.07 + unit * 1.2, y + unit * 0.8),
            Offset(size.width * 0.95, y + unit * 0.8),
            line,
          );
        }
        break;
      case 'weekly_planner_a':
        box(
          size.width * 0.05,
          size.height * 0.04,
          size.width * 0.9,
          size.height * 0.07,
        );
        for (int i = 0; i < 7; i++) {
          final double top = size.height * (0.13 + 0.81 * i / 7);
          final double bottom = size.height * (0.13 + 0.81 * (i + 1) / 7);
          canvas.drawLine(
            Offset(size.width * 0.05, bottom),
            Offset(size.width * 0.95, bottom),
            line,
          );
          box(
            size.width * 0.08,
            top + (bottom - top) * 0.28,
            unit * 0.5,
            unit * 0.5,
          );
          canvas.drawLine(
            Offset(size.width * 0.2, top + (bottom - top) * 0.5),
            Offset(size.width * 0.9, top + (bottom - top) * 0.5),
            line,
          );
        }
        break;
      case 'guitar_notes':
        for (int group = 0; group < 3; group++) {
          final double top = size.height * (0.08 + group * 0.31);
          stave(top, 6, unit * 0.42, from: 0.06, to: 0.94);
          for (final double fraction in <double>[0.24, 0.5, 0.76]) {
            final double x = size.width * fraction;
            canvas.drawLine(
              Offset(x, top),
              Offset(x, top + unit * 0.42 * 5),
              line,
            );
          }
        }
        break;
      case 'guitar_lesson':
        for (int group = 0; group < 2; group++) {
          final double top = size.height * (0.07 + group * 0.47);
          stave(top, 6, unit * 0.42, from: 0.06, to: 0.94);
          for (int bar = 1; bar < 3; bar++) {
            final double x = size.width * (0.06 + 0.88 * bar / 3);
            canvas.drawLine(
              Offset(x, top),
              Offset(x, top + unit * 0.42 * 5),
              line,
            );
          }
          final double chordTop = top + unit * 0.42 * 5 + unit * 0.5;
          for (int chord = 0; chord < 4; chord++) {
            final double left = size.width * (0.08 + chord * 0.22);
            final double boxSize = unit * 1.7;
            box(left, chordTop, boxSize, boxSize);
            for (int i = 1; i < 4; i++) {
              final double x = left + boxSize * i / 4;
              canvas.drawLine(
                Offset(x, chordTop),
                Offset(x, chordTop + boxSize),
                line,
              );
            }
            for (int i = 1; i < 4; i++) {
              final double y = chordTop + boxSize * i / 4;
              canvas.drawLine(Offset(left, y), Offset(left + boxSize, y), line);
            }
          }
        }
        break;
      case 'music_sheet':
        for (int group = 0; group < 4; group++) {
          final double top = size.height * (0.07 + group * 0.23);
          stave(top, 5, unit * 0.42, from: 0.06, to: 0.94);
          for (int bar = 1; bar < 4; bar++) {
            final double x = size.width * (0.06 + 0.88 * bar / 4);
            canvas.drawLine(
              Offset(x, top),
              Offset(x, top + unit * 0.42 * 4),
              line,
            );
          }
        }
        break;
      default:
        grid(kGridSpacingMm * mm);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant PaperPainter oldDelegate) {
    return oldDelegate.paperStyle != paperStyle ||
        oldDelegate.paperColor != paperColor ||
        oldDelegate.lineColor != lineColor;
  }
}
