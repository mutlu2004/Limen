import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/database/app_database.dart';
import '../../data/models/object_content.dart';

const List<String> _fontFallback = <String>['Roboto', 'Segoe UI', 'sans-serif'];

const TextStyle kStickyNoteTextStyle = TextStyle(
  fontFamily: 'Inter',
  fontFamilyFallback: _fontFallback,
  fontSize: 15,
  height: 1.35,
  fontWeight: FontWeight.w500,
  color: Color(0xFF2B2A26),
);

TextStyle textBoxTextStyle(TextBoxContent content) {
  final Color color = Color(content.color);
  return TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: _fontFallback,
    fontSize: content.fontSize,
    height: 1.3,
    fontWeight: content.bold ? FontWeight.w700 : FontWeight.w400,
    fontStyle: content.italic ? FontStyle.italic : FontStyle.normal,
    decoration: content.underline ? TextDecoration.underline : TextDecoration.none,
    decorationColor: color,
    color: color,
  );
}

TextAlign textAlignFromKey(String align) {
  switch (align) {
    case 'center':
      return TextAlign.center;
    case 'right':
      return TextAlign.right;
    default:
      return TextAlign.left;
  }
}

/// `text` nesnesini sayfa koordinatlarında çizer.
void paintTextBoxObject(
  Canvas canvas,
  PageObjectRow row,
  TextBoxContent content, {
  bool paintText = true,
}) {
  if (!paintText || content.text.isEmpty) return;
  final TextStyle style = textBoxTextStyle(content);
  final double boxWidth = math.max(8, row.width);
  final TextPainter painter = TextPainter(
    text: TextSpan(text: content.text, style: style),
    textAlign: textAlignFromKey(content.align),
    textDirection: TextDirection.ltr,
    maxLines: 40,
  )..layout(minWidth: boxWidth, maxWidth: boxWidth);
  canvas.save();
  canvas.clipRect(Rect.fromLTWH(row.x, row.y, row.width, row.height));
  final int? highlight = content.highlightColor;
  if (highlight != null) {
    final Rect highlightRect = Rect.fromLTWH(
      row.x - 2,
      row.y - 1,
      boxWidth + 4,
      painter.height + 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(highlightRect, const Radius.circular(3)),
      Paint()..color = Color(highlight).withValues(alpha: 0.45),
    );
  }
  painter.paint(canvas, Offset(row.x, row.y));
  if (content.pinned) {
    _paintPinBadge(
      canvas,
      Offset(row.x + row.width - 10, row.y + 10),
    );
  }
  canvas.restore();
}

void _paintPinBadge(Canvas canvas, Offset center) {
  canvas.drawCircle(
    center,
    7,
    Paint()..color = const Color(0xFF2563A6),
  );
  canvas.drawCircle(center, 2.4, Paint()..color = Colors.white);
  canvas.drawCircle(
    center,
    7,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2,
  );
}

/// `sticky` nesnesinin zeminini (ve istenirse metnini) çizer. Çocuk çizgiler
/// çağıran tarafından notun içine kırpılarak ayrıca boyanır.
void paintStickyNoteObject(
  Canvas canvas,
  PageObjectRow row,
  StickyNoteContent content, {
  bool paintText = true,
}) {
  final Rect rect = Rect.fromLTWH(row.x, row.y, row.width, row.height);
  final StickyColorOption option = stickyColorOption(content.colorKey);
  final Color fill = Color(option.argb);
  final RRect rrect = RRect.fromRectAndRadius(
    rect,
    const Radius.circular(6),
  );
  // Hafif kâğıt gölgesi + alt çizgi.
  canvas.drawRRect(
    rrect.shift(const Offset(1.5, 2.5)),
    Paint()..color = const Color(0x2E000000),
  );
  canvas.drawRRect(
    rrect,
    Paint()
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        <Color>[fill, Color.lerp(fill, Colors.black, 0.06)!],
      ),
  );
  canvas.drawRRect(
    rrect,
    Paint()
      ..color = Color.lerp(fill, Colors.black, 0.18)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );
  if (!paintText || content.text.isEmpty) return;
  final TextPainter painter = TextPainter(
    text: TextSpan(text: content.text, style: kStickyNoteTextStyle),
    textDirection: TextDirection.ltr,
    maxLines: 12,
  )..layout(maxWidth: math.max(8, row.width - 24));
  canvas.save();
  canvas.clipRect(rect.deflate(8));
  painter.paint(canvas, Offset(row.x + 12, row.y + 12));
  canvas.restore();
}

/// `image` nesnesini kırpma dikdörtgeniyle çizer; görsel henüz yüklenmediyse
/// (veya dosya yoksa) yer tutucu gösterir.
void paintImageObject(
  Canvas canvas,
  PageObjectRow row,
  ImageContent content,
  ui.Image? image,
) {
  final Rect dst = Rect.fromLTWH(row.x, row.y, row.width, row.height);
  final RRect rrect = RRect.fromRectAndRadius(dst, const Radius.circular(4));
  canvas.save();
  canvas.clipRRect(rrect);
  if (image != null) {
    final Rect src = Rect.fromLTWH(
      content.crop.x * image.width,
      content.crop.y * image.height,
      content.crop.width * image.width,
      content.crop.height * image.height,
    );
    final Paint paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(255, 255, 255, content.opacity.clamp(0.0, 1.0));
    canvas.drawImageRect(image, src, dst, paint);
  } else {
    canvas.drawRect(dst, Paint()..color = const Color(0xFFE3DFD8));
    final Offset center = dst.center;
    final double icon = math.min(dst.width, dst.height) * 0.34;
    final Path mountain = Path()
      ..moveTo(center.dx - icon, center.dy + icon * 0.6)
      ..lineTo(center.dx - icon * 0.25, center.dy - icon * 0.2)
      ..lineTo(center.dx + icon * 0.1, center.dy + icon * 0.25)
      ..lineTo(center.dx + icon * 0.45, center.dy - icon * 0.1)
      ..lineTo(center.dx + icon, center.dy + icon * 0.6)
      ..close();
    canvas.drawPath(mountain, Paint()..color = const Color(0xFF9B958C));
    canvas.drawCircle(
      Offset(center.dx + icon * 0.55, center.dy - icon * 0.45),
      icon * 0.2,
      Paint()..color = const Color(0xFF9B958C),
    );
  }
  canvas.restore();
  canvas.drawRRect(
    rrect,
    Paint()
      ..color = const Color(0x33000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );
}

/// `element` (çıkartma / GIF) nesnesini çizer.
void paintElementObject(
  Canvas canvas,
  PageObjectRow row,
  ElementContent content, {
  double phase = 0,
}) {
  paintElementArt(
    canvas,
    Rect.fromLTWH(row.x, row.y, row.width, row.height),
    content.elementKey,
    phase: phase,
    animated: content.isGif,
  );
}

// ---------------------------------------------------------------------------
// Çıkartma / GIF çizimleri (100×100 yerel koordinat; tamamı kendi çizimimiz)
// ---------------------------------------------------------------------------

const Color _ink = Color(0xFF2B2A26);
const Color _yellow = Color(0xFFF6C84C);
const Color _orange = Color(0xFFFF9F43);
const Color _red = Color(0xFFE5534B);
const Color _pink = Color(0xFFFF8FB1);
const Color _blue = Color(0xFF5B8DEF);
const Color _sky = Color(0xFF9AD0FF);
const Color _green = Color(0xFF5DBB63);
const Color _mint = Color(0xFF7FE3D2);
const Color _purple = Color(0xFF9B7EDE);
const Color _white = Color(0xFFFFFFFF);
const Color _cream = Color(0xFFFFF3D6);
const Color _brown = Color(0xFF9C6B4E);

Paint _fill(Color color) => Paint()..color = color;
Paint _stroke(Color color, [double width = 3]) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void paintElementArt(
  Canvas canvas,
  Rect rect,
  String elementKey, {
  double phase = 0,
  bool animated = false,
}) {
  canvas.save();
  canvas.translate(rect.left, rect.top);
  canvas.scale(rect.width / 100, rect.height / 100);
  final double t = animated ? phase * 2 * math.pi : 0;
  switch (elementKey) {
    case 'gulen-yuz':
      _smiley(canvas);
    case 'ziplayan-yuz':
      _animatedSmiley(canvas, t);
    case 'hayalet':
      _ghost(canvas);
    case 'mantar':
      _mushroom(canvas);
    case 'kedi':
      _cat(canvas);
    case 'yildiz':
      _star(canvas, 50, 52, 36);
    case 'dolan-yildiz':
      _animatedStar(canvas, t);
    case 'kalp':
      _heart(canvas, 50, 50, 36);
    case 'nabiz-kalp':
      _animatedHeart(canvas, t);
    case 'tac':
      _crown(canvas);
    case 'simsek':
      _bolt(canvas);
    case 'balon':
      _balloon(canvas);
    case 'bulut':
      _cloud(canvas, 0);
    case 'yagmur-bulut':
      _rainCloud(canvas, t);
    case 'gunes':
      _sun(canvas, 0, 1);
    case 'parlayan-gunes':
      _sun(canvas, t, 1);
    case 'ay':
      _moon(canvas);
    case 'cicek':
      _flower(canvas, 0);
    case 'sallanan-cicek':
      _flower(canvas, math.sin(t) * 0.14);
    case 'yaprak':
      _leaf(canvas);
    case 'kahve':
      _coffee(canvas);
    case 'kagit-ucak':
      _paperPlane(canvas);
    case 'gokkusagi':
      _rainbow(canvas);
    case 'roket':
      _rocket(canvas);
    case 'balik':
      _fish(canvas);
    case 'nota':
      _note(canvas);
    default:
      // Bilinmeyen anahtar: nötr yıldız yer tutucu.
      _star(canvas, 50, 52, 32);
  }
  canvas.restore();
}

void _smiley(Canvas canvas) {
  canvas.drawCircle(const Offset(50, 50), 36, _fill(_yellow));
  canvas.drawCircle(const Offset(50, 50), 36, _stroke(_ink));
  canvas.drawCircle(const Offset(37, 42), 4, _fill(_ink));
  canvas.drawCircle(const Offset(63, 42), 4, _fill(_ink));
  final Path smile = Path()
    ..moveTo(32, 58)
    ..quadraticBezierTo(50, 78, 68, 58);
  canvas.drawPath(smile, _stroke(_ink, 4));
}

void _animatedSmiley(Canvas canvas, double t) {
  final double hop = -8 * math.sin(t).abs();
  canvas.save();
  canvas.translate(0, hop);
  _smiley(canvas);
  canvas.restore();
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(50, 92), width: 36, height: 6),
    _fill(const Color(0x22000000)),
  );
}

void _ghost(Canvas canvas) {
  final Path body = Path()
    ..moveTo(24, 62)
    ..cubicTo(22, 22, 78, 22, 76, 62)
    ..lineTo(76, 84)
    ..quadraticBezierTo(68, 74, 60, 84)
    ..quadraticBezierTo(52, 74, 44, 84)
    ..quadraticBezierTo(36, 74, 24, 84)
    ..close();
  canvas.drawPath(body, _fill(const Color(0xFFF3F0FF)));
  canvas.drawPath(body, _stroke(_ink));
  canvas.drawOval(const Rect.fromLTWH(36, 46, 8, 11), _fill(_ink));
  canvas.drawOval(const Rect.fromLTWH(56, 46, 8, 11), _fill(_ink));
  canvas.drawOval(
    const Rect.fromLTWH(45, 65, 10, 7),
    _fill(const Color(0xFFFF8FB1)),
  );
}

void _mushroom(Canvas canvas) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(38, 50, 24, 34),
      const Radius.circular(9),
    ),
    _fill(_cream),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(38, 50, 24, 34),
      const Radius.circular(9),
    ),
    _stroke(_ink),
  );
  final Path cap = Path()
    ..moveTo(16, 52)
    ..cubicTo(16, 18, 84, 18, 84, 52)
    ..close();
  canvas.drawPath(cap, _fill(_red));
  canvas.drawPath(cap, _stroke(_ink));
  canvas.drawCircle(const Offset(34, 38), 6, _fill(_cream));
  canvas.drawCircle(const Offset(56, 31), 5, _fill(_cream));
  canvas.drawCircle(const Offset(67, 43), 4, _fill(_cream));
  canvas.drawCircle(const Offset(45, 66), 2.5, _fill(_ink));
  canvas.drawCircle(const Offset(55, 66), 2.5, _fill(_ink));
}

void _cat(Canvas canvas) {
  final Path head = Path()
    ..moveTo(28, 38)
    ..lineTo(33, 14)
    ..lineTo(46, 28)
    ..lineTo(54, 28)
    ..lineTo(67, 14)
    ..lineTo(72, 38)
    ..cubicTo(76, 72, 24, 72, 28, 38)
    ..close();
  canvas.drawPath(head, _fill(_orange));
  canvas.drawPath(head, _stroke(_ink));
  canvas.drawCircle(const Offset(40, 46), 3.5, _fill(_ink));
  canvas.drawCircle(const Offset(60, 46), 3.5, _fill(_ink));
  canvas.drawCircle(const Offset(50, 54), 3, _fill(const Color(0xFFFF8FB1)));
  canvas.drawLine(const Offset(24, 52), const Offset(6, 48), _stroke(_ink, 2.5));
  canvas.drawLine(const Offset(24, 58), const Offset(7, 62), _stroke(_ink, 2.5));
  canvas.drawLine(const Offset(76, 52), const Offset(94, 48), _stroke(_ink, 2.5));
  canvas.drawLine(const Offset(76, 58), const Offset(93, 62), _stroke(_ink, 2.5));
}

Path _starPath(double cx, double cy, double outer, {double innerRatio = 0.45}) {
  final double inner = outer * innerRatio;
  final Path path = Path();
  for (int i = 0; i < 10; i++) {
    final double radius = i.isEven ? outer : inner;
    final double angle = -math.pi / 2 + i * math.pi / 5;
    final Offset p = Offset(cx + radius * math.cos(angle), cy + radius * math.sin(angle));
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

void _star(Canvas canvas, double cx, double cy, double outer) {
  final Path path = _starPath(cx, cy, outer);
  canvas.drawPath(path, _fill(_yellow));
  canvas.drawPath(path, _stroke(_ink, 3.2));
}

void _animatedStar(Canvas canvas, double t) {
  canvas.save();
  canvas.translate(50, 50);
  canvas.rotate(t);
  final double scale = 1 + 0.08 * math.sin(t * 2);
  canvas.scale(scale);
  _star(canvas, 0, 0, 34);
  canvas.restore();
}

Path _heartPath(double cx, double cy, double size) {
  final double s = size;
  return Path()
    ..moveTo(cx, cy + s * 0.85)
    ..cubicTo(cx - s * 1.45, cy + s * 0.05, cx - s * 0.9, cy - s * 0.9, cx, cy - s * 0.3)
    ..cubicTo(cx + s * 0.9, cy - s * 0.9, cx + s * 1.45, cy + s * 0.05, cx, cy + s * 0.85)
    ..close();
}

void _heart(Canvas canvas, double cx, double cy, double size) {
  final Path path = _heartPath(cx, cy, size);
  canvas.drawPath(path, _fill(_red));
  canvas.drawPath(path, _stroke(_ink, 3));
}

void _animatedHeart(Canvas canvas, double t) {
  final double pulse = 1 + 0.14 * math.sin(t * 2).abs();
  canvas.save();
  canvas.translate(50, 52);
  canvas.scale(pulse);
  canvas.translate(-50, -52);
  _heart(canvas, 50, 52, 34);
  canvas.restore();
  canvas.drawCircle(
    const Offset(50, 52),
    40 + 6 * math.sin(t).abs(),
    _stroke(const Color(0x55E5534B), 2),
  );
}

void _crown(Canvas canvas) {
  final Path path = Path()
    ..moveTo(18, 72)
    ..lineTo(14, 32)
    ..lineTo(34, 48)
    ..lineTo(50, 22)
    ..lineTo(66, 48)
    ..lineTo(86, 32)
    ..lineTo(82, 72)
    ..close();
  canvas.drawPath(path, _fill(_yellow));
  canvas.drawPath(path, _stroke(_ink, 3.2));
  canvas.drawCircle(const Offset(50, 60), 5, _fill(_red));
  canvas.drawCircle(const Offset(32, 60), 3.5, _fill(_blue));
  canvas.drawCircle(const Offset(68, 60), 3.5, _fill(_mint));
  canvas.drawLine(const Offset(20, 80), const Offset(80, 80), _stroke(_ink, 3));
}

void _bolt(Canvas canvas) {
  final Path path = Path()
    ..moveTo(58, 10)
    ..lineTo(26, 54)
    ..lineTo(48, 54)
    ..lineTo(40, 90)
    ..lineTo(76, 42)
    ..lineTo(54, 42)
    ..close();
  canvas.drawPath(path, _fill(_yellow));
  canvas.drawPath(path, _stroke(_ink, 3.2));
}

void _balloon(Canvas canvas) {
  canvas.drawOval(const Rect.fromLTWH(28, 12, 44, 54), _fill(_red));
  canvas.drawOval(const Rect.fromLTWH(28, 12, 44, 54), _stroke(_ink, 3));
  canvas.drawOval(
    const Rect.fromLTWH(37, 22, 10, 16),
    _fill(const Color(0x55FFFFFF)),
  );
  final Path knot = Path()
    ..moveTo(50, 66)
    ..lineTo(44, 76)
    ..lineTo(56, 76)
    ..close();
  canvas.drawPath(knot, _fill(_red));
  canvas.drawPath(knot, _stroke(_ink, 2.5));
  final Path string = Path()
    ..moveTo(50, 76)
    ..quadraticBezierTo(62, 84, 50, 94);
  canvas.drawPath(string, _stroke(_ink, 2.2));
}

Path _cloudPath({double dy = 0}) {
  final Path path = Path();
  path.addOval(Rect.fromLTWH(16, 46 + dy, 34, 28));
  path.addOval(Rect.fromLTWH(32, 30 + dy, 38, 40));
  path.addOval(Rect.fromLTWH(54, 44 + dy, 30, 30));
  path.addRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(26, 56 + dy, 50, 20),
      const Radius.circular(10),
    ),
  );
  return path;
}

void _cloud(Canvas canvas, double dy) {
  final Path path = _cloudPath(dy: dy);
  canvas.drawPath(path, _fill(const Color(0xFFEAF4FF)));
  canvas.drawPath(path, _stroke(_ink, 3));
}

void _rainCloud(Canvas canvas, double t) {
  _cloud(canvas, 0);
  for (int i = 0; i < 3; i++) {
    final double shift = ((t / (2 * math.pi) + i / 3) % 1) * 18;
    final double x = 32.0 + i * 16;
    final double y = 72 + shift;
    canvas.drawLine(
      Offset(x, y),
      Offset(x - 3, y + 9),
      _stroke(_sky, 3.4),
    );
  }
}

void _sun(Canvas canvas, double t, double opacity) {
  final Offset center = const Offset(50, 50);
  for (int i = 0; i < 8; i++) {
    final double angle = i * math.pi / 4 + (t == 0 ? 0 : t * 0.5);
    final double inner = 28;
    final double outer = 38 + (t == 0 ? 0 : 4 * math.sin(t * 2 + i));
    final Offset a = center + Offset(math.cos(angle), math.sin(angle)) * inner;
    final Offset b = center + Offset(math.cos(angle), math.sin(angle)) * outer;
    canvas.drawLine(a, b, _stroke(_orange, 5));
  }
  canvas.drawCircle(center, 22, _fill(_yellow));
  canvas.drawCircle(center, 22, _stroke(_ink, 3));
  canvas.drawCircle(const Offset(42, 46), 2.5, _fill(_ink));
  canvas.drawCircle(const Offset(58, 46), 2.5, _fill(_ink));
  final Path smile = Path()
    ..moveTo(42, 56)
    ..quadraticBezierTo(50, 64, 58, 56);
  canvas.drawPath(smile, _stroke(_ink, 2.6));
}

void _moon(Canvas canvas) {
  final Path full = Path()..addOval(const Rect.fromLTWH(22, 14, 58, 58));
  final Path cut = Path()..addOval(const Rect.fromLTWH(40, 8, 54, 54));
  final Path crescent = Path.combine(PathOperation.difference, full, cut);
  canvas.drawPath(crescent, _fill(_yellow));
  canvas.drawPath(crescent, _stroke(_ink, 3));
  _star(canvas, 74, 30, 9);
}

void _flower(Canvas canvas, double sway) {
  canvas.save();
  canvas.translate(50, 94);
  canvas.rotate(sway);
  canvas.translate(-50, -94);
  canvas.drawLine(const Offset(50, 64), const Offset(50, 94), _stroke(_green, 5));
  final Path leaf = Path()
    ..moveTo(50, 78)
    ..quadraticBezierTo(66, 68, 72, 80)
    ..quadraticBezierTo(60, 86, 50, 78)
    ..close();
  canvas.drawPath(leaf, _fill(_mint));
  canvas.drawPath(leaf, _stroke(_ink, 2.4));
  const Offset center = Offset(50, 42);
  for (int i = 0; i < 5; i++) {
    final double angle = -math.pi / 2 + i * 2 * math.pi / 5;
    final Offset petal = center + Offset(math.cos(angle), math.sin(angle)) * 17;
    canvas.drawCircle(petal, 12, _fill(_pink));
    canvas.drawCircle(petal, 12, _stroke(_ink, 2.6));
  }
  canvas.drawCircle(center, 10, _fill(_yellow));
  canvas.drawCircle(center, 10, _stroke(_ink, 2.6));
  canvas.restore();
}

void _leaf(Canvas canvas) {
  final Path path = Path()
    ..moveTo(22, 78)
    ..cubicTo(18, 34, 52, 16, 82, 20)
    ..cubicTo(82, 58, 60, 86, 22, 78)
    ..close();
  canvas.drawPath(path, _fill(_mint));
  canvas.drawPath(path, _stroke(_ink, 3));
  canvas.drawLine(const Offset(26, 74), const Offset(74, 28), _stroke(_ink, 2.6));
  canvas.drawLine(const Offset(40, 60), const Offset(40, 44), _stroke(_ink, 2));
  canvas.drawLine(const Offset(54, 48), const Offset(66, 48), _stroke(_ink, 2));
}

void _coffee(Canvas canvas) {
  final RRect cup = RRect.fromRectAndRadius(
    const Rect.fromLTWH(24, 40, 44, 40),
    const Radius.circular(8),
  );
  canvas.drawCircle(const Offset(72, 58), 12, _stroke(_ink, 5));
  canvas.drawRRect(cup, _fill(_white));
  canvas.drawRRect(cup, _stroke(_ink, 3));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(24, 40, 44, 12),
      const Radius.circular(5),
    ),
    _fill(_brown),
  );
  for (int i = 0; i < 2; i++) {
    final Path steam = Path()
      ..moveTo(36.0 + i * 16, 34)
      ..quadraticBezierTo(30.0 + i * 16, 26, 38.0 + i * 16, 20)
      ..quadraticBezierTo(44.0 + i * 16, 14, 38.0 + i * 16, 8);
    canvas.drawPath(steam, _stroke(const Color(0xFFB9B4AE), 3));
  }
}

void _paperPlane(Canvas canvas) {
  final Path wing = Path()
    ..moveTo(10, 52)
    ..lineTo(90, 18)
    ..lineTo(60, 84)
    ..lineTo(46, 58)
    ..close();
  canvas.drawPath(wing, _fill(_sky));
  canvas.drawPath(wing, _stroke(_ink, 3));
  canvas.drawLine(const Offset(46, 58), const Offset(90, 18), _stroke(_ink, 2.6));
  canvas.drawLine(const Offset(46, 58), const Offset(44, 82), _stroke(_ink, 2.6));
}

void _rainbow(Canvas canvas) {
  const List<Color> bands = <Color>[_red, _orange, _yellow, _green, _blue, _purple];
  for (int i = 0; i < bands.length; i++) {
    final double radius = 44.0 - i * 5.5;
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(50, 74), radius: radius),
      math.pi,
      math.pi,
      false,
      _stroke(bands[i], 5.5),
    );
  }
  _cloud(canvas, 14);
}

void _rocket(Canvas canvas) {
  final Path body = Path()
    ..moveTo(50, 8)
    ..cubicTo(68, 26, 68, 54, 60, 72)
    ..lineTo(40, 72)
    ..cubicTo(32, 54, 32, 26, 50, 8)
    ..close();
  canvas.drawPath(
    Path()
      ..moveTo(42, 72)
      ..quadraticBezierTo(50, 96, 58, 72)
      ..close(),
    _fill(_orange),
  );
  final Path finLeft = Path()
    ..moveTo(38, 54)
    ..lineTo(22, 76)
    ..lineTo(40, 72)
    ..close();
  final Path finRight = Path()
    ..moveTo(62, 54)
    ..lineTo(78, 76)
    ..lineTo(60, 72)
    ..close();
  canvas.drawPath(finLeft, _fill(_red));
  canvas.drawPath(finLeft, _stroke(_ink, 2.6));
  canvas.drawPath(finRight, _fill(_red));
  canvas.drawPath(finRight, _stroke(_ink, 2.6));
  canvas.drawPath(body, _fill(_white));
  canvas.drawPath(body, _stroke(_ink, 3));
  canvas.drawCircle(const Offset(50, 38), 8, _fill(_sky));
  canvas.drawCircle(const Offset(50, 38), 8, _stroke(_ink, 2.6));
}

void _fish(Canvas canvas) {
  final Path tail = Path()
    ..moveTo(70, 50)
    ..lineTo(92, 32)
    ..lineTo(92, 68)
    ..close();
  canvas.drawPath(tail, _fill(_sky));
  canvas.drawPath(tail, _stroke(_ink, 3));
  final Path body = Path()
    ..moveTo(14, 50)
    ..cubicTo(30, 28, 58, 28, 74, 50)
    ..cubicTo(58, 72, 30, 72, 14, 50)
    ..close();
  canvas.drawPath(body, _fill(_blue));
  canvas.drawPath(body, _stroke(_ink, 3));
  canvas.drawCircle(const Offset(32, 46), 4, _fill(_white));
  canvas.drawCircle(const Offset(32, 46), 2, _fill(_ink));
  canvas.drawCircle(const Offset(12, 30), 4, _stroke(_sky, 2));
  canvas.drawCircle(const Offset(8, 18), 3, _stroke(_sky, 2));
}

void _note(Canvas canvas) {
  canvas.drawOval(const Rect.fromLTWH(20, 62, 20, 15), _fill(_purple));
  canvas.drawOval(const Rect.fromLTWH(58, 54, 20, 15), _fill(_purple));
  canvas.drawLine(const Offset(38, 68), const Offset(38, 28), _stroke(_ink, 4));
  canvas.drawLine(const Offset(76, 60), const Offset(76, 22), _stroke(_ink, 4));
  final Path beam = Path()
    ..moveTo(38, 28)
    ..lineTo(76, 22)
    ..lineTo(76, 36)
    ..lineTo(38, 42)
    ..close();
  canvas.drawPath(beam, _fill(_ink));
}
