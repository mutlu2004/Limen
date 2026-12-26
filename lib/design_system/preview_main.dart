import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'design_system_page.dart';

void main() => runApp(const DesignSystemPreviewApp());

/// Bağımsız tasarım sistemi önizlemesi:
/// `flutter run -t lib/design_system/preview_main.dart`
class DesignSystemPreviewApp extends StatefulWidget {
  const DesignSystemPreviewApp({super.key, this.initialThemeMode = ThemeMode.light});

  final ThemeMode initialThemeMode;

  @override
  State<DesignSystemPreviewApp> createState() => _DesignSystemPreviewAppState();
}

class _DesignSystemPreviewAppState extends State<DesignSystemPreviewApp> {
  late ThemeMode _themeMode = widget.initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'X Tasarım Sistemi',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: _themeMode,
      themeAnimationDuration: AppMotion.base,
      themeAnimationCurve: AppMotion.ease,
      home: DesignSystemPage(
        themeMode: _themeMode,
        onThemeModeChanged: (ThemeMode mode) => setState(() => _themeMode = mode),
      ),
    );
  }
}
