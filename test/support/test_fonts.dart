import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

bool _fontsLoaded = false;

Future<void> loadTestFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  final FontLoader inter = FontLoader('Inter');
  for (final String asset in <String>[
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
    'assets/fonts/Inter-Bold.ttf',
  ]) {
    inter.addFont(rootBundle.load(asset));
  }
  await inter.load();

  final FontLoader materialIcons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await materialIcons.load();

  final FontLoader phosphorLight = FontLoader(
    'packages/phosphor_flutter/PhosphorLight',
  )..addFont(
      rootBundle.load(
        'packages/phosphor_flutter/lib/fonts/Phosphor-Light.ttf',
      ),
    );
  await phosphorLight.load();

  final FontLoader phosphorFill = FontLoader(
    'packages/phosphor_flutter/PhosphorFill',
  )..addFont(
      rootBundle.load(
        'packages/phosphor_flutter/lib/fonts/Phosphor-Fill.ttf',
      ),
    );
  await phosphorFill.load();
}

Future<void> pumpUi(WidgetTester tester, {int frames = 8}) async {
  await tester.pump();
  for (int i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}
