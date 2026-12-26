import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_icon_types.dart';

/// Kalem, kement, vurgulayıcı, bant ve şekil araçlarını çizer.
bool paintToolIcon(
  Canvas canvas,
  AppIconId id,
  Paint stroke,
  Paint fill,
  Paint accentFill,
) {
  switch (id) {
    case AppIconId.lasso:
      const cx = 11.5;
      const cy = 10.5;
      const rx = 7.4;
      const ry = 5.4;
      const segments = 10;
      for (int i = 0; i < segments; i++) {
        final a0 = (i / segments) * 2 * math.pi;
        final a1 = ((i + 0.58) / segments) * 2 * math.pi;
        final p0 = Offset(cx + rx * math.cos(a0), cy + ry * math.sin(a0));
        final p1 = Offset(cx + rx * math.cos(a1), cy + ry * math.sin(a1));
        canvas.drawLine(p0, p1, stroke);
      }
      canvas.drawCircle(const Offset(14.0, 16.0), 1.6, stroke);
      canvas.drawLine(
        const Offset(15.2, 17.2),
        const Offset(18.5, 20.5),
        stroke,
      );
      return true;

    case AppIconId.pen:
      final body = Path()
        ..moveTo(4.0, 20.0)
        ..lineTo(5.6, 14.8)
        ..lineTo(16.4, 4.0)
        ..lineTo(20.0, 7.6)
        ..lineTo(9.2, 18.4)
        ..close();
      canvas.drawPath(body, accentFill);
      canvas.drawPath(body, stroke);
      canvas.drawLine(
        const Offset(14.0, 6.4),
        const Offset(17.6, 10.0),
        stroke,
      );
      return true;

    case AppIconId.fountainPen:
      final nib = Path()
        ..moveTo(4.0, 20.0)
        ..lineTo(6.8, 12.2)
        ..lineTo(14.4, 9.6)
        ..lineTo(11.8, 17.2)
        ..close();
      final barrel = Path()
        ..moveTo(11.8, 10.4)
        ..lineTo(16.8, 4.0)
        ..lineTo(20.0, 7.2)
        ..lineTo(13.6, 12.2);
      canvas.drawPath(nib, accentFill);
      canvas.drawPath(nib, stroke);
      canvas.drawPath(barrel, stroke);
      canvas.drawLine(const Offset(4.5, 19.5), const Offset(9.8, 14.2), stroke);
      canvas.drawCircle(const Offset(10.3, 13.7), 1.0, fill);
      return true;

    case AppIconId.ballpointPen:
      final tip = Path()
        ..moveTo(4.2, 19.8)
        ..lineTo(6.4, 15.0)
        ..lineTo(9.0, 17.6)
        ..close();
      final shaft = Path()
        ..moveTo(6.4, 15.0)
        ..lineTo(15.6, 5.8)
        ..lineTo(18.2, 8.4)
        ..lineTo(9.0, 17.6);
      final clip = Path()
        ..moveTo(14.4, 4.6)
        ..lineTo(17.2, 3.6)
        ..lineTo(20.4, 6.8)
        ..lineTo(19.4, 9.6);
      canvas.drawPath(tip, fill);
      canvas.drawPath(shaft, stroke);
      canvas.drawPath(clip, stroke);
      return true;

    case AppIconId.brushPen:
      final handle = Path()
        ..moveTo(9.6, 12.4)
        ..lineTo(17.2, 4.0)
        ..lineTo(20.0, 6.8)
        ..lineTo(11.6, 14.4)
        ..close();
      final bristle = Path()
        ..moveTo(9.6, 12.4)
        ..quadraticBezierTo(6.0, 13.0, 4.2, 19.8)
        ..quadraticBezierTo(11.0, 18.0, 11.6, 14.4);
      canvas.drawPath(bristle, accentFill);
      canvas.drawPath(handle, stroke);
      canvas.drawPath(bristle, stroke);
      return true;

    case AppIconId.pencil:
      canvas.save();
      canvas.translate(12, 12);
      canvas.rotate(-math.pi / 4);
      final pencil = Path()
        ..moveTo(-12, 0)
        ..lineTo(-5, -3.4)
        ..lineTo(9, -3.4)
        ..quadraticBezierTo(11, -3.4, 11, -1.4)
        ..lineTo(11, 1.4)
        ..quadraticBezierTo(11, 3.4, 9, 3.4)
        ..lineTo(-5, 3.4)
        ..close();
      canvas.drawRect(const Rect.fromLTRB(6, -3, 10, 3), accentFill);
      canvas.drawPath(pencil, stroke);
      canvas.drawPath(
        Path()
          ..moveTo(-12, 0)
          ..lineTo(-8, -1.9)
          ..lineTo(-8, 1.9)
          ..close(),
        fill,
      );
      canvas.drawLine(const Offset(-5, -3.4), const Offset(-5, 3.4), stroke);
      canvas.drawLine(const Offset(6, -3.4), const Offset(6, 3.4), stroke);
      canvas.drawLine(const Offset(-5, 0), const Offset(6, 0), stroke);
      canvas.restore();
      return true;

    case AppIconId.highlighter:
      final body = Path()
        ..moveTo(7.4, 13.0)
        ..lineTo(15.2, 4.2)
        ..lineTo(19.8, 8.8)
        ..lineTo(11.0, 16.6)
        ..close();
      final chisel = Path()
        ..moveTo(7.4, 13.0)
        ..lineTo(4.5, 17.8)
        ..lineTo(7.6, 19.5)
        ..lineTo(11.0, 16.6);
      canvas.drawPath(body, accentFill);
      canvas.drawPath(body, stroke);
      canvas.drawPath(chisel, stroke);
      canvas.drawLine(
        const Offset(4.0, 20.4),
        const Offset(19.5, 20.4),
        stroke,
      );
      return true;

    case AppIconId.tape:
      final strip = Path()
        ..moveTo(3.5, 13.2)
        ..lineTo(13.2, 3.5)
        ..lineTo(20.5, 10.8)
        ..lineTo(10.8, 20.5)
        ..close();
      canvas.drawPath(strip, accentFill);
      canvas.drawPath(strip, stroke);
      canvas.drawLine(const Offset(7.4, 9.3), const Offset(14.7, 16.6), stroke);
      canvas.drawLine(
        const Offset(10.0, 6.7),
        const Offset(17.3, 14.0),
        stroke,
      );
      return true;

    case AppIconId.shapes:
      final tri = Path()
        ..moveTo(11.2, 3.6)
        ..lineTo(16.6, 12.6)
        ..lineTo(5.8, 12.6)
        ..close();
      const sq = Rect.fromLTWH(4.0, 13.4, 6.8, 6.8);
      canvas.drawPath(tri, accentFill);
      canvas.drawPath(tri, stroke);
      canvas.drawRect(sq, stroke);
      canvas.drawCircle(const Offset(16.8, 16.8), 3.4, stroke);
      return true;

    default:
      return false;
  }
}
