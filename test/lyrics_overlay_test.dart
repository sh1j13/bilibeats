import 'dart:async';
import 'dart:ui' show FragmentProgram, Tristate;

import 'package:bilibeats/app/app.dart';
import 'package:bilibeats/app/shell_page.dart';
import 'package:bilibeats/core/bridge/api.dart';
import 'package:bilibeats/core/bridge/bridge_session.dart';
import 'package:bilibeats/core/bridge/frb_generated.dart';
import 'package:bilibeats/core/l10n/generated/app_localizations.dart';
import 'package:bilibeats/core/theme/app_theme.dart';
import 'package:bilibeats/features/lyrics/lyrics_overlay.dart';
import 'package:bilibeats/shared/shaders/fluid_glow_background.dart';
import 'package:bilibeats/shared/utils/local_toast.dart';
import 'package:bilibeats/shared/widgets/artwork_image.dart';
import 'package:bilibeats/shared/widgets/player_bar.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Track _track({
  String bvid = 'BV1lyrics',
  String cid = '101',
  String title = 'Starlight Resonance',
  String artist = 'Midnight Synth Ensemble',
  int durationSecs = 180,
  String coverUrl = '',
}) {
  return Track(
    id: TrackId(bvid: bvid, cid: cid),
    title: title,
    artist: Artist(id: '42', name: artist),
    durationSecs: BigInt.from(durationSecs),
    coverUrl: coverUrl,
    pageCount: 1,
  );
}

LyricsDocument _sampleLyrics({
  String source = 'lrclib',
  int offsetMs = 0,
  bool withTranslations = true,
}) {
  return LyricsDocument(
    source: source,
    offsetMs: offsetMs,
    lines: [
      LyricLine(
        timeMs: BigInt.from(1000),
        text: 'First line glowing softly',
        translation: withTranslations ? '第一行温柔亮起' : null,
        words: const [],
      ),
      LyricLine(
        timeMs: BigInt.from(5000),
        text: 'Second line rides the beat',
        translation: withTranslations ? '第二行随节拍起伏' : '   ',
        words: const [],
      ),
      LyricLine(
        timeMs: BigInt.from(10000),
        text: 'Third line echoes through space',
        translation: withTranslations ? '第三行在星海回荡' : null,
        words: const [],
      ),
    ],
  );
}

class _FakeBridgeApi implements RustLibApi {
  final statesController = StreamController<EngineStates>.broadcast();
  final clockController = StreamController<PlaybackClockAnchor>.broadcast();
  final queueController = StreamController<QueueSnapshot>.broadcast();
  final lyricsController = StreamController<LyricsDocument?>.broadcast();
  final authController = StreamController<AuthStatus>.broadcast();
  final toastsController = StreamController<ToastEvent>.broadcast();

  final List<Track> liked = [];
  final List<BigInt> seekCalls = [];
  int prevCalls = 0;
  int nextCalls = 0;
  int togglePauseCalls = 0;
  Object? seekError;
  Object? transportError;
  Object? toggleLikeError;
  AppPreferences prefs = const AppPreferences(
    themeMode: 'dark',
    locale: 'en',
    motionMode: 'immersive',
    audioQuality: AudioQuality.high,
    volume: 0.8,
    playMode: PlayMode.sequential,
  );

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
  Future<void> crateApiNextTrack() async {
    final err = transportError;
    if (err != null) throw err;
    nextCalls++;
  }

  @override
  Future<void> crateApiPrevTrack() async {
    final err = transportError;
    if (err != null) throw err;
    prevCalls++;
  }

  @override
  Future<void> crateApiTogglePause() async {
    final err = transportError;
    if (err != null) throw err;
    togglePauseCalls++;
  }

  @override
  Future<void> crateApiSeekMs({required BigInt positionMs}) async {
    final err = seekError;
    if (err != null) throw err;
    seekCalls.add(positionMs);
  }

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
  }) async => const [];

  @override
  Future<BvidLookupResult> crateApiLookupBvid({required String bvid}) async {
    throw UnimplementedError();
  }

  @override
  Future<QrLoginInfo> crateApiStartQrLogin() async {
    throw UnimplementedError();
  }

  @override
  Future<QrPollResult> crateApiPollQrLogin({required String qrcodeKey}) async {
    throw UnimplementedError();
  }

  @override
  Future<AuthStatus> crateApiRestoreSession() async =>
      const AuthStatus(loggedIn: false);

  @override
  Future<AuthStatus> crateApiLogout() async =>
      const AuthStatus(loggedIn: false);

  @override
  Future<AuthStatus> crateApiAuthStatus() async =>
      const AuthStatus(loggedIn: false);

  @override
  Future<List<Track>> crateApiListLiked() async => List<Track>.of(liked);

  @override
  Future<bool> crateApiToggleLike({required Track track}) async {
    final err = toggleLikeError;
    if (err != null) throw err;
    final idx = liked.indexWhere((t) => t.id == track.id);
    if (idx >= 0) {
      liked.removeAt(idx);
      return false;
    }
    liked.add(track);
    return true;
  }

  @override
  Future<List<Track>> crateApiListRecent({required BigInt limit}) async =>
      const [];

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
    items: const [],
    positionMs: BigInt.zero,
    playMode: PlayMode.sequential,
  );

  @override
  Future<List<Track>> crateApiFetchToplist() async => const [];

  @override
  Future<List<Track>> crateApiFetchRegionRcmd({
    required int page,
    required int count,
  }) async => const [];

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
  }) async => offsetMs.clamp(-10000, 10000);

  @override
  Future<ListeningStats> crateApiGetListeningStats() async => ListeningStats(
    totalListenedMs: BigInt.zero,
    totalPlays: BigInt.zero,
    uniqueTracks: BigInt.zero,
    weeklyTop: const [],
    allTimeTop: const [],
    annualTags: const [],
    weeklyDailyCounts: U64Array7.init(),
    timeDistributionPct: U8Array4.init(),
  );
}

Future<void> _setSurfaceSize(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });
}

Widget _wrapOverlay({
  Key? scopeKey,
  required _FakeBridgeApi api,
  required Widget child,
  Locale locale = const Locale('en'),
  ThemeData? theme,
  ProviderContainer? container,
}) {
  final app = MaterialApp(
    theme: theme ?? BiliBeatsTheme.dark(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
  if (container != null) {
    return UncontrolledProviderScope(container: container, child: app);
  }
  return ProviderScope(
    key: scopeKey,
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
    child: app,
  );
}

LyricsDocument _longLyrics({int count = 30, int stepMs = 2000}) {
  return LyricsDocument(
    source: 'lrclib',
    offsetMs: 0,
    lines: [
      for (var i = 0; i < count; i++)
        LyricLine(
          timeMs: BigInt.from(i * stepMs),
          text: 'Lyric line $i keeps the rhythm moving along',
          words: const [],
        ),
    ],
  );
}

bool _isLineActive(WidgetTester tester, int index) {
  final semantics = tester.getSemantics(
    find.byKey(LyricsOverlay.lineKey(index)),
  );
  return semantics.flagsCollection.isSelected == Tristate.isTrue;
}

ScrollPosition _lyricsScrollPosition(WidgetTester tester) {
  final scrollable = tester.state<ScrollableState>(
    find.ancestor(
      of: find.byKey(LyricsOverlay.lineKey(0)),
      matching: find.byType(Scrollable),
    ),
  );
  return scrollable.position;
}

void main() {
  testWidgets(
    'renders LRC lines and tracks active line via local Ticker + LyricsClock interpolation',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi();
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrapOverlay(
          api: api,
          child: LyricsOverlay(onClose: () {}),
        ),
      );
      await tester.pump();

      final track = _track();
      api.queueController.add(
        QueueSnapshot(
          items: [track],
          currentIndex: BigInt.zero,
          positionMs: BigInt.zero,
          playMode: PlayMode.sequential,
        ),
      );
      api.lyricsController.add(_sampleLyrics());
      api.statesController.add(
        const EngineStates(
          playback: PlaybackState.playing,
          network: NetworkState.streaming,
          outputDevice: OutputDeviceState.ready,
        ),
      );
      // Emit a single playing anchor at 0ms; no further clock events are pushed.
      api.clockController.add(
        PlaybackClockAnchor(
          positionMs: BigInt.zero,
          durationMs: BigInt.from(180000),
          monotonicAnchorMs: BigInt.from(100),
          isPlaying: true,
          playbackRate: 1.0,
        ),
      );
      await tester.pump();
      await tester.pump();
      // First frame anchors Flutter Ticker._startTime before fake-clock advances.
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.text('First line glowing softly'), findsOneWidget);
      expect(find.text('Second line rides the beat'), findsOneWidget);
      expect(find.text('Third line echoes through space'), findsOneWidget);
      final lineRect = tester.getRect(find.byKey(LyricsOverlay.lineKey(0)));
      final lyricTextRect = tester.getRect(
        find.text('First line glowing softly'),
      );
      expect((lyricTextRect.center.dx - lineRect.center.dx).abs(), lessThan(4));
      expect(_isLineActive(tester, 0), isFalse);
      expect(_isLineActive(tester, 1), isFalse);
      expect(_isLineActive(tester, 2), isFalse);

      // Advance fake clock 1.5s -> line 0 active without new Rust anchor.
      await tester.pump(const Duration(milliseconds: 1500));
      expect(_isLineActive(tester, 0), isTrue);
      expect(_isLineActive(tester, 1), isFalse);
      expect(_isLineActive(tester, 2), isFalse);

      // Advance fake clock another 4s (5.5s total) -> line 1 active.
      await tester.pump(const Duration(milliseconds: 4000));
      expect(_isLineActive(tester, 0), isFalse);
      expect(_isLineActive(tester, 1), isTrue);
      expect(_isLineActive(tester, 2), isFalse);

      // Advance fake clock another 5s (10.5s total) -> line 2 active.
      await tester.pump(const Duration(milliseconds: 5000));
      expect(_isLineActive(tester, 0), isFalse);
      expect(_isLineActive(tester, 1), isFalse);
      expect(_isLineActive(tester, 2), isTrue);

      // Pause at 1200ms -> snaps back immediately and freezes (does not advance).
      api.clockController.add(
        PlaybackClockAnchor(
          positionMs: BigInt.from(1200),
          durationMs: BigInt.from(180000),
          monotonicAnchorMs: BigInt.from(12000),
          isPlaying: false,
          playbackRate: 1.0,
        ),
      );
      await tester.pump();
      expect(_isLineActive(tester, 0), isTrue);

      await tester.pump(const Duration(seconds: 12));
      expect(_isLineActive(tester, 0), isTrue);
      expect(_isLineActive(tester, 2), isFalse);

      // Offset shifts active line calculation (effectivePos = positionMs + offsetMs).
      api.lyricsController.add(_sampleLyrics(offsetMs: 4000));
      await tester.pump();
      expect(_isLineActive(tester, 1), isTrue);

      // Track switch replaces lyrics immediately.
      api.lyricsController.add(
        LyricsDocument(
          source: 'netease',
          offsetMs: 0,
          lines: [
            LyricLine(
              timeMs: BigInt.from(0),
              text: 'Brand new song line',
              words: const [],
            ),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Brand new song line'), findsOneWidget);
      expect(_isLineActive(tester, 0), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'tapping any lyric line calls seekMs and surfaces errors via toast',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi();
      addTearDown(api.close);

      final container = ProviderContainer(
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
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        _wrapOverlay(
          api: api,
          container: container,
          child: LyricsOverlay(onClose: () {}),
        ),
      );
      await tester.pump();

      api.queueController.add(
        QueueSnapshot(
          items: [_track()],
          currentIndex: BigInt.zero,
          positionMs: BigInt.zero,
          playMode: PlayMode.sequential,
        ),
      );
      api.lyricsController.add(_sampleLyrics());
      await tester.pump();

      await tester.tap(find.byKey(LyricsOverlay.lineKey(2)));
      await tester.pump();
      expect(api.seekCalls, [BigInt.from(10000)]);

      api.seekError = const BridgeError(
        code: 'seek_err',
        message: 'seek failed',
      );
      await tester.tap(find.byKey(LyricsOverlay.lineKey(1)));
      await tester.pump();
      final toast = container.read(localToastProvider);
      expect(toast, isNotNull);
      expect(toast!.event.level, ToastLevel.error);
      expect(toast.event.message, contains('seek failed'));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'shows translation toggle only when translations exist and toggles subtitles',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi();
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrapOverlay(
          api: api,
          child: LyricsOverlay(onClose: () {}),
        ),
      );
      await tester.pump();

      api.lyricsController.add(_sampleLyrics(withTranslations: false));
      await tester.pump();
      expect(find.byKey(LyricsOverlay.translationToggleKey), findsNothing);

      api.lyricsController.add(_sampleLyrics(withTranslations: true));
      await tester.pump();
      expect(find.byKey(LyricsOverlay.translationToggleKey), findsOneWidget);
      expect(find.byKey(LyricsOverlay.translationTextKey(0)), findsOneWidget);
      expect(find.text('第一行温柔亮起'), findsOneWidget);

      await tester.tap(find.byKey(LyricsOverlay.translationToggleKey));
      await tester.pump();
      expect(find.byKey(LyricsOverlay.translationTextKey(0)), findsNothing);
      expect(find.text('第一行温柔亮起'), findsNothing);

      await tester.tap(find.byKey(LyricsOverlay.translationToggleKey));
      await tester.pump();
      expect(find.byKey(LyricsOverlay.translationTextKey(0)), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'renders clean empty/instrumental state when lyrics are null or empty',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi();
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrapOverlay(
          api: api,
          child: LyricsOverlay(onClose: () {}),
        ),
      );
      await tester.pump();

      expect(find.byKey(LyricsOverlay.emptyStateKey), findsOneWidget);
      expect(find.text('No lyrics available'), findsOneWidget);
      expect(find.text('Play a track to view synced lyrics'), findsOneWidget);

      api.queueController.add(
        QueueSnapshot(
          items: [_track(title: 'Ambient Rain')],
          currentIndex: BigInt.zero,
          positionMs: BigInt.zero,
          playMode: PlayMode.sequential,
        ),
      );
      api.lyricsController.add(
        const LyricsDocument(source: 'bili', lines: [], offsetMs: 0),
      );
      await tester.pump();

      expect(find.byKey(LyricsOverlay.emptyStateKey), findsOneWidget);
      expect(find.text('Ambient Rain'), findsOneWidget);
      expect(find.text('No lyrics available'), findsOneWidget);

      api.queueController.add(
        QueueSnapshot(
          items: [
            _track(title: '【Hi-Res无损】邓紫棋-唯一「你真的懂唯一的定义」', artist: '索性自挂东南枝'),
          ],
          currentIndex: BigInt.zero,
          positionMs: BigInt.zero,
          playMode: PlayMode.sequential,
        ),
      );
      await tester.pump();

      expect(find.text('唯一「你真的懂唯一的定义」'), findsOneWidget);
      expect(find.text('邓紫棋'), findsOneWidget);
      expect(find.text('索性自挂东南枝'), findsNothing);
      final artworkRect = tester.getRect(find.byType(ArtworkImage).first);
      final titleRect = tester.getRect(find.text('唯一「你真的懂唯一的定义」'));
      final artistRect = tester.getRect(find.text('邓紫棋'));
      expect((titleRect.center.dx - artworkRect.center.dx).abs(), lessThan(8));
      expect((artistRect.center.dx - artworkRect.center.dx).abs(), lessThan(8));
      expect(find.text('【Hi-Res无损】邓紫棋-唯一「你真的懂唯一的定义」'), findsNothing);
      expect(find.byKey(LyricsOverlay.translationToggleKey), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'wires transport controls, like, close, and surfaces command errors to toast',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi();
      addTearDown(api.close);

      var closed = 0;
      final container = ProviderContainer(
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
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        _wrapOverlay(
          api: api,
          container: container,
          child: LyricsOverlay(onClose: () => closed++),
        ),
      );
      await tester.pump();

      final track = _track();
      api.queueController.add(
        QueueSnapshot(
          items: [track],
          currentIndex: BigInt.zero,
          positionMs: BigInt.zero,
          playMode: PlayMode.sequential,
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(LyricsOverlay.prevButtonKey));
      await tester.tap(find.byKey(LyricsOverlay.playPauseButtonKey));
      await tester.tap(find.byKey(LyricsOverlay.nextButtonKey));
      await tester.tap(find.byKey(LyricsOverlay.likeButtonKey));
      await tester.tap(find.byKey(LyricsOverlay.closeButtonKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(api.prevCalls, 1);
      expect(api.togglePauseCalls, 1);
      expect(api.nextCalls, 1);
      expect(api.liked, [track]);
      expect(closed, 1);

      api.transportError = const BridgeError(
        code: 'engine_err',
        message: 'transport unavailable',
      );
      await tester.tap(find.byKey(LyricsOverlay.playPauseButtonKey));
      await tester.pump();
      expect(
        container.read(localToastProvider)?.event.message,
        contains('transport unavailable'),
      );

      api.toggleLikeError = const BridgeError(
        code: 'db_err',
        message: 'like write failed',
      );
      await tester.tap(find.byKey(LyricsOverlay.likeButtonKey));
      await tester.pump();
      expect(
        container.read(localToastProvider)?.event.message,
        contains('like write failed'),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'binds FluidGlowBackground to motionMode and freezes when paused, idle, or reduced',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final program = await FragmentProgram.fromAsset(
        'shaders/fluid_glow.frag',
      );
      final api = _FakeBridgeApi();
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrapOverlay(
          api: api,
          child: LyricsOverlay(onClose: () {}, glowProgramOverride: program),
        ),
      );
      await tester.pumpAndSettle();

      FluidGlowBackground glowWidget() =>
          tester.widget<FluidGlowBackground>(find.byType(FluidGlowBackground));
      FluidGlowBackgroundState glowState() => tester
          .state<FluidGlowBackgroundState>(find.byType(FluidGlowBackground));

      // Default idle: shader loaded, animation frozen.
      expect(glowWidget().reducedMotion, isFalse);
      expect(glowWidget().animate, isFalse);
      expect(glowState().isTickerActive, isFalse);

      // Immersive + playing -> animates shader.
      api.statesController.add(
        const EngineStates(
          playback: PlaybackState.playing,
          network: NetworkState.streaming,
          outputDevice: OutputDeviceState.ready,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(glowWidget().reducedMotion, isFalse);
      expect(glowWidget().animate, isTrue);
      expect(glowState().isTickerActive, isTrue);
      expect(find.byKey(FluidGlowBackground.shaderPaintKey), findsOneWidget);

      // Immersive + paused -> freezes shader immediately.
      api.statesController.add(
        const EngineStates(
          playback: PlaybackState.paused,
          network: NetworkState.streaming,
          outputDevice: OutputDeviceState.ready,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(glowWidget().animate, isFalse);
      expect(glowState().isTickerActive, isFalse);

      // Switch to standard motionMode and resume playing -> animates.
      final apiStandard = _FakeBridgeApi()
        ..prefs = const AppPreferences(
          themeMode: 'light',
          locale: 'en',
          motionMode: 'standard',
          audioQuality: AudioQuality.high,
          volume: 0.8,
          playMode: PlayMode.sequential,
        );
      addTearDown(apiStandard.close);
      await tester.pumpWidget(
        _wrapOverlay(
          scopeKey: const ValueKey<String>('scope_standard'),
          api: apiStandard,
          theme: BiliBeatsTheme.light(),
          child: LyricsOverlay(onClose: () {}, glowProgramOverride: program),
        ),
      );
      await tester.pump();
      await tester.pump();
      apiStandard.statesController.add(
        const EngineStates(
          playback: PlaybackState.playing,
          network: NetworkState.streaming,
          outputDevice: OutputDeviceState.ready,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(glowWidget().reducedMotion, isFalse);
      expect(glowWidget().animate, isTrue);
      expect(glowState().isTickerActive, isTrue);

      // Switch to reduced motionMode while playing -> forces reducedMotion + fallback gradient.
      final apiReduced = _FakeBridgeApi()
        ..prefs = const AppPreferences(
          themeMode: 'light',
          locale: 'en',
          motionMode: 'reduced',
          audioQuality: AudioQuality.high,
          volume: 0.8,
          playMode: PlayMode.sequential,
        );
      addTearDown(apiReduced.close);
      await tester.pumpWidget(
        _wrapOverlay(
          scopeKey: const ValueKey<String>('scope_reduced'),
          api: apiReduced,
          theme: BiliBeatsTheme.light(),
          child: LyricsOverlay(onClose: () {}, glowProgramOverride: program),
        ),
      );
      await tester.pump();
      await tester.pump();
      apiReduced.statesController.add(
        const EngineStates(
          playback: PlaybackState.playing,
          network: NetworkState.streaming,
          outputDevice: OutputDeviceState.ready,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(glowWidget().reducedMotion, isTrue);
      expect(glowWidget().animate, isFalse);
      expect(glowState().isTickerActive, isFalse);
      expect(
        find.byKey(FluidGlowBackground.fallbackGradientKey),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  for (final size in const [Size(960, 640), Size(1280, 800)]) {
    for (final locale in const ['zh', 'en']) {
      testWidgets(
        'renders LyricsOverlay inside BiliBeatsShell overflow-free at ${size.width.toInt()}x${size.height.toInt()} in $locale',
        (tester) async {
          await _setSurfaceSize(tester, size);
          final api = _FakeBridgeApi()
            ..prefs = AppPreferences(
              themeMode: locale == 'zh' ? 'light' : 'dark',
              locale: locale,
              motionMode: 'reduced',
              audioQuality: AudioQuality.high,
              volume: 0.8,
              playMode: PlayMode.sequential,
            );
          addTearDown(api.close);

          await tester.pumpWidget(
            ProviderScope(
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
              child: const BiliBeatsApp(),
            ),
          );
          await tester.pumpAndSettle();

          api.queueController.add(
            QueueSnapshot(
              items: [
                _track(
                  title: 'A Very Long Symphonic Title That Wraps Cleanly Across Two Lines',
                  artist: 'Very Long Ensemble Artist Name For Overflow Checks',
                ),
              ],
              currentIndex: BigInt.zero,
              positionMs: BigInt.from(2000),
              playMode: PlayMode.sequential,
            ),
          );
          api.lyricsController.add(_sampleLyrics());
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(PlayerBar.lyricsButtonKey));
          await tester.pumpAndSettle();

          expect(find.byType(LyricsOverlay), findsOneWidget);
          expect(find.text('First line glowing softly'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(LyricsOverlay.closeButtonKey));
          await tester.pumpAndSettle();
          expect(find.byType(LyricsOverlay), findsNothing);
          expect(find.byKey(BiliBeatsShell.searchFieldKey), findsOneWidget);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        },
      );
    }
  }

  testWidgets(
    'auto-scrolls long lyric lists smoothly in immersive mode and jumps instantly in reduced motion',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final apiImmersive = _FakeBridgeApi()
        ..prefs = const AppPreferences(
          themeMode: 'dark',
          locale: 'en',
          motionMode: 'immersive',
          audioQuality: AudioQuality.high,
          volume: 0.8,
          playMode: PlayMode.sequential,
        );
      addTearDown(apiImmersive.close);

      await tester.pumpWidget(
        _wrapOverlay(
          scopeKey: const ValueKey<String>('scope_scroll_immersive'),
          api: apiImmersive,
          child: LyricsOverlay(onClose: () {}),
        ),
      );
      await tester.pump();
      await tester.pump();

      apiImmersive.lyricsController.add(_longLyrics(count: 30, stepMs: 2000));
      apiImmersive.clockController.add(
        PlaybackClockAnchor(
          positionMs: BigInt.zero,
          durationMs: BigInt.from(120000),
          monotonicAnchorMs: BigInt.zero,
          isPlaying: false,
          playbackRate: 1.0,
        ),
      );
      await tester.pumpAndSettle();

      final immersivePosition = _lyricsScrollPosition(tester);
      expect(immersivePosition.maxScrollExtent, greaterThan(200));
      expect(immersivePosition.pixels, 0.0);

      // Jump to line 20 (40s) -> animates smoothly over motionSlow (360ms).
      apiImmersive.clockController.add(
        PlaybackClockAnchor(
          positionMs: BigInt.from(40000),
          durationMs: BigInt.from(120000),
          monotonicAnchorMs: BigInt.from(1000),
          isPlaying: false,
          playbackRate: 1.0,
        ),
      );
      await tester.pump();
      await tester.pump();
      // First frame anchors scroll Ticker._startTime; next pump samples mid-animation.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 100));
      final midOffset = immersivePosition.pixels;

      await tester.pumpAndSettle();
      final finalOffset = immersivePosition.pixels;
      expect(_isLineActive(tester, 20), isTrue);
      expect(finalOffset, greaterThan(200));
      expect(midOffset, greaterThan(0));
      expect(midOffset, lessThan(finalOffset));

      // Reduced motion -> jumps immediately (Duration.zero) with no scroll animation frames.
      final apiReduced = _FakeBridgeApi()
        ..prefs = const AppPreferences(
          themeMode: 'dark',
          locale: 'en',
          motionMode: 'reduced',
          audioQuality: AudioQuality.high,
          volume: 0.8,
          playMode: PlayMode.sequential,
        );
      addTearDown(apiReduced.close);

      await tester.pumpWidget(
        _wrapOverlay(
          scopeKey: const ValueKey<String>('scope_scroll_reduced'),
          api: apiReduced,
          child: LyricsOverlay(onClose: () {}),
        ),
      );
      await tester.pump();
      await tester.pump();

      apiReduced.lyricsController.add(_longLyrics(count: 30, stepMs: 2000));
      apiReduced.clockController.add(
        PlaybackClockAnchor(
          positionMs: BigInt.zero,
          durationMs: BigInt.from(120000),
          monotonicAnchorMs: BigInt.zero,
          isPlaying: false,
          playbackRate: 1.0,
        ),
      );
      await tester.pumpAndSettle();

      final reducedPosition = _lyricsScrollPosition(tester);
      expect(reducedPosition.pixels, 0.0);

      apiReduced.clockController.add(
        PlaybackClockAnchor(
          positionMs: BigInt.from(40000),
          durationMs: BigInt.from(120000),
          monotonicAnchorMs: BigInt.from(1000),
          isPlaying: false,
          playbackRate: 1.0,
        ),
      );
      await tester.pump();
      await tester.pump();
      // Post-frame callback executes jumpTo with Duration.zero immediately.
      final reducedImmediateOffset = reducedPosition.pixels;
      expect(_isLineActive(tester, 20), isTrue);
      expect(reducedImmediateOffset, greaterThan(200));
      // Flush the single repaint frame from jumpTo; no scroll animation frames remain.
      await tester.pump(const Duration(milliseconds: 16));
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      await tester.pumpAndSettle();
      expect(reducedPosition.pixels, reducedImmediateOffset);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'freezes Ticker while hidden and catches up on resume including anchors arriving while hidden',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      var fakeNow = Duration.zero;
      final api = _FakeBridgeApi()
        ..prefs = const AppPreferences(
          themeMode: 'dark',
          locale: 'en',
          motionMode: 'reduced',
          audioQuality: AudioQuality.high,
          volume: 0.8,
          playMode: PlayMode.sequential,
        );
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrapOverlay(
          scopeKey: const ValueKey<String>('scope_lifecycle'),
          api: api,
          child: LyricsOverlay(
            onClose: () {},
            elapsedNowOverride: () => fakeNow,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      api.queueController.add(
        QueueSnapshot(
          items: [_track()],
          currentIndex: BigInt.zero,
          positionMs: BigInt.zero,
          playMode: PlayMode.sequential,
        ),
      );
      api.lyricsController.add(_sampleLyrics());
      api.clockController.add(
        PlaybackClockAnchor(
          positionMs: BigInt.zero,
          durationMs: BigInt.from(180000),
          monotonicAnchorMs: BigInt.zero,
          isPlaying: true,
          playbackRate: 1.0,
        ),
      );
      await tester.pump();
      await tester.pump();
      // Anchor Ticker._startTime before advancing fake frames.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 1500));
      expect(_isLineActive(tester, 0), isTrue);
      expect(SchedulerBinding.instance.hasScheduledFrame, isTrue);

      // Hide app: Ticker stops immediately and does not advance during fake pumps.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

      await tester.pump(const Duration(seconds: 6));
      expect(_isLineActive(tester, 0), isTrue);
      expect(_isLineActive(tester, 1), isFalse);

      // Advance real-time clock while hidden and resume -> catches up to line 1 (5000ms).
      fakeNow += const Duration(milliseconds: 4000);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(_isLineActive(tester, 1), isTrue);
      expect(SchedulerBinding.instance.hasScheduledFrame, isTrue);

      // Pause app, emit a NEW playing anchor while hidden, advance 11s, then resume
      // -> must preserve _hiddenAt and catch up to line 2 (10000ms).
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

      api.clockController.add(
        PlaybackClockAnchor(
          positionMs: BigInt.zero,
          durationMs: BigInt.from(180000),
          monotonicAnchorMs: BigInt.from(20000),
          isPlaying: true,
          playbackRate: 1.0,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      expect(_isLineActive(tester, 0), isFalse);
      expect(_isLineActive(tester, 2), isFalse);

      fakeNow += const Duration(milliseconds: 11000);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(_isLineActive(tester, 2), isTrue);
      expect(SchedulerBinding.instance.hasScheduledFrame, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets('does not show lyric timing offset controls', (tester) async {
    await _setSurfaceSize(tester, const Size(1280, 800));
    final api = _FakeBridgeApi();
    addTearDown(api.close);

    await tester.pumpWidget(
      _wrapOverlay(
        api: api,
        child: LyricsOverlay(onClose: () {}),
      ),
    );
    await tester.pump();

    api.queueController.add(
      QueueSnapshot(
        items: [_track(bvid: 'BV1off', cid: '777')],
        currentIndex: BigInt.zero,
        positionMs: BigInt.from(4800),
        playMode: PlayMode.sequential,
      ),
    );
    api.lyricsController.add(_sampleLyrics(offsetMs: 0));
    api.clockController.add(
      PlaybackClockAnchor(
        positionMs: BigInt.from(4800),
        durationMs: BigInt.from(180000),
        monotonicAnchorMs: BigInt.zero,
        isPlaying: false,
        playbackRate: 1.0,
      ),
    );
    await tester.pump();

    expect(find.text('-200ms'), findsNothing);
    expect(find.text('+200ms'), findsNothing);
    expect(find.text('0 ms'), findsNothing);
    expect(find.byKey(LyricsOverlay.playPauseButtonKey), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
    'clears stale lyrics immediately when currentLyricsProvider emits null on track switch',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi();
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrapOverlay(
          api: api,
          child: LyricsOverlay(onClose: () {}),
        ),
      );
      await tester.pump();

      api.queueController.add(
        QueueSnapshot(
          items: [_track(bvid: 'BV1a', title: 'Track A')],
          currentIndex: BigInt.zero,
          positionMs: BigInt.zero,
          playMode: PlayMode.sequential,
        ),
      );
      api.lyricsController.add(_sampleLyrics());
      await tester.pump();
      expect(find.text('First line glowing softly'), findsOneWidget);

      api.queueController.add(
        QueueSnapshot(
          items: [_track(bvid: 'BV1b', title: 'Track B')],
          currentIndex: BigInt.zero,
          positionMs: BigInt.zero,
          playMode: PlayMode.sequential,
        ),
      );
      api.lyricsController.add(null);
      await tester.pump();

      expect(find.text('First line glowing softly'), findsNothing);
      expect(find.byKey(LyricsOverlay.emptyStateKey), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'unifies play/pause state across button, background, and ticker when EngineStates says paused',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final program = await FragmentProgram.fromAsset(
        'shaders/fluid_glow.frag',
      );
      final api = _FakeBridgeApi();
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrapOverlay(
          api: api,
          child: LyricsOverlay(onClose: () {}, glowProgramOverride: program),
        ),
      );
      await tester.pumpAndSettle();

      api.lyricsController.add(_sampleLyrics());
      api.clockController.add(
        PlaybackClockAnchor(
          positionMs: BigInt.zero,
          durationMs: BigInt.from(180000),
          monotonicAnchorMs: BigInt.zero,
          isPlaying: true,
          playbackRate: 1.0,
        ),
      );
      api.statesController.add(
        const EngineStates(
          playback: PlaybackState.paused,
          network: NetworkState.streaming,
          outputDevice: OutputDeviceState.ready,
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      final glow = tester.widget<FluidGlowBackground>(
        find.byType(FluidGlowBackground),
      );
      expect(glow.animate, isFalse);
      expect(
        tester
            .state<FluidGlowBackgroundState>(find.byType(FluidGlowBackground))
            .isTickerActive,
        isFalse,
      );
      expect(
        find.descendant(
          of: find.byKey(LyricsOverlay.playPauseButtonKey),
          matching: find.byIcon(Icons.play_arrow_rounded),
        ),
        findsOneWidget,
      );
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      await tester.pump(const Duration(seconds: 2));
      expect(_isLineActive(tester, 0), isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'wraps occluded shell body in ExcludeFocus while LyricsOverlay is open',
    (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi()
        ..prefs = const AppPreferences(
          themeMode: 'dark',
          locale: 'en',
          motionMode: 'reduced',
          audioQuality: AudioQuality.high,
          volume: 0.8,
          playMode: PlayMode.sequential,
        );
      addTearDown(api.close);

      await tester.pumpWidget(
        ProviderScope(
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
          child: const BiliBeatsApp(),
        ),
      );
      await tester.pumpAndSettle();

      final excludeFinder = find.ancestor(
        of: find.byKey(BiliBeatsShell.searchFieldKey),
        matching: find.byType(ExcludeFocus),
      );
      expect(excludeFinder, findsWidgets);
      expect(
        tester.widget<ExcludeFocus>(excludeFinder.first).excluding,
        isFalse,
      );

      await tester.tap(find.byKey(PlayerBar.lyricsButtonKey));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ExcludeFocus>(excludeFinder.first).excluding,
        isTrue,
      );

      await tester.tap(find.byKey(LyricsOverlay.closeButtonKey));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ExcludeFocus>(excludeFinder.first).excluding,
        isFalse,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
