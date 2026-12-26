import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:x_notebook/design_system/app_tokens.dart';
import 'package:x_notebook/design_system/preview_main.dart';
import 'package:x_notebook/design_system/primitives.dart';

Future<void> _loadFonts() async {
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

Future<void> _pumpUi(WidgetTester tester) async {
  await tester.pump();
  for (int i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('tasarım sistemi açık ve koyu temada hatasız çizilir', (WidgetTester tester) async {
    await _loadFonts();
    tester.view.physicalSize = const Size(1440, 3300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignSystemPreviewApp());
    await _pumpUi(tester);

    expect(find.text('X Tasarım Sistemi'), findsOneWidget);
    expect(find.text('Renk rolleri'), findsOneWidget);
    expect(find.text('Kitaplık parçaları'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/design_system_light.png'),
    );

    await tester.tap(find.text('Koyu'));
    await _pumpUi(tester);

    final BuildContext context = tester.element(find.text('Renk rolleri'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(Theme.of(context).extension<AppPalette>(), AppPalette.dark);
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/design_system_dark.png'),
    );
  });

  testWidgets('dar düzende taşma olmadan tek sütuna iner', (WidgetTester tester) async {
    await _loadFonts();
    tester.view.physicalSize = const Size(600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignSystemPreviewApp());
    await _pumpUi(tester);

    expect(find.text('X Tasarım Sistemi'), findsOneWidget);
    expect(find.text('Kitaplık parçaları'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('modal ve yan panel açılıp kapanır', (WidgetTester tester) async {
    await _loadFonts();
    tester.view.physicalSize = const Size(1440, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DesignSystemPreviewApp());
    await _pumpUi(tester);

    final Finder modalButton = find.text('Modal aç');
    await tester.ensureVisible(modalButton);
    await tester.tap(modalButton);
    await _pumpUi(tester);
    expect(find.byType(AppModalSurface), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppModalSurface), matching: find.text('Yeni not defteri')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Kapat'));
    await _pumpUi(tester);
    expect(find.byType(AppModalSurface), findsNothing);

    final Finder drawerButton = find.text('Yan paneli aç');
    await tester.ensureVisible(drawerButton);
    await tester.tap(drawerButton);
    await _pumpUi(tester);
    expect(find.byType(AppSideDrawer), findsOneWidget);
    expect(find.text('Çalışma alanı'), findsOneWidget);
    expect(find.text('Yerel profil'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Kapat'));
    await _pumpUi(tester);
    expect(find.byType(AppSideDrawer), findsNothing);
  });
}

