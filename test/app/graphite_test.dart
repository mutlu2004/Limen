import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/data/models/stroke_style.dart';
import 'package:x_notebook/features/editor/ink_painter.dart';

Future<List<int>> sample(String? preset) async {
  final recorder = PictureRecorder();
  const size = Size(128, 32);
  final painter = DraftInkPainter(
    points: const [2, 16, 1, 0, 126, 16, 1, 10],
    revision: 1,
    style: StrokeStyle.fromJson(
      StrokeStyle(
        tool: 'pencil',
        color: 0xff111111,
        width: 6,
        preset: preset,
      ).toJson(),
    ),
    pageSize: size,
  );
  painter.paint(Canvas(recorder), size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(128, 32);
  final pixels = (await image.toByteData())!;
  final row = [
    for (int x = 6; x < 122; x++) pixels.getUint8((128 * 16 + x) * 4 + 3),
  ];
  image.dispose();
  picture.dispose();
  return row;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Grafit dokusu sabit kalır, eski çizgiler değişmez', () async {
    expect((await sample(null)).toSet(), {255});
    final grain = await sample('graphite');
    expect(grain.toSet().length, greaterThan(15));
    expect(await sample('graphite'), grain);
  });
}
