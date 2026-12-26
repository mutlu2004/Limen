import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/rendering.dart' show Matrix4;

// One small, repeatable grain mask for both the draft and saved stroke.
// No per-sample random work and no flicker when the canvas repaints.
final Image _grain = _makeGrain();

Image _makeGrain() {
  const size = 96;
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  final random = math.Random(431);
  final paint = Paint()..isAntiAlias = false;
  for (int i = 0; i < size * size; i++) {
    paint.color = Color.fromARGB(26 + random.nextInt(230), 255, 255, 255);
    canvas.drawRect(
      Rect.fromLTWH((i % size).toDouble(), (i ~/ size).toDouble(), 1, 1),
      paint,
    );
  }
  final picture = recorder.endRecording();
  final image = picture.toImageSync(size, size);
  picture.dispose();
  return image;
}

final _shader = ImageShader(
  _grain,
  TileMode.repeated,
  TileMode.repeated,
  Matrix4.diagonal3Values(.32, .32, 1).storage,
  filterQuality: FilterQuality.low,
);

void applyGraphite(Paint paint) {
  final tint = paint.color;
  paint
    ..color = const Color(0xffffffff)
    ..shader = _shader
    ..colorFilter = ColorFilter.mode(tint, BlendMode.srcIn);
}
