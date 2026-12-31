import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/bridge/app_providers.dart';
import '../core/bridge/bridge_session.dart';
import '../core/design_system/window_accessibility.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/app_theme.dart';
import 'shell_page.dart';

/// Maps a persisted `themeMode` preference string to Flutter's [ThemeMode].
ThemeMode resolveThemeMode(String raw) {
  return switch (raw.trim().toLowerCase()) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

/// Maps a persisted `locale` preference string to a supported [Locale], or
/// `null` to follow the operating system locale.
Locale? resolveAppLocale(String raw) {
  final normalized = raw.trim().toLowerCase().replaceAll('_', '-');
  if (normalized.startsWith('zh')) {
    return const Locale('zh');
  }
  if (normalized.startsWith('en')) {
    return const Locale('en');
  }
  return null;
}

/// Root M1 application widget configured with [BiliBeatsTheme],
/// [AppLocalizations], preference-driven theme/locale selection, and
/// best-effort session restore on startup.
class BiliBeatsApp extends ConsumerStatefulWidget {
  const BiliBeatsApp({
    super.key,
    this.home,
    this.initialSection = AppSection.discover,
    this.discoverBuilder,
    this.searchBuilder,
    this.libraryBuilder,
    this.profileBuilder,
    this.settingsBuilder,
    this.lyricsOverlayBuilder,
    this.onAuthTap,
    this.onSearchSubmit,
  });

  /// Maximum decoded bitmap memory retained by Flutter's global [ImageCache].
  static const int maxImageCacheBytes = 48 << 20;

  final Widget? home;
  final AppSection initialSection;
  final WidgetBuilder? discoverBuilder;
  final Widget Function(BuildContext context, String query)? searchBuilder;
  final WidgetBuilder? libraryBuilder;
  final WidgetBuilder? profileBuilder;
  final WidgetBuilder? settingsBuilder;
  final Widget Function(BuildContext context, VoidCallback onClose)?
  lyricsOverlayBuilder;
  final VoidCallback? onAuthTap;
  final ValueChanged<String>? onSearchSubmit;

  @override
  ConsumerState<BiliBeatsApp> createState() => _BiliBeatsAppState();
}

class _BiliBeatsAppState extends ConsumerState<BiliBeatsApp> {
  @override
  void initState() {
    super.initState();
    PaintingBinding.instance.imageCache.maximumSizeBytes =
        BiliBeatsApp.maxImageCacheBytes;
    unawaited(_restoreSessionSafely());
    unawaited(_restoreQueueSafely());
  }

  Future<void> _restoreSessionSafely() async {
    final session = ref.read(bridgeSessionProvider);
    if (session.isDisposed) {
      return;
    }
    try {
      await session.restoreSession();
    } on Object {
      // Session restore is best-effort on startup so offline launches or
      // unavailable credentials never block rendering or escape unhandled.
    }
  }

  Future<void> _restoreQueueSafely() async {
    final session = ref.read(bridgeSessionProvider);
    if (session.isDisposed) {
      return;
    }
    try {
      await session.restoreQueueSnapshot();
    } on Object {
      // Queue snapshot restore is best-effort on startup so offline launches
      // or test fakes without saved state never block rendering.
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider).value;
    final themeMode = resolveThemeMode(prefs?.themeMode ?? 'system');
    final locale = resolveAppLocale(prefs?.locale ?? 'system');

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) => WindowAccessibility(child: child!),
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: BiliBeatsTheme.light(),
      darkTheme: BiliBeatsTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home:
          widget.home ??
          BiliBeatsShell(
            initialSection: widget.initialSection,
            discoverBuilder: widget.discoverBuilder,
            searchBuilder: widget.searchBuilder,
            libraryBuilder: widget.libraryBuilder,
            profileBuilder: widget.profileBuilder,
            settingsBuilder: widget.settingsBuilder,
            lyricsOverlayBuilder: widget.lyricsOverlayBuilder,
            onAuthTap: widget.onAuthTap,
            onSearchSubmit: widget.onSearchSubmit,
          ),
    );
  }
}
