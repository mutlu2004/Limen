import 'package:flutter/material.dart';
import 'app_icon_types.dart';

/// Silgi modları ve diğer editör yardımcı araçlarını çizer.
bool paintExtraIcon(
  Canvas canvas,
  AppIconId id,
  Paint stroke,
  Paint fill,
  Paint accentFill,
) {
  switch (id) {
    case AppIconId.eraser:
      final body = Path()
        ..moveTo(4.0, 15.6)
        ..lineTo(13.2, 5.2)
        ..lineTo(20.0, 11.2)
        ..lineTo(12.2, 19.8)
        ..lineTo(7.4, 19.8)
        ..close();
      canvas.drawPath(body, accentFill);
      canvas.drawPath(body, stroke);
      canvas.drawLine(const Offset(9.2, 9.8), const Offset(15.8, 15.8), stroke);
      canvas.drawLine(const Offset(12.2, 19.8), const Offset(20.2, 19.8), stroke);
      return true;

    case AppIconId.strokeEraser:
      final body = Path()
        ..moveTo(4.0, 14.8)
        ..lineTo(12.4, 5.4)
        ..lineTo(18.6, 11.0)
        ..lineTo(11.6, 18.8)
        ..lineTo(7.2, 18.8)
        ..close();
      canvas.drawPath(body, stroke);
      canvas.drawLine(const Offset(8.8, 9.6), const Offset(14.8, 15.0), stroke);
      // Kesilen darbe çizgisi
      canvas.drawLine(const Offset(14.8, 19.4), const Offset(20.4, 19.4), stroke);
      canvas.drawLine(const Offset(16.2, 16.4), const Offset(20.2, 20.4), stroke);
      canvas.drawLine(const Offset(20.2, 16.4), const Offset(16.2, 20.4), stroke);
      return true;

    case AppIconId.eraserSettings:
      canvas.drawLine(const Offset(4.0, 6.8), const Offset(20.0, 6.8), stroke);
      canvas.drawLine(const Offset(4.0, 12.0), const Offset(20.0, 12.0), stroke);
      canvas.drawLine(const Offset(4.0, 17.2), const Offset(20.0, 17.2), stroke);
      canvas.drawRect(const Rect.fromLTWH(7.0, 5.0, 3.6, 3.6), fill);
      canvas.drawRect(const Rect.fromLTWH(14.0, 10.2, 3.6, 3.6), fill);
      canvas.drawRect(const Rect.fromLTWH(8.8, 15.4, 3.6, 3.6), fill);
      return true;

    case AppIconId.text:
      canvas.drawLine(const Offset(5.0, 5.2), const Offset(19.0, 5.2), stroke);
      canvas.drawLine(const Offset(5.0, 5.2), const Offset(5.0, 7.4), stroke);
      canvas.drawLine(const Offset(19.0, 5.2), const Offset(19.0, 7.4), stroke);
      canvas.drawLine(const Offset(12.0, 5.2), const Offset(12.0, 19.2), stroke);
      canvas.drawLine(const Offset(8.8, 19.2), const Offset(15.2, 19.2), stroke);
      return true;

    case AppIconId.sticker:
      final card = Path()
        ..moveTo(4.0, 4.0)
        ..lineTo(20.0, 4.0)
        ..lineTo(20.0, 14.5)
        ..lineTo(14.5, 20.0)
        ..lineTo(4.0, 20.0)
        ..close();
      final peel = Path()
        ..moveTo(14.5, 20.0)
        ..lineTo(14.5, 14.5)
        ..lineTo(20.0, 14.5);
      canvas.drawPath(card, stroke);
      canvas.drawPath(peel, accentFill);
      canvas.drawPath(peel, stroke);
      canvas.drawCircle(const Offset(9.2, 9.4), 1.0, fill);
      canvas.drawCircle(const Offset(14.4, 9.4), 1.0, fill);
      final smile = Path()
        ..moveTo(9.0, 12.8)
        ..quadraticBezierTo(11.8, 14.8, 14.2, 12.8);
      canvas.drawPath(smile, stroke);
      return true;

    case AppIconId.image:
      const frame = Rect.fromLTWH(3.5, 4.5, 17.0, 15.0);
      final mountain = Path()
        ..moveTo(3.8, 17.5)
        ..lineTo(9.2, 11.4)
        ..lineTo(13.2, 15.4)
        ..lineTo(16.0, 12.6)
        ..lineTo(20.2, 17.5);
      canvas.drawRect(frame, stroke);
      canvas.drawCircle(const Offset(8.5, 8.6), 1.5, stroke);
      canvas.drawPath(mountain, stroke);
      return true;

    case AppIconId.stickyNote:
      final note = Path()
        ..moveTo(4.2, 4.2)
        ..lineTo(19.8, 4.2)
        ..lineTo(19.8, 15.2)
        ..lineTo(15.2, 19.8)
        ..lineTo(4.2, 19.8)
        ..close();
      final fold = Path()
        ..moveTo(15.2, 19.8)
        ..lineTo(15.2, 15.2)
        ..lineTo(19.8, 15.2);
      canvas.drawPath(note, accentFill);
      canvas.drawPath(note, stroke);
      canvas.drawPath(fold, stroke);
      canvas.drawLine(const Offset(7.4, 9.0), const Offset(16.4, 9.0), stroke);
      canvas.drawLine(const Offset(7.4, 12.6), const Offset(13.2, 12.6), stroke);
      return true;

    case AppIconId.laser:
      canvas.drawLine(const Offset(4.2, 19.8), const Offset(12.8, 11.2), stroke);
      canvas.drawCircle(const Offset(15.2, 8.8), 1.5, fill);
      canvas.drawLine(const Offset(15.2, 3.6), const Offset(15.2, 5.6), stroke);
      canvas.drawLine(const Offset(20.4, 8.8), const Offset(18.4, 8.8), stroke);
      canvas.drawLine(const Offset(19.0, 5.0), const Offset(17.6, 6.4), stroke);
      canvas.drawLine(const Offset(11.4, 5.0), const Offset(12.8, 6.4), stroke);
      canvas.drawLine(const Offset(19.0, 12.6), const Offset(17.6, 11.2), stroke);
      return true;

    case AppIconId.ruler:
      final bar = Path()
        ..moveTo(3.6, 15.4)
        ..lineTo(15.4, 3.6)
        ..lineTo(20.4, 8.6)
        ..lineTo(8.6, 20.4)
        ..close();
      canvas.drawPath(bar, accentFill);
      canvas.drawPath(bar, stroke);
      canvas.drawLine(const Offset(13.0, 6.0), const Offset(14.8, 7.8), stroke);
      canvas.drawLine(const Offset(10.5, 8.5), const Offset(12.0, 10.0), stroke);
      canvas.drawLine(const Offset(8.0, 11.0), const Offset(9.8, 12.8), stroke);
      canvas.drawLine(const Offset(5.5, 13.5), const Offset(7.0, 15.0), stroke);
      return true;

    case AppIconId.mic:
      final capsule = RRect.fromRectAndRadius(
        const Rect.fromLTWH(9.2, 3.6, 5.6, 9.6),
        const Radius.circular(2.8),
      );
      canvas.drawRRect(capsule, accentFill);
      canvas.drawRRect(capsule, stroke);
      final cradle = Path()
        ..moveTo(6.4, 11.2)
        ..arcToPoint(
          const Offset(17.6, 11.2),
          radius: const Radius.circular(5.6),
          clockwise: false,
        );
      canvas.drawPath(cradle, stroke);
      canvas.drawLine(const Offset(12.0, 16.8), const Offset(12.0, 20.2), stroke);
      canvas.drawLine(const Offset(8.6, 20.2), const Offset(15.4, 20.2), stroke);
      return true;

    default:
      return false;
  }
}
