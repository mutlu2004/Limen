import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/ui_text.dart';

import 'limen_theme.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/app_database.dart';
import '../design_system/app_tokens.dart';
import '../features/editor/document_settings_drawer.dart';
import '../features/editor/editor_screen.dart';
import '../features/library/favorites_screen.dart';
import '../features/library/folder_screen.dart';
import '../features/library/library_screen.dart';
import '../features/library/library_search_screen.dart';
import '../features/library/trash_screen.dart';
import '../features/settings/settings_drawer.dart';
import '../features/stubs/stub_screen.dart';
import '../features/templates/template_chooser_screen.dart';
import 'providers.dart';
import 'routes.dart';
import 'ui_font.dart';

Route<dynamic> onGenerateAppRoute(RouteSettings settings) {
  final String name = settings.name ?? AppRoutes.library;

  if (name == AppRoutes.library) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) => const LibraryScreen(),
    );
  }
  if (name == AppRoutes.templates) {
    final Object? args = settings.arguments;
    return MaterialPageRoute<DocumentRow>(
      settings: settings,
      builder: (BuildContext context) =>
          TemplateChooserScreen(folderId: args is String ? args : null),
    );
  }
  if (name.startsWith('/editor/')) {
    final String id = Uri.decodeComponent(name.substring('/editor/'.length));
    // Anasayfadaki defter kartından editöre sert kesme yerine yumuşak
    // ölçek + solma geçişi (~220 ms, easeOutCubic).
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: AppMotion.route,
      reverseTransitionDuration: AppMotion.route,
      pageBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
      ) => EditorScreen(documentId: id),
      transitionsBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) {
            if (MediaQuery.disableAnimationsOf(context)) return child;
            return _EditorRouteTransition(animation: animation, child: child);
          },
    );
  }
  if (name.startsWith('/folders/')) {
    final String id = Uri.decodeComponent(name.substring('/folders/'.length));
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) => FolderScreen(folderId: id),
    );
  }
  if (name.startsWith('/whiteboard/')) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) =>
          StubScreen(screenId: 'S16', title: uiText('Beyaz tahta')),
    );
  }
  if (name.startsWith('/textdoc/')) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) =>
          StubScreen(screenId: 'S17', title: uiText('Metin belgesi')),
    );
  }
  return switch (name) {
    AppRoutes.favorites => MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) => const FavoritesScreen(),
    ),
    AppRoutes.trash => MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) => const TrashScreen(),
    ),
    AppRoutes.search => MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) => const LibrarySearchScreen(),
    ),
    AppRoutes.settings => MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) => const SettingsScreen(),
    ),
    AppRoutes.documentSettings => MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) => const DocumentSettingsScreen(),
    ),
    _ => MaterialPageRoute<void>(
      settings: settings,
      builder: (BuildContext context) =>
          StubScreen(screenId: '—', title: uiText('Sayfa bulunamadı')),
    ),
  };
}

/// Anasayfa → editör geçişi: hafif büyüme (0.96 → 1.0) ve solma.
class _EditorRouteTransition extends StatelessWidget {
  const _EditorRouteTransition({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Animation<double> curved = animation.drive(
      CurveTween(curve: AppMotion.easeOutCubic),
    );
    return FadeTransition(
      key: const ValueKey<String>('editor-route-fade'),
      opacity: curved,
      child: ScaleTransition(
        key: const ValueKey<String>('editor-route-scale'),
        scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
        child: child,
      ),
    );
  }
}

/// Uygulama kökü. Açılışta her zaman Anasayfa (kitaplık/defter listesi)
/// açılır; `resumeOnLaunch` yalnız açıkça etkinleştirilirse (ve
/// `quick_resume` ayarı açıksa) son kullanılan etkin belgeye gider.
class XNotebookApp extends ConsumerStatefulWidget {
  const XNotebookApp({
    super.key,
    this.resumeOnLaunch = false,
    this.initialLocale = 'tr',
  });

  final String initialLocale;
  final bool resumeOnLaunch;

  @override
  ConsumerState<XNotebookApp> createState() => _XNotebookAppState();
}

class _XNotebookAppState extends ConsumerState<XNotebookApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  bool _resumeChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeResumeLastDocument();
    });
  }

  Future<void> _maybeResumeLastDocument() async {
    if (!widget.resumeOnLaunch || _resumeChecked) return;
    _resumeChecked = true;
    try {
      final AppSettingsRow settings = await ref
          .read(settingsRepositoryProvider)
          .get();
      if (settings.quickResume != 1) return;
      final String? documentId = settings.lastOpenedDocumentId;
      if (documentId == null) return;
      final bool active = await ref
          .read(documentRepositoryProvider)
          .isActive(documentId);
      if (!active || !mounted) return;
      final String? pageId = settings.lastOpenedPageId;
      if (settings.openAsTabs == 1) {
        await ref.read(tabRepositoryProvider).open(documentId, pageId: pageId);
      } else {
        await ref
            .read(tabRepositoryProvider)
            .openExclusive(documentId, pageId: pageId);
      }
      if (!mounted) return;
      await _navigatorKey.currentState?.pushNamed(AppRoutes.editor(documentId));
    } catch (_) {
      // Hızlı sürdür başarısız olursa kitaplık açık kalır.
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsRow? settings = ref.watch(settingsProvider).valueOrNull;
    final style = ref.watch(limenThemeProvider);
    final ThemeMode themeMode =
        style.mode ??
        switch (settings?.theme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };

    final family = ref.watch(uiFontsProvider).family;
    isEnglish = (settings?.locale ?? widget.initialLocale) == 'en';
    return MaterialApp(
      locale: Locale(isEnglish ? 'en' : 'tr'),
      supportedLocales: const [Locale('tr'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      title: 'Limen',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      theme: buildAppTheme(
        Brightness.light,
        fontFamily: family,
        colors: style.palette,
      ),
      darkTheme: buildAppTheme(
        Brightness.dark,
        fontFamily: family,
        colors: style.palette,
      ),
      themeMode: themeMode,
      themeAnimationDuration: AppMotion.base,
      themeAnimationCurve: AppMotion.ease,
      initialRoute: AppRoutes.library,
      onGenerateRoute: onGenerateAppRoute,
    );
  }
}
