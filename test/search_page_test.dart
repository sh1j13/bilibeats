import 'dart:async';

import 'package:bilibeats/app/app.dart';
import 'package:bilibeats/app/shell_page.dart';
import 'package:bilibeats/core/bridge/api.dart';
import 'package:bilibeats/core/bridge/bridge_session.dart';
import 'package:bilibeats/core/bridge/frb_generated.dart';
import 'package:bilibeats/core/l10n/generated/app_localizations.dart';
import 'package:bilibeats/core/theme/app_theme.dart';
import 'package:bilibeats/features/search/search_page.dart';
import 'package:bilibeats/shared/widgets/song_title_line.dart';
import 'package:bilibeats/shared/widgets/track_row.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Track _track(
  String bvid,
  String cid, {
  String title = 'Midnight City',
  String artist = 'Synth Artist',
  int durationSecs = 215,
  String coverUrl = '',
  int pageCount = 1,
  String? partTitle,
}) {
  return Track(
    id: TrackId(bvid: bvid, cid: cid),
    title: title,
    artist: Artist(id: '100', name: artist),
    durationSecs: BigInt.from(durationSecs),
    coverUrl: coverUrl,
    pageCount: pageCount,
    partTitle: partTitle,
  );
}

class _FakeBridgeApi implements RustLibApi {
  final statesController = StreamController<EngineStates>.broadcast();
  final clockController = StreamController<PlaybackClockAnchor>.broadcast();
  final queueController = StreamController<QueueSnapshot>.broadcast();
  final lyricsController = StreamController<LyricsDocument?>.broadcast();
  final authController = StreamController<AuthStatus>.broadcast();
  final toastsController = StreamController<ToastEvent>.broadcast();

  Future<List<Track>> Function(String keyword, int page)? onSearch;
  Future<BvidLookupResult> Function(String bvid)? onLookup;

  final List<(String, int)> searchCalls = [];
  final List<String> lookupCalls = [];
  final List<Track> playedTracks = [];
  final List<(List<Track>, int)> playedQueues = [];
  final List<Track> enqueuedTracks = [];
  final List<Track> liked = [];

  AppPreferences prefs = const AppPreferences(
    themeMode: 'light',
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
  Future<void> crateApiPlayTrack({required Track track}) async {
    playedTracks.add(track);
  }

  @override
  Future<void> crateApiPlayQueue({
    required List<Track> tracks,
    required BigInt startIndex,
  }) async {
    playedQueues.add((List<Track>.of(tracks), startIndex.toInt()));
  }

  @override
  Future<void> crateApiEnqueueTrack({required Track track}) async {
    enqueuedTracks.add(track);
  }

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
  Future<void> crateApiTogglePause() async {}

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
  }) async {
    searchCalls.add((keyword, page));
    if (onSearch != null) {
      return onSearch!(keyword, page);
    }
    return const [];
  }

  @override
  Future<BvidLookupResult> crateApiLookupBvid({required String bvid}) async {
    lookupCalls.add(bvid);
    if (onLookup != null) {
      return onLookup!(bvid);
    }
    throw const BridgeError(code: 'NOT_FOUND', message: 'video not found');
  }

  @override
  Future<QrLoginInfo> crateApiStartQrLogin() async =>
      throw UnimplementedError();

  @override
  Future<QrPollResult> crateApiPollQrLogin({required String qrcodeKey}) async =>
      throw UnimplementedError();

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
  }) async => offsetMs;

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

Widget _wrapWithApi({required _FakeBridgeApi api, required Widget child}) {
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
    child: child,
  );
}

Widget _wrapSearchPage({
  required _FakeBridgeApi api,
  required String query,
  String locale = 'en',
  ThemeData? theme,
}) {
  return _wrapWithApi(
    api: api,
    child: MaterialApp(
      theme: theme ?? BiliBeatsTheme.light(),
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SearchPage(query: query)),
    ),
  );
}

Future<void> _setSurfaceSize(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });
}

Future<void> _submitTopBarSearch(WidgetTester tester, String query) async {
  await tester.enterText(find.byKey(BiliBeatsShell.searchFieldKey), query);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pump();
  await tester.pumpAndSettle();
}

void main() {
  group('extractBvid', () {
    test('detects bare BV IDs and bilibili video URLs', () {
      expect(extractBvid('BV1xx411c7mD'), 'BV1xx411c7mD');
      expect(extractBvid('  BV1xx411c7mD  '), 'BV1xx411c7mD');
      expect(
        extractBvid('https://www.bilibili.com/video/BV1xx411c7mD/'),
        'BV1xx411c7mD',
      );
      expect(
        extractBvid('https://www.bilibili.com/video/BV1xx411c7mD?p=2&t=30'),
        'BV1xx411c7mD',
      );
      expect(
        extractBvid('https://m.bilibili.com/video/BV1xx411c7mD#reply'),
        'BV1xx411c7mD',
      );
      expect(
        extractBvid('http://bilibili.com/video/BV1xx411c7mD'),
        'BV1xx411c7mD',
      );
      expect(
        extractBvid('bilibili.com/video/BV1xx411c7mD'),
        'BV1xx411c7mD',
      );
    });

    test('rejects invalid BV strings, keywords, and non-bilibili hosts', () {
      expect(extractBvid(''), isNull);
      expect(extractBvid('   '), isNull);
      expect(extractBvid('vocaloid'), isNull);
      expect(extractBvid('BV1short'), isNull);
      expect(extractBvid('BV1xx411c7mD remix'), isNull);
      expect(extractBvid('bv1xx411c7mD'), isNull);
      expect(
        extractBvid('https://www.bilibili.com/video/BV1xx411c7mDextra'),
        isNull,
      );
      expect(
        extractBvid('https://evil.example/bilibili.com/video/BV1xx411c7mD'),
        isNull,
      );
    });
  });

  group('TrackRow', () {
    testWidgets(
      'renders metadata, playing indicator, and triggers play/like/enqueue',
      (tester) async {
        await _setSurfaceSize(tester, const Size(640, 200));
        var playCount = 0;
        var likeCount = 0;
        var enqueueCount = 0;

        final track = _track(
          'BV1row0000001',
          '10',
          title: 'A Very Long Track Title That Should Truncate Gracefully',
          artist: 'A Very Long Artist Name That Should Truncate Gracefully',
          durationSecs: 245,
          pageCount: 3,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: BiliBeatsTheme.dark(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Column(
                children: [
                  TrackRow(
                    key: const ValueKey('row_idle'),
                    track: track,
                    isPlaying: false,
                    isLiked: false,
                    index: 1,
                    onPlay: () => playCount++,
                    onToggleLike: () => likeCount++,
                    onEnqueue: () => enqueueCount++,
                  ),
                  TrackRow(
                    key: const ValueKey('row_playing'),
                    track: track,
                    isPlaying: true,
                    isLiked: true,
                    index: 2,
                    onPlay: () => playCount++,
                    onToggleLike: () => likeCount++,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('4:05'), findsNWidgets(2));
        expect(find.text('3 parts'), findsNWidgets(2));
        expect(find.byKey(TrackRow.playingIndicatorKey), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('row_playing')),
            matching: find.byKey(TrackRow.enqueueButtonKey),
          ),
          findsNothing,
        );

        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('row_idle')),
            matching: find.byKey(TrackRow.enqueueButtonKey),
          ),
        );
        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('row_idle')),
            matching: find.byKey(TrackRow.likeButtonKey),
          ),
        );
        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('row_idle')),
            matching: find.byType(SongTitleLine),
          ),
        );
        await tester.pump();

        expect(enqueueCount, 1);
        expect(likeCount, 1);
        expect(playCount, 1);
      },
    );
  });

  group('SearchPage & Shell Integration', () {
    testWidgets('shows empty prompt when query is empty', (tester) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi();
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrapWithApi(
          api: api,
          child: const BiliBeatsApp(initialSection: AppSection.search),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(tester.element(find.byType(SearchPage)));
      expect(find.text(l10n.searchEmpty), findsOneWidget);
      expect(api.searchCalls, isEmpty);
      expect(api.lookupCalls, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets(
      'keyword search via top bar renders TrackRows and supports playQueue, play all, enqueue, like',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final t1 = _track('BV1k11111111', '1', title: 'First Song', durationSecs: 185);
        final t2 = _track('BV1k22222222', '2', title: 'Second Song', durationSecs: 210);
        final api = _FakeBridgeApi()
          ..onSearch = (keyword, page) async => [t1, t2];
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapWithApi(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        await _submitTopBarSearch(tester, 'city pop');

        expect(api.searchCalls, [('city pop', 1)]);
        expect(find.byType(TrackRow), findsNWidgets(2));
        expect(find.text('First Song'), findsOneWidget);
        expect(find.text('Second Song'), findsOneWidget);

        // Tap second row to play queue from index 1.
        await tester.tap(find.text('Second Song'));
        await tester.pump();
        expect(api.playedQueues.single.$1, [t1, t2]);
        expect(api.playedQueues.single.$2, 1);

        // Tap Play All to play from index 0.
        await tester.tap(find.byKey(SearchPage.playAllButtonKey));
        await tester.pump();
        expect(api.playedQueues.last.$1, [t1, t2]);
        expect(api.playedQueues.last.$2, 0);

        // Enqueue first track.
        await tester.tap(
          find.descendant(
            of: find.byKey(SearchPage.resultRowKey(0)),
            matching: find.byKey(TrackRow.enqueueButtonKey),
          ),
        );
        await tester.pump();
        expect(api.enqueuedTracks, [t1]);

        // Like first track and verify heart state updates.
        final row0 = find.byKey(SearchPage.resultRowKey(0));
        await tester.tap(
          find.descendant(
            of: row0,
            matching: find.byKey(TrackRow.likeButtonKey),
          ),
        );
        await tester.pumpAndSettle();
        expect(api.liked, [t1]);
        expect(tester.widget<TrackRow>(row0).isLiked, isTrue);

        // Active queue highlight requires a live non-idle/non-failed EngineStates emission.
        api.queueController.add(
          QueueSnapshot(
            items: [t1, t2],
            currentIndex: BigInt.one,
            positionMs: BigInt.zero,
            playMode: PlayMode.sequential,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<TrackRow>(find.byKey(SearchPage.resultRowKey(1))).isPlaying,
          isFalse,
        );

        api.statesController.add(
          const EngineStates(
            playback: PlaybackState.playing,
            network: NetworkState.streaming,
            outputDevice: OutputDeviceState.ready,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<TrackRow>(find.byKey(SearchPage.resultRowKey(1))).isPlaying,
          isTrue,
        );

        api.statesController.add(
          const EngineStates(
            playback: PlaybackState.failed,
            network: NetworkState.disconnected,
            outputDevice: OutputDeviceState.ready,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<TrackRow>(find.byKey(SearchPage.resultRowKey(1))).isPlaying,
          isFalse,
        );

        api.statesController.add(
          const EngineStates(
            playback: PlaybackState.idle,
            network: NetworkState.disconnected,
            outputDevice: OutputDeviceState.ready,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<TrackRow>(find.byKey(SearchPage.resultRowKey(1))).isPlaying,
          isFalse,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Load More appends next page, hides when empty, and preserves results on error',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final t1 = _track('BV1p11111111', '1', title: 'Page 1 Track');
        final t2 = _track('BV1p22222222', '2', title: 'Page 2 Track');
        var failPage2Once = true;

        final api = _FakeBridgeApi()
          ..onSearch = (keyword, page) async {
            if (page == 1) {
              return [t1];
            }
            if (page == 2) {
              if (failPage2Once) {
                failPage2Once = false;
                throw const BridgeError(code: 'NET', message: 'timeout');
              }
              return [t2];
            }
            return const [];
          };
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapWithApi(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        await _submitTopBarSearch(tester, 'ambient');
        expect(find.byType(TrackRow), findsOneWidget);
        expect(find.byKey(SearchPage.loadMoreButtonKey), findsOneWidget);

        // Failing Load More keeps existing results and shows toast.
        final l10n = AppLocalizations.of(tester.element(find.byType(SearchPage)));
        await tester.tap(find.byKey(SearchPage.loadMoreButtonKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Page 1 Track'), findsOneWidget);
        expect(find.text(l10n.errorWithDetail('timeout')), findsOneWidget);
        expect(find.byKey(SearchPage.loadMoreButtonKey), findsOneWidget);

        // Retrying Load More loads page 2.
        await tester.tap(find.byKey(SearchPage.loadMoreButtonKey));
        await tester.pumpAndSettle();
        expect(find.byType(TrackRow), findsNWidgets(2));
        expect(find.text('Page 2 Track'), findsOneWidget);

        // Page 3 returns empty -> Load More hides.
        await tester.tap(find.byKey(SearchPage.loadMoreButtonKey));
        await tester.pumpAndSettle();
        expect(find.byKey(SearchPage.loadMoreButtonKey), findsNothing);
        expect(api.searchCalls, [
          ('ambient', 1),
          ('ambient', 2),
          ('ambient', 2),
          ('ambient', 3),
        ]);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'deduplicates page 1 and hides Load More on duplicate-only pages',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final t1 = _track('BV1d11111111', '1', title: 'Track One');
        final t1Dup = _track('BV1d11111111', '1', title: 'Track One Duplicate');
        final t2 = _track('BV1d22222222', '2', title: 'Track Two');
        final t3 = _track('BV1d33333333', '3', title: 'Track Three');

        final api = _FakeBridgeApi()
          ..onSearch = (keyword, page) async {
            if (page == 1) {
              return [t1, t1Dup, t2];
            }
            if (page == 2) {
              return [t1, t3];
            }
            // Non-empty duplicate-only page must disable/hide Load More.
            return [t2, t3];
          };
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapWithApi(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        await _submitTopBarSearch(tester, 'dedupe');
        expect(find.byType(TrackRow), findsNWidgets(2));
        expect(find.text('Track One Duplicate'), findsNothing);

        await tester.tap(find.byKey(SearchPage.playAllButtonKey));
        await tester.pump();
        expect(api.playedQueues.single.$1, [t1, t2]);
        expect(api.playedQueues.single.$2, 0);

        // Page 2 has one duplicate and one new track -> appends only t3.
        await tester.tap(find.byKey(SearchPage.loadMoreButtonKey));
        await tester.pumpAndSettle();
        expect(find.byType(TrackRow), findsNWidgets(3));
        expect(find.text('Track Three'), findsOneWidget);
        expect(find.byKey(SearchPage.loadMoreButtonKey), findsOneWidget);

        // Page 3 has only duplicates -> hides Load More without extra page bumps.
        await tester.tap(find.byKey(SearchPage.loadMoreButtonKey));
        await tester.pumpAndSettle();
        expect(find.byKey(SearchPage.loadMoreButtonKey), findsNothing);
        expect(find.byType(TrackRow), findsNWidgets(3));
        expect(api.searchCalls, [
          ('dedupe', 1),
          ('dedupe', 2),
          ('dedupe', 3),
        ]);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'preserves search results and pagination across tab switches without re-fetching',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final t1 = _track('BV1s11111111', '1', title: 'Kept Page 1');
        final t2 = _track('BV1s22222222', '2', title: 'Kept Page 2');

        final api = _FakeBridgeApi()
          ..onSearch = (keyword, page) async {
            if (page == 1) {
              return [t1];
            }
            if (page == 2) {
              return [t2];
            }
            return const [];
          };
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapWithApi(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        await _submitTopBarSearch(tester, 'keep-state');
        await tester.tap(find.byKey(SearchPage.loadMoreButtonKey));
        await tester.pumpAndSettle();
        expect(find.text('Kept Page 1'), findsOneWidget);
        expect(find.text('Kept Page 2'), findsOneWidget);
        expect(api.searchCalls, [
          ('keep-state', 1),
          ('keep-state', 2),
        ]);

        // Switch Search -> Library -> Settings -> Search.
        await tester.tap(find.byKey(BiliBeatsShell.navItemKey(AppSection.library)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(BiliBeatsShell.navItemKey(AppSection.settings)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(BiliBeatsShell.navItemKey(AppSection.search)));
        await tester.pumpAndSettle();

        expect(find.text('Kept Page 1'), findsOneWidget);
        expect(find.text('Kept Page 2'), findsOneWidget);
        expect(find.byKey(SearchPage.loadMoreButtonKey), findsOneWidget);
        expect(api.searchCalls, [
          ('keep-state', 1),
          ('keep-state', 2),
        ]);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets('shows no-results state when keyword search returns empty', (
      tester,
    ) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      final api = _FakeBridgeApi()..onSearch = (keyword, page) async => const [];
      addTearDown(api.close);

      await tester.pumpWidget(
        _wrapSearchPage(api: api, query: 'nonexistent-xyz'),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(tester.element(find.byType(SearchPage)));
      expect(find.text(l10n.searchNoResults), findsOneWidget);
      expect(find.byKey(SearchPage.loadMoreButtonKey), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets(
      'direct single-P BV URL lookup renders Hero Card and invokes playTrack/enqueue/like',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final heroTrack = _track(
          'BV1xx411c7mD',
          '99',
          title: 'Classic Direct Video',
          artist: 'Uploader',
          durationSecs: 199,
        );
        final api = _FakeBridgeApi()
          ..onLookup = (bvid) async => BvidLookupResult(
            track: heroTrack,
            pages: [
              PageInfo(
                page: 1,
                cid: '99',
                part_: 'Classic Direct Video',
                durationSecs: BigInt.from(199),
              ),
            ],
          );
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapSearchPage(
            api: api,
            query: 'https://www.bilibili.com/video/BV1xx411c7mD?p=1',
          ),
        );
        await tester.pumpAndSettle();

        expect(api.searchCalls, isEmpty);
        expect(api.lookupCalls, ['BV1xx411c7mD']);
        expect(find.byKey(SearchPage.bvHeroCardKey), findsOneWidget);
        expect(find.text('Classic Direct Video'), findsOneWidget);
        expect(find.text('BV1xx411c7mD'), findsOneWidget);
        expect(find.byKey(SearchPage.episodeRowKey(0)), findsNothing);

        await tester.tap(find.byKey(SearchPage.bvPlayButtonKey));
        await tester.tap(find.byKey(SearchPage.bvEnqueueButtonKey));
        await tester.tap(find.byKey(SearchPage.bvLikeButtonKey));
        await tester.pumpAndSettle();

        expect(api.playedTracks, [heroTrack]);
        expect(api.enqueuedTracks, [heroTrack]);
        expect(api.liked, [heroTrack]);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'direct multi-P BV lookup lists all episodes and plays queue from clicked episode',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final baseTrack = _track(
          'BV1mp411c7mD',
          '101',
          title: 'Symphony Live Concert',
          artist: 'Philharmonic',
          durationSecs: 240,
          pageCount: 3,
          partTitle: 'Overture',
        );
        final pages = [
          PageInfo(
            page: 1,
            cid: '101',
            part_: 'Overture',
            durationSecs: BigInt.from(240),
          ),
          PageInfo(
            page: 2,
            cid: '102',
            part_: 'Adagio',
            durationSecs: BigInt.from(310),
          ),
          PageInfo(
            page: 3,
            cid: '103',
            part_: 'Finale',
            durationSecs: BigInt.from(405),
          ),
        ];
        final api = _FakeBridgeApi()
          ..onLookup = (bvid) async =>
              BvidLookupResult(track: baseTrack, pages: pages);
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapSearchPage(api: api, query: 'BV1mp411c7mD'),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(tester.element(find.byType(SearchPage)));
        expect(find.byKey(SearchPage.bvHeroCardKey), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(SearchPage.bvHeroCardKey),
            matching: find.text(l10n.searchPartCount(3)),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.searchPartCount(3)), findsNWidgets(2));
        expect(find.text(l10n.searchPageItem(1, 'Overture')), findsOneWidget);
        expect(find.text(l10n.searchPageItem(2, 'Adagio')), findsOneWidget);
        expect(find.text(l10n.searchPageItem(3, 'Finale')), findsOneWidget);

        // Clicking episode 2 plays multi-P queue starting at index 1.
        await tester.tap(find.byKey(SearchPage.episodeRowKey(1)));
        await tester.pump();
        expect(api.playedQueues.length, 1);
        final (queued, startIdx) = api.playedQueues.single;
        expect(startIdx, 1);
        expect(queued.map((t) => t.id.cid).toList(), ['101', '102', '103']);
        expect(queued.map((t) => t.partTitle).toList(), [
          'Overture',
          'Adagio',
          'Finale',
        ]);
        expect(queued.map((t) => t.durationSecs.toInt()).toList(), [
          240,
          310,
          405,
        ]);
        expect(queued.every((t) => t.pageCount == 3), isTrue);

        // Hero Play All plays from index 0.
        await tester.tap(find.byKey(SearchPage.bvPlayButtonKey));
        await tester.pump();
        expect(api.playedQueues.last.$2, 0);

        // Enqueue and like episode 3.
        await tester.tap(find.byKey(SearchPage.episodeEnqueueKey(2)));
        await tester.tap(find.byKey(SearchPage.episodeLikeKey(2)));
        await tester.pumpAndSettle();
        expect(api.enqueuedTracks.single.id.cid, '103');
        expect(api.liked.single.id.cid, '103');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets('shows error state and recovers via Retry button', (
      tester,
    ) async {
      await _setSurfaceSize(tester, const Size(1280, 800));
      var shouldFail = true;
      final api = _FakeBridgeApi()
        ..onSearch = (keyword, page) async {
          if (shouldFail) {
            shouldFail = false;
            throw const BridgeError(code: 'UPSTREAM', message: 'rate limited');
          }
          return [_track('BV1r11111111', '1', title: 'Recovered Track')];
        };
      addTearDown(api.close);

      await tester.pumpWidget(_wrapSearchPage(api: api, query: 'jazz'));
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(tester.element(find.byType(SearchPage)));
      expect(find.text(l10n.errorWithDetail('rate limited')), findsOneWidget);
      expect(find.byKey(SearchPage.retryButtonKey), findsOneWidget);

      await tester.tap(find.byKey(SearchPage.retryButtonKey));
      await tester.pumpAndSettle();
      expect(find.text('Recovered Track'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets(
      'ignores stale slower response when a newer query resolves first',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final firstCompleter = Completer<List<Track>>();
        final secondCompleter = Completer<List<Track>>();

        final api = _FakeBridgeApi()
          ..onSearch = (keyword, page) {
            if (keyword == 'alpha') {
              return firstCompleter.future;
            }
            return secondCompleter.future;
          };
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapWithApi(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        // Start slow query 'alpha'.
        await tester.enterText(
          find.byKey(BiliBeatsShell.searchFieldKey),
          'alpha',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump();

        // Start newer query 'beta' before 'alpha' returns.
        await tester.enterText(
          find.byKey(BiliBeatsShell.searchFieldKey),
          'beta',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump();

        // Resolve 'beta' first.
        secondCompleter.complete([
          _track('BV1b11111111', '1', title: 'Fresh Beta Track'),
        ]);
        await tester.pumpAndSettle();
        expect(find.text('Fresh Beta Track'), findsOneWidget);

        // Now resolve stale 'alpha'; it must NOT overwrite 'beta'.
        firstCompleter.complete([
          _track('BV1a11111111', '1', title: 'Stale Alpha Track'),
        ]);
        await tester.pumpAndSettle();
        expect(find.text('Fresh Beta Track'), findsOneWidget);
        expect(find.text('Stale Alpha Track'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  });

  group('Responsive layout without overflow', () {
    for (final size in const [Size(960, 640), Size(1280, 800)]) {
      for (final locale in const ['zh', 'en']) {
        testWidgets(
          'keyword results overflow-free at ${size.width.toInt()}x${size.height.toInt()} in $locale',
          (tester) async {
            await _setSurfaceSize(tester, size);
            final api = _FakeBridgeApi()
              ..prefs = AppPreferences(
                themeMode: locale == 'zh' ? 'light' : 'dark',
                locale: locale,
                motionMode: 'immersive',
                audioQuality: AudioQuality.high,
                volume: 0.7,
                playMode: PlayMode.sequential,
              )
              ..onSearch = (keyword, page) async => [
                _track(
                  'BV1long000001',
                  '1',
                  title:
                      'An Extraordinarily Long Symphonic Track Title That Must Ellipsize Cleanly',
                  artist: 'Very Long Orchestra Ensemble Name For Testing',
                  pageCount: 4,
                  partTitle: 'First Movement With A Very Long Subtitle',
                ),
              ];
            addTearDown(api.close);

            await tester.pumpWidget(
              _wrapWithApi(api: api, child: const BiliBeatsApp()),
            );
            await tester.pumpAndSettle();

            await _submitTopBarSearch(tester, 'symphony');
            expect(tester.takeException(), isNull);

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          },
        );

        testWidgets(
          'multi-P BV hero view overflow-free at ${size.width.toInt()}x${size.height.toInt()} in $locale',
          (tester) async {
            await _setSurfaceSize(tester, size);
            final api = _FakeBridgeApi()
              ..prefs = AppPreferences(
                themeMode: locale == 'zh' ? 'light' : 'dark',
                locale: locale,
                motionMode: 'immersive',
                audioQuality: AudioQuality.high,
                volume: 0.7,
                playMode: PlayMode.sequential,
              )
              ..onLookup = (bvid) async => BvidLookupResult(
                track: _track(
                  'BV1mp411c7mD',
                  '1',
                  title:
                      'Multi-Part Concert Collection With A Very Long Video Title',
                  artist: 'Orchestra Name With Many Characters',
                  pageCount: 2,
                ),
                pages: [
                  PageInfo(
                    page: 1,
                    cid: '1',
                    part_:
                        'Opening Movement Recorded Live In Hall With Long Title',
                    durationSecs: BigInt.from(315),
                  ),
                  PageInfo(
                    page: 2,
                    cid: '2',
                    part_: 'Grand Finale Encore',
                    durationSecs: BigInt.from(420),
                  ),
                ],
              );
            addTearDown(api.close);

            await tester.pumpWidget(
              _wrapWithApi(api: api, child: const BiliBeatsApp()),
            );
            await tester.pumpAndSettle();

            await _submitTopBarSearch(tester, 'BV1mp411c7mD');
            expect(tester.takeException(), isNull);

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          },
        );
      }
    }
  });
}
