import 'package:flutter/material.dart';

import 'app_icon_types.dart';

/// Üst çubuk ve gezinme ikonlarını çizer.
bool paintNavIcon(
  Canvas canvas,
  AppIconId id,
  Paint stroke,
  Paint fill,
  Paint accentFill,
) {
  switch (id) {
    case AppIconId.newTab:
      canvas.drawLine(const Offset(4, 12), const Offset(20, 12), stroke);
      canvas.drawLine(const Offset(12, 4), const Offset(12, 20), stroke);
      return true;
    case AppIconId.closeTab:
      canvas.drawLine(const Offset(6, 6), const Offset(18, 18), stroke);
      canvas.drawLine(const Offset(6, 18), const Offset(18, 6), stroke);
      return true;
    case AppIconId.chevronDown:
      canvas.drawPath(
        Path()
          ..moveTo(5, 8.5)
          ..lineTo(12, 15.5)
          ..lineTo(19, 8.5),
        stroke,
      );
      return true;
    case AppIconId.home:
      final roof = Path()
        ..moveTo(3.5, 10.5)
        ..lineTo(12.0, 3.5)
        ..lineTo(20.5, 10.5);
      final body = Path()
        ..moveTo(5.5, 9.2)
        ..lineTo(5.5, 20.0)
        ..lineTo(18.5, 20.0)
        ..lineTo(18.5, 9.2);
      final door = Rect.fromLTWH(10.0, 14.0, 4.0, 6.0);
      canvas.drawRect(door, accentFill);
      canvas.drawPath(body, stroke);
      canvas.drawPath(roof, stroke);
      canvas.drawRect(door, stroke);
      return true;

    case AppIconId.sidebar:
      const outer = Rect.fromLTWH(3.0, 4.0, 18.0, 16.0);
      const pane = Rect.fromLTWH(3.0, 4.0, 5.8, 16.0);
      canvas.drawRect(pane, accentFill);
      canvas.drawRect(outer, stroke);
      canvas.drawLine(const Offset(8.8, 4.0), const Offset(8.8, 20.0), stroke);
      canvas.drawLine(const Offset(4.8, 8.2), const Offset(7.0, 8.2), stroke);
      canvas.drawLine(const Offset(4.8, 11.4), const Offset(7.0, 11.4), stroke);
      canvas.drawLine(const Offset(4.8, 14.6), const Offset(7.0, 14.6), stroke);
      return true;

    case AppIconId.search:
      canvas.drawCircle(const Offset(10.6, 10.6), 6.2, accentFill);
      canvas.drawCircle(const Offset(10.6, 10.6), 6.2, stroke);
      canvas.drawLine(
        const Offset(15.2, 15.2),
        const Offset(20.4, 20.4),
        stroke,
      );
      return true;

    case AppIconId.undo:
      final arrow = Path()
        ..moveTo(8.2, 5.5)
        ..lineTo(4.0, 9.5)
        ..lineTo(8.2, 13.5);
      final shaft = Path()
        ..moveTo(4.4, 9.5)
        ..lineTo(14.5, 9.5)
        ..arcToPoint(
          const Offset(14.5, 19.0),
          radius: const Radius.circular(4.75),
          clockwise: true,
        )
        ..lineTo(9.0, 19.0);
      canvas.drawPath(shaft, stroke);
      canvas.drawPath(arrow, stroke);
      return true;

    case AppIconId.redo:
      final arrow = Path()
        ..moveTo(15.8, 5.5)
        ..lineTo(20.0, 9.5)
        ..lineTo(15.8, 13.5);
      final shaft = Path()
        ..moveTo(19.6, 9.5)
        ..lineTo(9.5, 9.5)
        ..arcToPoint(
          const Offset(9.5, 19.0),
          radius: const Radius.circular(4.75),
          clockwise: false,
        )
        ..lineTo(15.0, 19.0);
      canvas.drawPath(shaft, stroke);
      canvas.drawPath(arrow, stroke);
      return true;

    case AppIconId.newPage:
      final page = Path()
        ..moveTo(5.0, 3.2)
        ..lineTo(14.5, 3.2)
        ..lineTo(19.0, 7.7)
        ..lineTo(19.0, 20.8)
        ..lineTo(5.0, 20.8)
        ..close();
      final fold = Path()
        ..moveTo(14.5, 3.2)
        ..lineTo(14.5, 7.7)
        ..lineTo(19.0, 7.7);
      canvas.drawPath(page, stroke);
      canvas.drawPath(fold, stroke);
      canvas.drawLine(
        const Offset(12.0, 11.2),
        const Offset(12.0, 17.2),
        stroke,
      );
      canvas.drawLine(
        const Offset(9.0, 14.2),
        const Offset(15.0, 14.2),
        stroke,
      );
      return true;

    case AppIconId.share:
      final tray = Path()
        ..moveTo(4.5, 13.5)
        ..lineTo(4.5, 20.0)
        ..lineTo(19.5, 20.0)
        ..lineTo(19.5, 13.5);
      final head = Path()
        ..moveTo(8.0, 8.0)
        ..lineTo(12.0, 3.8)
        ..lineTo(16.0, 8.0);
      canvas.drawPath(tray, stroke);
      canvas.drawLine(
        const Offset(12.0, 4.2),
        const Offset(12.0, 15.2),
        stroke,
      );
      canvas.drawPath(head, stroke);
      return true;

    case AppIconId.more:
      canvas.drawRect(const Rect.fromLTWH(4.8, 11.0, 2.0, 2.0), fill);
      canvas.drawRect(const Rect.fromLTWH(11.0, 11.0, 2.0, 2.0), fill);
      canvas.drawRect(const Rect.fromLTWH(17.2, 11.0, 2.0, 2.0), fill);
      return true;

    default:
      return false;
  }
}
