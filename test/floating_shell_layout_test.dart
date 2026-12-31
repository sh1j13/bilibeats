import 'dart:async';
import 'dart:math' as math;

import 'package:bilibeats/app/shell_page.dart';
import 'package:bilibeats/core/bridge/api.dart';
import 'package:bilibeats/core/bridge/bridge_session.dart';
import 'package:bilibeats/core/bridge/frb_generated.dart';
import 'package:bilibeats/core/design_system/tokens.dart';
import 'package:bilibeats/core/l10n/generated/app_localizations.dart';
import 'package:bilibeats/core/theme/app_theme.dart';
import 'package:bilibeats/features/discover/discover_page.dart';
import 'package:bilibeats/features/library/library_page.dart';
import 'package:bilibeats/features/profile/profile_page.dart';
import 'package:bilibeats/features/search/search_page.dart';
import 'package:bilibeats/features/settings/settings_page.dart';
import 'package:bilibeats/shared/widgets/ambient_glass_canvas.dart';
import 'package:bilibeats/shared/widgets/liquid_glass_surface.dart';
import 'package:bilibeats/shared/widgets/player_bar.dart';
import 'package:bilibeats/shared/widgets/queue_drawer.dart';
import 'package:bilibeats/shared/widgets/shell_insets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Track _sampleTrack(
  int index, {
  String titlePrefix = 'Song',
  String artist = 'Artist Name',
  int durationSecs = 210,
}) {
  final numStr = index.toString().padLeft(2, '0');
  return Track(
    id: TrackId(bvid: 'BV10000000$numStr', cid: '$index'),
    title: '$titlePrefix $index — Very Long Desktop Title Example',
    artist: Artist(id: '$index', name: artist),
    durationSecs: BigInt.from(durationSecs),
    coverUrl: '',
    pageCount: 1,
  );
}

class _FakeBridgeApi implements RustLibApi {
  _FakeBridgeApi({
    this.prefs = const AppPreferences(
      themeMode: 'light',
      locale: 'zh',
      motionMode: 'standard',
      audioQuality: AudioQuality.high,
      volume: 0.7,
      playMode: PlayMode.sequential,
    ),
    List<Track>? queueItems,
    List<Track>? likedItems,
    List<Track>? toplistItems,
    List<Track>? regionItems,
    List<Track>? searchItems,
    ListeningStats? stats,
  }) : queueItems = queueItems ?? <Track>[_sampleTrack(1)],
       likedItems = likedItems ?? <Track>[],
       toplistItems = toplistItems ?? <Track>[],
       regionItems = regionItems ?? <Track>[],
       searchItems = searchItems ?? <Track>[],
       stats =
           stats ??
           ListeningStats(
             totalListenedMs: BigInt.zero,
             totalPlays: BigInt.zero,
             uniqueTracks: BigInt.zero,
             weeklyTop: const [],
             allTimeTop: const [],
             annualTags: const [],
             weeklyDailyCounts: U64Array7.init(),
             timeDistributionPct: U8Array4.init(),
           );

  final statesController = StreamController<EngineStates>.broadcast();
  final clockController = StreamController<PlaybackClockAnchor>.broadcast();
  final queueController = StreamController<QueueSnapshot>.broadcast();
  final lyricsController = StreamController<LyricsDocument?>.broadcast();
  final authController = StreamController<AuthStatus>.broadcast();
  final toastsController = StreamController<ToastEvent>.broadcast();

  AppPreferences prefs;
  final List<Track> queueItems;
  final List<Track> likedItems;
  final List<Track> toplistItems;
  final List<Track> regionItems;
  final List<Track> searchItems;
  final ListeningStats stats;
  AuthStatus currentAuth = const AuthStatus(loggedIn: false);
  int togglePauseCalls = 0;

  Future<void> close() async {
    await statesController.close();
    await clockController.close();
    await queueController.close();
    await lyricsController.close();
    await authController.close();
    await toastsController.close();
  }

  @override
  Future<void> crateApiInitApp() async {}

  @override
  Future<String> crateApiPing({required String input}) async => 'pong: $input';

  @override
  Stream<BigInt> crateApiSubscribeHeartbeat() => const Stream.empty();

  @override
  Future<void> crateApiPlayBvid({required String bvid}) async {}

  @override
  Future<void> crateApiPlayTrack({required Track track}) async {}

  @override
  Future<void> crateApiPlayQueue({
    required List<Track> tracks,
    required BigInt startIndex,
  }) async {}

  @override
  Future<void> crateApiEnqueueTrack({required Track track}) async {}

  @override
  Future<void> crateApiPlayQueueIndex({required BigInt index}) async {}

  @override
  Future<void> crateApiRemoveQueueIndex({required BigInt index}) async {}

  @override
  Future<void> crateApiClearQueue() async {}

  @override
  Future<void> crateApiNextTrack() async {}

  @override
  Future<void> crateApiPrevTrack() async {}

  @override
  Future<void> crateApiTogglePause() async {
    togglePauseCalls++;
  }

  @override
  Future<void> crateApiSeekMs({required BigInt positionMs}) async {}

  @override
  Future<void> crateApiSetVolume({required double volume}) async {}

  @override
  Future<void> crateApiSetPlayMode({required PlayMode mode}) async {}

  @override
  Future<void> crateApiStopPlayback() async {}

  @override
  Future<List<Track>> crateApiSearchTracks({
    required String keyword,
    required int page,
  }) async => searchItems;

  @override
  Future<BvidLookupResult> crateApiLookupBvid({required String bvid}) async =>
      throw UnimplementedError();

  @override
  Future<QrLoginInfo> crateApiStartQrLogin() async =>
      throw UnimplementedError();

  @override
  Future<QrPollResult> crateApiPollQrLogin({required String qrcodeKey}) async =>
      throw UnimplementedError();

  @override
  Future<AuthStatus> crateApiRestoreSession() async => currentAuth;

  @override
  Future<AuthStatus> crateApiLogout() async =>
      const AuthStatus(loggedIn: false);

  @override
  Future<AuthStatus> crateApiAuthStatus() async => currentAuth;

  @override
  Future<List<Track>> crateApiListLiked() async => likedItems;

  @override
  Future<bool> crateApiToggleLike({required Track track}) async => true;

  @override
  Future<List<Track>> crateApiListRecent({required BigInt limit}) async =>
      likedItems;

  @override
  Future<LyricsDocument?> crateApiCurrentLyrics() async => null;

  @override
  Future<AppPreferences> crateApiPreferences() async => prefs;

  @override
  Future<AppPreferences> crateApiUpdatePreferences({
    required AppPreferences prefs,
  }) async {
    this.prefs = prefs;
    return prefs;
  }

  @override
  Stream<EngineStates> crateApiSubscribeStates() => statesController.stream;

  @override
  Stream<PlaybackClockAnchor> crateApiSubscribeClock() =>
      clockController.stream;

  @override
  Stream<QueueSnapshot> crateApiSubscribeQueue() => queueController.stream;

  @override
  Stream<LyricsDocument?> crateApiSubscribeLyrics() => lyricsController.stream;

  @override
  Stream<AuthStatus> crateApiSubscribeAuth() => authController.stream;

  @override
  Stream<ToastEvent> crateApiSubscribeToasts() => toastsController.stream;

  @override
  Future<QueueSnapshot> crateApiRestoreQueueSnapshot() async => QueueSnapshot(
    items: queueItems,
    currentIndex: queueItems.isEmpty ? null : BigInt.zero,
    positionMs: BigInt.from(30000),
    playMode: PlayMode.sequential,
  );

  @override
  Future<List<Track>> crateApiFetchToplist() async => toplistItems;

  @override
  Future<List<Track>> crateApiFetchRegionRcmd({
    required int page,
    required int count,
  }) async => regionItems;

  @override
  Future<List<Track>> crateApiFetchRelatedTracks({
    required String bvid,
  }) async => const [];

  @override
  Future<List<Track>> crateApiStartRoaming({String? seedBvid}) async =>
      const [];

  @override
  Future<List<BiliCollection>> crateApiSearchCollections({
    required String keyword,
    required int page,
  }) async => const [];

  @override
  Future<List<FavFolder>> crateApiFetchFavFolders({required int uid}) async =>
      const [];

  @override
  Future<FavItemsPage> crateApiFetchFavItems({
    required FavFolder folder,
    required int page,
    required int pageSize,
  }) async => const FavItemsPage(items: [], hasMore: false);

  @override
  Future<GeetestChallenge> crateApiStartSmsCaptcha() async =>
      throw UnimplementedError();

  @override
  Future<GeetestResult> crateApiRunSmsGeetest({
    required GeetestChallenge challenge,
  }) async => throw UnimplementedError();

  @override
  Future<SmsSendResult> crateApiSendSmsCode({
    required String countryCid,
    required String phone,
    required GeetestChallenge challenge,
    required GeetestResult result,
  }) async => throw UnimplementedError();

  @override
  Future<AuthStatus> crateApiSubmitSmsLogin({
    required String countryCid,
    required String phone,
    required String code,
    required String captchaKey,
  }) async => throw UnimplementedError();

  @override
  Future<List<BiliCollection>> crateApiListSavedCollections() async => const [];

  @override
  Future<bool> crateApiToggleSavedCollection({
    required BiliCollection collection,
  }) async => false;

  @override
  Future<bool> crateApiRemoveSavedCollection({
    required String collectionId,
  }) async => false;

  @override
  Future<List<Playlist>> crateApiListPlaylists() async => const [];

  @override
  Future<Playlist> crateApiCreatePlaylist({required String name}) async =>
      throw UnimplementedError();

  @override
  Future<Playlist> crateApiRenamePlaylist({
    required int playlistId,
    required String newName,
  }) async => throw UnimplementedError();

  @override
  Future<void> crateApiDeletePlaylist({required int playlistId}) async {}

  @override
  Future<List<Track>> crateApiPlaylistTracks({required int playlistId}) async =>
      const [];

  @override
  Future<bool> crateApiAddToPlaylist({
    required int playlistId,
    required Track track,
  }) async => false;

  @override
  Future<bool> crateApiRemoveFromPlaylist({
    required int playlistId,
    required String bvid,
    required String cid,
  }) async => false;

  @override
  Future<bool> crateApiMoveTrackBetweenPlaylists({
    required int fromId,
    required int toId,
    required Track track,
  }) async => false;

  @override
  Future<int> crateApiSetLyricOffset({
    required String bvid,
    required String cid,
    required int offsetMs,
  }) async => offsetMs;

  @override
  Future<ListeningStats> crateApiGetListeningStats() async => stats;
}

Future<void> _setSurfaceSize(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });
}

Widget _buildTestApp({
  required _FakeBridgeApi api,
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
  Locale locale = const Locale('zh'),
}) {
  return ProviderScope(
    overrides: [
      bridgeSessionProvider.overrideWith((ref) {
        final session = BridgeSession(
          api: api,
          onInit: () async {},
          onDispose: () {},
        );
        ref.onDispose(() {
          unawaited(session.dispose());
        });
        return session;
      }),
    ],
    child: MaterialApp(
      theme: BiliBeatsTheme.light(),
      darkTheme: BiliBeatsTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: child,
    ),
  );
}

void _expectNoFlutterErrors(WidgetTester tester) {
  final dynamic exception = tester.takeException();
  expect(exception, isNull, reason: 'Unexpected Flutter exception: $exception');
}

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

ListeningStats _populatedStats() {
  final weeklyTop = <ListeningRankEntry>[
    for (var i = 1; i <= 10; i++)
      ListeningRankEntry(
        track: _sampleTrack(i, titlePrefix: 'TopTrack'),
        playCount: BigInt.from(20 - i),
        totalListenedMs: BigInt.from((20 - i) * 210000),
      ),
  ];
  final counts = U64Array7.init();
  for (var i = 0; i < 7; i++) {
    counts[i] = BigInt.from(i + 2);
  }
  final pct = U8Array4.init();
  pct[0] = 20;
  pct[1] = 35;
  pct[2] = 30;
  pct[3] = 15;
  return ListeningStats(
    totalListenedMs: BigInt.from(7200000),
    totalPlays: BigInt.from(42),
    uniqueTracks: BigInt.from(18),
    weeklyTop: weeklyTop,
    allTimeTop: weeklyTop,
    annualTags: const <AnnualTag>[
      AnnualTag(label: '深夜循环', category: 'habit'),
      AnnualTag(label: '电子', category: 'genre'),
    ],
    weeklyDailyCounts: counts,
    timeDistributionPct: pct,
  );
}

void main() {
  testWidgets(
    'floating island shell mounts BackdropGroup, AmbientGlassCanvas, and LiquidGlassSurface chrome with exact geometry',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi(
        queueItems: <Track>[_sampleTrack(1), _sampleTrack(2)],
      );
      addTearDown(api.close);

      await tester.pumpWidget(
        _buildTestApp(
          api: api,
          child: BiliBeatsShell(
            discoverBuilder: (context) {
              final insets = BiliBeatsShellInsets.of(context);
              return ColoredBox(
                key: const ValueKey<String>('probe_stage'),
                color: Colors.transparent,
                child: Text('insets:${insets.top}:${insets.bottom}'),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BackdropGroup), findsOneWidget);
      expect(find.byType(AmbientGlassCanvas), findsOneWidget);
      expect(
        tester.getRect(find.byType(AmbientGlassCanvas)),
        const Rect.fromLTWH(0, 0, 1280, 800),
      );

      // Content stage spans full window height right of floating sidebar and injects insets.
      final probeRect = tester.getRect(
        find.byKey(const ValueKey('probe_stage')),
      );
      expect(
        probeRect.left,
        BiliBeatsLayout.sidebarWidth + BiliBeatsLayout.islandMargin,
      );
      expect(probeRect.top, 0);
      expect(probeRect.bottom, 800);
      expect(probeRect.right, 1280 - BiliBeatsLayout.sideGutter);
      expect(find.text('insets:68.0:100.0'), findsOneWidget);

      // Floating sidebar island.
      final sidebarGlass = find.ancestor(
        of: find.byKey(BiliBeatsShell.navItemKey(AppSection.discover)),
        matching: find.byType(LiquidGlassSurface),
      );
      expect(sidebarGlass, findsOneWidget);
      final sidebarWidget = tester.widget<LiquidGlassSurface>(sidebarGlass);
      expect(sidebarWidget.variant, LiquidGlassVariant.island);
      expect(
        sidebarWidget.borderRadius,
        BorderRadius.circular(BiliBeatsLayout.islandRadius),
      );
      expect(
        tester.getRect(sidebarGlass),
        const Rect.fromLTWH(
          12,
          12,
          BiliBeatsLayout.sidebarWidth,
          800 - 12 - (12 + BiliBeatsLayout.playerBarHeight + 12),
        ),
      );
      final accountRect = tester.getRect(
        find.byKey(BiliBeatsShell.authChipKey),
      );
      expect(accountRect.left, 12 + BiliBeatsLayout.accountDockInset);
      expect(
        accountRect.width,
        BiliBeatsLayout.sidebarWidth - BiliBeatsLayout.accountDockInset * 2,
      );
      expect(accountRect.height, BiliBeatsLayout.playerBarHeight);
      expect(accountRect.bottom, 800 - BiliBeatsLayout.islandMargin);
      // Standard motion mode keeps live BackdropFilter blur enabled.
      expect(find.byType(BackdropFilter), findsWidgets);

      // Active nav item uses textPrimary label + accent icon for crisp contrast.
      final discoverNav = find.byKey(
        BiliBeatsShell.navItemKey(AppSection.discover),
      );
      final discoverText = tester.widget<Text>(
        find.descendant(of: discoverNav, matching: find.byType(Text)),
      );
      expect(discoverText.style?.color, BiliBeatsTokens.light.textPrimary);
      final discoverIcon = tester.widget<Icon>(
        find.descendant(of: discoverNav, matching: find.byType(Icon)),
      );
      expect(discoverIcon.color, BiliBeatsTokens.light.accent);

      // Floating top search & utility capsules.
      final searchCapsule = find.ancestor(
        of: find.byKey(BiliBeatsShell.searchFieldKey),
        matching: find.byType(LiquidGlassSurface),
      );
      final utilityCapsule = find.ancestor(
        of: find.byKey(BiliBeatsShell.themeToggleKey),
        matching: find.byType(LiquidGlassSurface),
      );
      expect(searchCapsule, findsOneWidget);
      expect(utilityCapsule, findsOneWidget);
      expect(
        tester.widget<LiquidGlassSurface>(searchCapsule).variant,
        LiquidGlassVariant.capsule,
      );
      expect(
        tester.widget<LiquidGlassSurface>(utilityCapsule).variant,
        LiquidGlassVariant.capsule,
      );
      expect(
        find.ancestor(
          of: find.byKey(BiliBeatsShell.localeToggleKey),
          matching: find.byType(LiquidGlassSurface),
        ),
        findsOneWidget,
      );
      final searchRect = tester.getRect(searchCapsule);
      final utilityRect = tester.getRect(utilityCapsule);
      expect(
        searchRect.left,
        BiliBeatsLayout.sidebarWidth +
            BiliBeatsLayout.islandMargin +
            BiliBeatsLayout.sideGutter,
      );
      expect(searchRect.top, 12);
      expect(searchRect.height, BiliBeatsLayout.capsuleHeight);
      expect(utilityRect.right, 1280 - BiliBeatsLayout.sideGutter);
      expect(utilityRect.top, 12);
      expect(utilityRect.height, BiliBeatsLayout.capsuleHeight);

      // Floating bottom PlayerBar dock.
      final playerBarFinder = find.byType(PlayerBar);
      final playerBarRect = tester.getRect(playerBarFinder);
      expect(
        playerBarRect,
        const Rect.fromLTWH(
          BiliBeatsLayout.sidebarWidth +
              BiliBeatsLayout.islandMargin +
              BiliBeatsLayout.sideGutter,
          800 - 12 - BiliBeatsLayout.playerBarHeight,
          1280 -
              (BiliBeatsLayout.sidebarWidth +
                  BiliBeatsLayout.islandMargin +
                  BiliBeatsLayout.sideGutter) -
              BiliBeatsLayout.playerRightInset,
          BiliBeatsLayout.playerBarHeight,
        ),
      );
      expect(accountRect.top, playerBarRect.top);
      expect(accountRect.bottom, playerBarRect.bottom);
      final playerBarGlass = find.descendant(
        of: playerBarFinder,
        matching: find.byType(LiquidGlassSurface),
      );
      expect(playerBarGlass, findsOneWidget);
      final playerGlassWidget = tester.widget<LiquidGlassSurface>(
        playerBarGlass,
      );
      expect(playerGlassWidget.variant, LiquidGlassVariant.island);
      expect(playerGlassWidget.useBackdropGroup, isTrue);
      expect(playerGlassWidget.borderRadius, BiliBeatsRadii.borderPill);

      // Floating right QueueDrawer sits cleanly between top capsule and PlayerBar.
      await tester.tap(find.byKey(PlayerBar.queueButtonKey));
      await tester.pumpAndSettle();

      final queueDrawerFinder = find.byType(QueueDrawer);
      expect(queueDrawerFinder, findsOneWidget);
      final queueRect = tester.getRect(queueDrawerFinder);
      expect(queueRect.top, 68);
      expect(queueRect.bottom, 700);
      expect(queueRect.right, 1280 - BiliBeatsLayout.playerRightInset);
      expect(
        queueRect.width,
        closeTo(
          BiliBeatsLayout.queueDrawerWidthFor(
            windowWidth: 1280,
            sidebarWidth: BiliBeatsLayout.sidebarWidth,
          ),
          0.01,
        ),
      );
      expect(queueRect.right, playerBarRect.right);
      expect(queueRect.top > utilityRect.bottom, isTrue);
      expect(queueRect.bottom < playerBarRect.top, isTrue);

      final queueGlass = find.descendant(
        of: queueDrawerFinder,
        matching: find.byType(LiquidGlassSurface),
      );
      expect(queueGlass, findsOneWidget);
      expect(
        tester.widget<LiquidGlassSurface>(queueGlass).variant,
        LiquidGlassVariant.island,
      );
      expect(
        tester.widget<LiquidGlassSurface>(queueGlass).borderRadius,
        BorderRadius.circular(BiliBeatsLayout.islandRadius),
      );

      // Toast banner floats cleanly above PlayerBar at bottom >= 108px from bottom edge.
      api.toastsController.add(
        const ToastEvent(
          level: ToastLevel.info,
          code: ToastCode.custom,
          message: 'Liquid Glass Toast',
        ),
      );
      await tester.pumpAndSettle();
      final toastMaterial = find.ancestor(
        of: find.byKey(BiliBeatsShell.toastCloseKey),
        matching: find.byWidgetPredicate(
          (w) => w is Material && w.elevation == 6,
        ),
      );
      expect(toastMaterial, findsOneWidget);
      expect(
        tester.getRect(toastMaterial).bottom,
        lessThanOrEqualTo(800 - 108),
      );
      final toastCloseRect = tester.getRect(
        find.byKey(BiliBeatsShell.toastCloseKey),
      );
      expect(toastCloseRect.bottom, lessThanOrEqualTo(800 - 108));

      _expectNoFlutterErrors(tester);
    },
  );

  testWidgets(
    'tapping empty padding inside QueueDrawer or PlayerBar does not trigger Layer 1 controls underneath',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi(queueItems: <Track>[_sampleTrack(1)]);
      addTearDown(api.close);

      var underQueueTaps = 0;
      var underPlayerTaps = 0;
      await tester.pumpWidget(
        _buildTestApp(
          api: api,
          child: BiliBeatsShell(
            discoverBuilder: (_) => Stack(
              children: <Widget>[
                Positioned(
                  right: 12,
                  top: 300,
                  width: 300,
                  height: 200,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => underQueueTaps++,
                    child: const SizedBox.expand(),
                  ),
                ),
                Positioned(
                  left: 200,
                  right: 200,
                  bottom: 12,
                  height: BiliBeatsLayout.playerBarHeight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => underPlayerTaps++,
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open QueueDrawer (1 track leaves wide empty padding inside bottom half).
      await tester.tap(find.byKey(PlayerBar.queueButtonKey));
      await tester.pumpAndSettle();

      final queueRect = tester.getRect(find.byType(QueueDrawer));
      await tester.tapAt(Offset(queueRect.center.dx, queueRect.bottom - 120));
      await tester.pumpAndSettle();
      expect(underQueueTaps, 0);

      // Tap empty top edge inside PlayerBar (above the icons/text cluster).
      final playerRect = tester.getRect(find.byType(PlayerBar));
      await tester.tapAt(Offset(playerRect.center.dx, playerRect.top + 4));
      await tester.pumpAndSettle();
      expect(underPlayerTaps, 0);

      _expectNoFlutterErrors(tester);
    },
  );

  testWidgets(
    'opening LyricsOverlay in Light theme morphs PlayerBar to centered dark glass and keeps it tappable',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi(
        prefs: const AppPreferences(
          themeMode: 'light',
          locale: 'en',
          motionMode: 'standard',
          audioQuality: AudioQuality.high,
          volume: 0.7,
          playMode: PlayMode.sequential,
        ),
      );
      addTearDown(api.close);

      await tester.pumpWidget(
        _buildTestApp(
          api: api,
          locale: const Locale('en'),
          child: BiliBeatsShell(
            discoverBuilder: (_) => const SizedBox.expand(
              key: ValueKey<String>('probe_discover_stage'),
            ),
            lyricsOverlayBuilder: (context, onClose) => SizedBox.expand(
              key: const ValueKey<String>('probe_lyrics_overlay'),
              child: Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  key: const ValueKey<String>('probe_lyrics_close'),
                  onPressed: onClose,
                  child: const Text('Close'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open QueueDrawer too so Layer 4 ExcludeFocus is verified while lyrics are open.
      await tester.tap(find.byKey(PlayerBar.queueButtonKey));
      await tester.pumpAndSettle();

      // Open lyrics overlay.
      await tester.tap(find.byKey(PlayerBar.lyricsButtonKey));
      await tester.pumpAndSettle();

      // LyricsOverlay fills the entire window behind PlayerBar.
      expect(
        tester.getRect(find.byKey(const ValueKey('probe_lyrics_overlay'))),
        const Rect.fromLTWH(0, 0, 1280, 800),
      );

      // Lyrics controls stay centered and don't span the full window on wide displays.
      final playerBarFinder = find.byType(PlayerBar);
      final morphRect = tester.getRect(playerBarFinder);
      expect(morphRect.center.dx, 1280 / 2);
      expect(morphRect.width, BiliBeatsLayout.lyricsDockMaxWidth);
      expect(morphRect.bottom, 800 - 12);
      expect(morphRect.height, BiliBeatsLayout.playerBarHeight);

      final playerGlass = tester.widget<LiquidGlassSurface>(
        find.descendant(
          of: playerBarFinder,
          matching: find.byType(LiquidGlassSurface),
        ),
      );
      expect(playerGlass.variant, LiquidGlassVariant.darkOverlay);
      expect(playerGlass.useBackdropGroup, isFalse);

      final playerCtx = tester.element(playerBarFinder);
      expect(Theme.of(playerCtx).brightness, Brightness.dark);

      // All 4 background shell layers exclude focus while lyrics overlay is open.
      for (final target in <Finder>[
        find.byKey(const ValueKey<String>('probe_discover_stage')),
        find.byKey(BiliBeatsShell.navItemKey(AppSection.discover)),
        find.byKey(BiliBeatsShell.searchFieldKey),
        find.byType(QueueDrawer),
      ]) {
        final exclude = find.ancestor(
          of: target,
          matching: find.byType(ExcludeFocus),
        );
        expect(exclude, findsWidgets);
        expect(
          tester.widgetList<ExcludeFocus>(exclude).any((w) => w.excluding),
          isTrue,
        );
      }

      // PlayerBar remains tappable above LyricsOverlay.
      await tester.tap(find.byKey(PlayerBar.playPauseButtonKey));
      await tester.pumpAndSettle();
      expect(api.togglePauseCalls, 1);

      // Mid-close transition keeps standalone blur active while LyricsOverlay fades out.
      await tester.tap(find.byKey(PlayerBar.lyricsButtonKey));
      await tester.pump(const Duration(milliseconds: 120));
      final midCloseGlass = tester.widget<LiquidGlassSurface>(
        find.descendant(
          of: playerBarFinder,
          matching: find.byType(LiquidGlassSurface),
        ),
      );
      expect(midCloseGlass.useBackdropGroup, isFalse);
      final midCloseMute = tester.widget<IconButton>(
        find.byKey(PlayerBar.muteButtonKey),
      );
      expect(
        midCloseMute.style?.foregroundColor?.resolve(const <WidgetState>{}),
        isNotNull,
      );

      // Once LyricsOverlay settles closed, island styling, grouped blur, Light theme, and geometry restore.
      await tester.pumpAndSettle();
      final restoredRect = tester.getRect(playerBarFinder);
      expect(
        restoredRect.left,
        BiliBeatsLayout.sidebarWidth +
            BiliBeatsLayout.islandMargin +
            BiliBeatsLayout.sideGutter,
      );
      expect(restoredRect.right, 1280 - BiliBeatsLayout.playerRightInset);
      final restoredGlass = tester.widget<LiquidGlassSurface>(
        find.descendant(
          of: playerBarFinder,
          matching: find.byType(LiquidGlassSurface),
        ),
      );
      expect(restoredGlass.variant, LiquidGlassVariant.island);
      expect(restoredGlass.useBackdropGroup, isTrue);
      expect(
        Theme.of(tester.element(playerBarFinder)).brightness,
        Brightness.light,
      );

      _expectNoFlutterErrors(tester);
    },
  );

  testWidgets(
    'standalone PlayerBar(isLyricsOpen: true) applies dark Theme to mute button and sliders under Light Theme',
    (tester) async {
      await _setSurfaceSize(tester, const Size(960, 640));
      final api = _FakeBridgeApi(queueItems: <Track>[_sampleTrack(1)]);
      addTearDown(api.close);

      await tester.pumpWidget(
        _buildTestApp(
          api: api,
          themeMode: ThemeMode.light,
          locale: const Locale('en'),
          child: const Scaffold(
            body: Center(
              child: SizedBox(width: 724, child: PlayerBar(isLyricsOpen: true)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final muteButton = tester.widget<IconButton>(
        find.byKey(PlayerBar.muteButtonKey),
      );
      expect(
        muteButton.style?.foregroundColor?.resolve(const <WidgetState>{}),
        BiliBeatsTokens.dark.textSecondary,
      );
      expect(
        Theme.of(tester.element(find.byKey(PlayerBar.seekSliderKey)))
            .brightness,
        Brightness.dark,
      );
      expect(
        Theme.of(tester.element(find.byKey(PlayerBar.volumeSliderKey)))
            .brightness,
        Brightness.dark,
      );
      _expectNoFlutterErrors(tester);
    },
  );

  testWidgets(
    'PlayerBar elapsed and total timestamps use textSecondary with WCAG AA >= 4.5:1 in Light and Dark',
    (tester) async {
      await _setSurfaceSize(tester, const Size(960, 640));

      for (final scenario
          in <(String, ThemeMode, bool, BiliBeatsTokens, Color)>[
            (
              'light',
              ThemeMode.light,
              false,
              BiliBeatsTokens.light,
              BiliBeatsTokens.light.bgCanvas,
            ),
            (
              'dark',
              ThemeMode.dark,
              false,
              BiliBeatsTokens.dark,
              BiliBeatsTokens.dark.bgCanvas,
            ),
            (
              'lyrics dark overlay under light theme',
              ThemeMode.light,
              true,
              BiliBeatsTokens.dark,
              BiliBeatsTokens.dark.bgCanvas,
            ),
          ]) {
        final (label, themeMode, isLyricsOpen, tokens, canvas) = scenario;
        final api = _FakeBridgeApi(queueItems: <Track>[_sampleTrack(1)]);
        addTearDown(api.close);

        await tester.pumpWidget(
          KeyedSubtree(
            key: ValueKey<String>(label),
            child: _buildTestApp(
              api: api,
              themeMode: themeMode,
              locale: const Locale('en'),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 900,
                    child: PlayerBar(isLyricsOpen: isLyricsOpen),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        api.clockController.add(
          PlaybackClockAnchor(
            positionMs: BigInt.from(30000),
            durationMs: BigInt.from(210000),
            monotonicAnchorMs: BigInt.zero,
            isPlaying: false,
            playbackRate: 1.0,
          ),
        );
        await tester.pumpAndSettle();

        final elapsedText = tester.widget<Text>(find.text('0:30'));
        final totalText = tester.widget<Text>(find.text('3:30'));
        expect(
          elapsedText.style?.color,
          tokens.textSecondary,
          reason: 'Elapsed timestamp color mismatch in $label',
        );
        expect(
          totalText.style?.color,
          tokens.textSecondary,
          reason: 'Total timestamp color mismatch in $label',
        );

        final surfaceFill = tokens.playerBarFill;
        final restingBg = Color.alphaBlend(surfaceFill, canvas);
        final restingRatio = _contrastRatio(tokens.textSecondary, restingBg);
        expect(
          restingRatio,
          greaterThanOrEqualTo(4.5),
          reason:
              'Resting timestamp contrast in $label was ${restingRatio.toStringAsFixed(2)}',
        );

        final glowBg = Color.alphaBlend(tokens.glassInnerGlow, restingBg);
        final glowRatio = _contrastRatio(tokens.textSecondary, glowBg);
        expect(
          glowRatio,
          greaterThanOrEqualTo(4.5),
          reason:
              'Top-glow timestamp contrast in $label was ${glowRatio.toStringAsFixed(2)}',
        );
        _expectNoFlutterErrors(tester);
      }
    },
  );

  testWidgets(
    'BiliBeatsShellInsets defaults to EdgeInsets.zero and PlayerBar fits 724px width in zh and en',
    (tester) async {
      await _setSurfaceSize(tester, const Size(960, 640));
      EdgeInsets? resolvedInsets;
      final api = _FakeBridgeApi(queueItems: <Track>[_sampleTrack(1)]);
      addTearDown(api.close);

      for (final localeCode in const <String>['zh', 'en']) {
        await tester.pumpWidget(
          _buildTestApp(
            api: api,
            locale: Locale(localeCode),
            child: Scaffold(
              body: Builder(
                builder: (context) {
                  resolvedInsets = BiliBeatsShellInsets.of(context);
                  return const Center(
                    child: SizedBox(width: 724, child: PlayerBar()),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(resolvedInsets, EdgeInsets.zero);
        expect(tester.getSize(find.byType(PlayerBar)).width, 724);
        _expectNoFlutterErrors(tester);
      }
    },
  );

  testWidgets(
    'reduced motion mounts zero BackdropFilter widgets across shell, QueueDrawer, and open LyricsOverlay',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi(
        prefs: const AppPreferences(
          themeMode: 'light',
          locale: 'en',
          motionMode: 'reduced',
          audioQuality: AudioQuality.high,
          volume: 0.7,
          playMode: PlayMode.sequential,
        ),
      );
      addTearDown(api.close);

      await tester.pumpWidget(
        _buildTestApp(
          api: api,
          locale: const Locale('en'),
          child: const BiliBeatsShell(),
        ),
      );
      await tester.pumpAndSettle();

      // Shell AnimatedPositioned, AnimatedTheme, and AnimatedSwitchers use Duration.zero under reduced motion.
      final playerPositioned = tester.widget<AnimatedPositioned>(
        find.ancestor(
          of: find.byType(PlayerBar),
          matching: find.byType(AnimatedPositioned),
        ),
      );
      expect(playerPositioned.duration, Duration.zero);
      final playerThemeAnim = tester.widget<AnimatedTheme>(
        find
            .ancestor(
              of: find.byType(PlayerBar),
              matching: find.byType(AnimatedTheme),
            )
            .first,
      );
      expect(playerThemeAnim.duration, Duration.zero);
      final shellSwitchers = tester.widgetList<AnimatedSwitcher>(
        find.descendant(
          of: find.byType(BiliBeatsShell),
          matching: find.byType(AnimatedSwitcher),
        ),
      );
      expect(shellSwitchers, isNotEmpty);
      for (final switcher in shellSwitchers) {
        expect(switcher.duration, Duration.zero);
      }

      // Shell chrome has zero BackdropFilter in reduced mode.
      expect(find.byType(BackdropFilter), findsNothing);

      // QueueDrawer open still has zero BackdropFilter.
      await tester.tap(find.byKey(PlayerBar.queueButtonKey));
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);

      // Non-stub LyricsOverlay open still has zero BackdropFilter.
      await tester.tap(find.byKey(PlayerBar.lyricsButtonKey));
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);

      _expectNoFlutterErrors(tester);
    },
  );

  testWidgets(
    'scroll-under insets keep headers below floating top capsules and last items reachable above PlayerBar',
    (tester) async {
      await _setSurfaceSize(tester, const Size(960, 640));
      final manyTracks = List<Track>.generate(18, (i) => _sampleTrack(i + 1));
      final api = _FakeBridgeApi(
        toplistItems: manyTracks.take(5).toList(),
        regionItems: manyTracks,
        likedItems: manyTracks,
        searchItems: manyTracks,
        stats: _populatedStats(),
      );
      addTearDown(api.close);

      await tester.pumpWidget(
        _buildTestApp(api: api, child: const BiliBeatsShell()),
      );
      await tester.pumpAndSettle();

      final playerBarTop = tester.getRect(find.byType(PlayerBar)).top;
      final topCapsuleBottom = tester
          .getRect(
            find.ancestor(
              of: find.byKey(BiliBeatsShell.searchFieldKey),
              matching: find.byType(LiquidGlassSurface),
            ),
          )
          .bottom;

      // Discover: refresh button clears top capsule; last region card scrolls above PlayerBar.
      final discoverRefreshRect = tester.getRect(
        find.byKey(DiscoverPage.refreshButtonKey),
      );
      expect(discoverRefreshRect.top, greaterThanOrEqualTo(topCapsuleBottom));

      final lastDiscoverCard = find.byKey(
        DiscoverPage.regionCardKey(manyTracks.length - 1),
      );
      await tester.scrollUntilVisible(
        lastDiscoverCard,
        300,
        scrollable: find
            .descendant(
              of: find.byType(DiscoverPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(lastDiscoverCard).bottom,
        lessThanOrEqualTo(playerBarTop),
      );

      // Library: tab bar clears top capsule; last liked track scrolls above PlayerBar.
      await tester.tap(
        find.byKey(BiliBeatsShell.navItemKey(AppSection.library)),
      );
      await tester.pumpAndSettle();
      final libraryTabRect = tester.getRect(
        find.byKey(LibraryPage.likedTabKey),
      );
      expect(libraryTabRect.top, greaterThanOrEqualTo(topCapsuleBottom));

      final lastLibraryTrack = find.byKey(
        LibraryPage.trackRowKey(manyTracks.length - 1),
      );
      await tester.scrollUntilVisible(
        lastLibraryTrack,
        300,
        scrollable: find
            .descendant(
              of: find.byType(LibraryPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(lastLibraryTrack).bottom,
        lessThanOrEqualTo(playerBarTop),
      );

      // Search: mode bar clears top capsule; last result scrolls above PlayerBar.
      await tester.enterText(
        find.byKey(BiliBeatsShell.searchFieldKey),
        'synth',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      final searchModeRect = tester.getRect(
        find.byKey(SearchPage.videosTabKey),
      );
      expect(searchModeRect.top, greaterThanOrEqualTo(topCapsuleBottom));

      final lastSearchRow = find.byKey(
        SearchPage.resultRowKey(manyTracks.length - 1),
      );
      await tester.scrollUntilVisible(
        lastSearchRow,
        300,
        scrollable: find
            .descendant(
              of: find.byType(SearchPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(lastSearchRow).bottom,
        lessThanOrEqualTo(playerBarTop),
      );

      // Profile: refresh button clears top capsule; last rank row scrolls above PlayerBar.
      await tester.tap(
        find.byKey(BiliBeatsShell.navItemKey(AppSection.profile)),
      );
      await tester.pumpAndSettle();
      final profileRefreshRect = tester.getRect(
        find.byKey(ProfilePage.refreshButtonKey),
      );
      expect(profileRefreshRect.top, greaterThanOrEqualTo(topCapsuleBottom));

      final lastProfileRow = find.byKey(ProfilePage.rankRowKey(9));
      await tester.scrollUntilVisible(
        lastProfileRow,
        300,
        scrollable: find
            .descendant(
              of: find.byType(ProfilePage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(lastProfileRow).bottom,
        lessThanOrEqualTo(playerBarTop),
      );

      // Settings: header clears top capsule, and final About card scrolls above PlayerBar.
      await tester.tap(
        find.byKey(BiliBeatsShell.navItemKey(AppSection.settings)),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(SettingsPage)),
      );
      final settingsHeaderRect = tester.getRect(
        find.descendant(
          of: find.byType(SettingsPage),
          matching: find.text(l10n.settingsTitle),
        ),
      );
      expect(settingsHeaderRect.top, greaterThanOrEqualTo(topCapsuleBottom));

      final settingsScroll = find
          .descendant(
            of: find.byType(SettingsPage),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text(SettingsPage.appVersion),
        250,
        scrollable: settingsScroll,
      );
      await tester.pumpAndSettle();
      final aboutRect = tester.getRect(find.text(SettingsPage.appVersion));
      expect(aboutRect.bottom, lessThanOrEqualTo(playerBarTop));

      _expectNoFlutterErrors(tester);
    },
  );

  testWidgets(
    'the queue reserves space in a wide window and dismisses in a narrow one',
    (tester) async {
      final api = _FakeBridgeApi();
      addTearDown(api.close);
      await _setSurfaceSize(tester, const Size(1280, 800));
      const stageKey = ValueKey('adaptive_queue_stage');

      await tester.pumpWidget(
        _buildTestApp(
          api: api,
          child: BiliBeatsShell(
            discoverBuilder: (_) => const SizedBox.expand(key: stageKey),
            lyricsOverlayBuilder: (_, _) =>
                const SizedBox.expand(key: ValueKey('adaptive_queue_lyrics')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(PlayerBar.queueButtonKey));
      await tester.pumpAndSettle();
      final queue = find.byType(QueueDrawer);
      final stage = find.byKey(stageKey);
      expect(tester.getRect(stage).right, lessThan(tester.getRect(queue).left));

      await tester.tap(find.byKey(PlayerBar.lyricsButtonKey));
      await tester.pumpAndSettle();
      final lyrics = find.byKey(const ValueKey('adaptive_queue_lyrics'));
      expect(lyrics, findsOneWidget);
      await tester.tap(find.byKey(PlayerBar.queueButtonKey));
      await tester.pumpAndSettle();
      expect(lyrics, findsNothing);
      expect(queue.hitTestable(), findsOneWidget);

      await _setSurfaceSize(tester, const Size(800, 600));
      await tester.pumpAndSettle();
      expect(tester.getRect(stage).right, 800 - BiliBeatsLayout.sideGutter);
      expect(
        tester.getRect(stage).left,
        BiliBeatsLayout.iconRailWidth + BiliBeatsLayout.islandMargin,
      );
      await tester.tapAt(Offset(tester.getRect(stage).left + 24, 200));
      await tester.pumpAndSettle();
      expect(queue, findsNothing);
      _expectNoFlutterErrors(tester);
    },
  );

  testWidgets('clearing search resets the results and keeps keyboard focus', (
    tester,
  ) async {
    final api = _FakeBridgeApi();
    addTearDown(api.close);
    await _setSurfaceSize(tester, const Size(800, 600));
    await tester.pumpWidget(
      _buildTestApp(
        api: api,
        child: BiliBeatsShell(
          searchBuilder: (_, query) => Center(child: Text('query:$query')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(BiliBeatsShell.navItemKey(AppSection.search)));
    await tester.pumpAndSettle();

    final field = find.byKey(BiliBeatsShell.searchFieldKey);
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    await tester.enterText(field, 'album');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('query:album'), findsOneWidget);

    await tester.tap(find.byKey(BiliBeatsShell.searchClearKey));
    await tester.pumpAndSettle();
    expect(find.text('query:'), findsOneWidget);
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
  });

  for (final size in const <Size>[Size(960, 640), Size(1280, 800)]) {
    for (final localeCode in const <String>['zh', 'en']) {
      for (final themeMode in const <ThemeMode>[
        ThemeMode.light,
        ThemeMode.dark,
      ]) {
        testWidgets(
          'zero overflow across all 5 tabs and open QueueDrawer at ${size.width.toInt()}x${size.height.toInt()} ($localeCode, ${themeMode.name})',
          (tester) async {
            await _setSurfaceSize(tester, size);
            final sampleList = List<Track>.generate(
              6,
              (i) => _sampleTrack(i + 1),
            );
            final api = _FakeBridgeApi(
              prefs: AppPreferences(
                themeMode: themeMode == ThemeMode.dark ? 'dark' : 'light',
                locale: localeCode,
                motionMode: 'standard',
                audioQuality: AudioQuality.high,
                volume: 0.7,
                playMode: PlayMode.sequential,
              ),
              queueItems: sampleList,
              toplistItems: sampleList,
              regionItems: sampleList,
              likedItems: sampleList,
              searchItems: sampleList,
              stats: _populatedStats(),
            );
            addTearDown(api.close);

            await tester.pumpWidget(
              _buildTestApp(
                api: api,
                themeMode: themeMode,
                locale: Locale(localeCode),
                child: const BiliBeatsShell(),
              ),
            );
            await tester.pumpAndSettle();
            _expectNoFlutterErrors(tester);

            // Open floating QueueDrawer while checking all 5 tabs.
            await tester.tap(find.byKey(PlayerBar.queueButtonKey));
            await tester.pumpAndSettle();
            _expectNoFlutterErrors(tester);

            for (final section in AppSection.values) {
              await tester.tap(find.byKey(BiliBeatsShell.navItemKey(section)));
              await tester.pumpAndSettle();
              _expectNoFlutterErrors(tester);
            }
          },
        );
      }
    }
  }
}
