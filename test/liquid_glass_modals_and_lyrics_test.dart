import 'dart:async';

import 'package:bilibeats/app/shell_page.dart';
import 'package:bilibeats/core/bridge/api.dart';
import 'package:bilibeats/core/bridge/bridge_session.dart';
import 'package:bilibeats/core/bridge/frb_generated.dart';
import 'package:bilibeats/core/design_system/tokens.dart';
import 'package:bilibeats/core/l10n/generated/app_localizations.dart';
import 'package:bilibeats/core/theme/app_theme.dart';
import 'package:bilibeats/features/auth/qr_login_dialog.dart';
import 'package:bilibeats/features/library/library_page.dart';
import 'package:bilibeats/features/lyrics/lyrics_overlay.dart';
import 'package:bilibeats/shared/widgets/add_to_playlist_dialog.dart';
import 'package:bilibeats/shared/widgets/liquid_glass_surface.dart';
import 'package:bilibeats/shared/widgets/player_bar.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Track _sampleTrack({
  String bvid = 'BV1glass001',
  String cid = '101',
  String title = 'Midnight Glass Horizon — Extended Mix',
  String artist = 'BiliBeats Ensemble',
}) {
  return Track(
    id: TrackId(bvid: bvid, cid: cid),
    title: title,
    artist: Artist(id: '42', name: artist),
    durationSecs: BigInt.from(215),
    coverUrl: '',
    pageCount: 1,
  );
}

LyricsDocument _sampleLyrics({int offsetMs = 0}) {
  return LyricsDocument(
    source: 'netease',
    offsetMs: offsetMs,
    lines: <LyricLine>[
      LyricLine(
        timeMs: BigInt.zero,
        text: 'First line drifting under glass',
        translation: '第一行在玻璃下缓缓流淌',
        words: const <LyricWord>[],
      ),
      LyricLine(
        timeMs: BigInt.from(5000),
        text: 'Second line glowing with the beat',
        translation: '第二行随节拍微微发光',
        words: const <LyricWord>[],
      ),
      LyricLine(
        timeMs: BigInt.from(10000),
        text: 'Third line fading past the dock',
        translation: '第三行越过悬浮底栏渐隐',
        words: const <LyricWord>[],
      ),
    ],
  );
}

Playlist _customPlaylist(int id, String name, {int trackCount = 2}) {
  return Playlist(
    id: id,
    name: name,
    isBuiltinLiked: false,
    trackCount: BigInt.from(trackCount),
  );
}

class _FakeBridgeApi implements RustLibApi {
  _FakeBridgeApi({
    this.prefs = const AppPreferences(
      themeMode: 'light',
      locale: 'zh',
      motionMode: 'immersive',
      audioQuality: AudioQuality.high,
      volume: 0.7,
      playMode: PlayMode.sequential,
    ),
    this.auth = const AuthStatus(loggedIn: false),
    List<Track>? queueItems,
    List<Playlist>? playlists,
    LyricsDocument? initialLyrics,
  }) : queueItems = queueItems ?? <Track>[_sampleTrack()],
       playlists =
           playlists ??
           <Playlist>[
             Playlist(
               id: 1,
               name: 'Liked',
               isBuiltinLiked: true,
               trackCount: BigInt.zero,
             ),
             _customPlaylist(2, 'Late Night Focus'),
             _customPlaylist(3, 'City Pop Drives'),
           ],
       _currentLyrics = initialLyrics;

  final statesController = StreamController<EngineStates>.broadcast();
  final clockController = StreamController<PlaybackClockAnchor>.broadcast();
  final queueController = StreamController<QueueSnapshot>.broadcast();
  final lyricsController = StreamController<LyricsDocument?>.broadcast();
  final authController = StreamController<AuthStatus>.broadcast();
  final toastsController = StreamController<ToastEvent>.broadcast();

  AppPreferences prefs;
  AuthStatus auth;
  final List<Track> queueItems;
  final List<Playlist> playlists;
  final LyricsDocument? _currentLyrics;
  int startQrCalls = 0;
  int pollQrCalls = 0;
  Object? smsCaptchaError;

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
  }) async => const <Track>[];

  @override
  Future<BvidLookupResult> crateApiLookupBvid({required String bvid}) async =>
      throw UnimplementedError();

  @override
  Future<QrLoginInfo> crateApiStartQrLogin() async {
    startQrCalls++;
    return const QrLoginInfo(
      url: 'https://passport.bilibili.com/h5-app/passport/login/scan?navhide=1',
      qrcodeKey: 'SECRET_QR_KEY_9988',
    );
  }

  @override
  Future<QrPollResult> crateApiPollQrLogin({required String qrcodeKey}) async {
    pollQrCalls++;
    return const QrPollResult(
      status: QrPollStatus.waiting,
      auth: AuthStatus(loggedIn: false),
    );
  }

  @override
  Future<AuthStatus> crateApiRestoreSession() async => auth;

  @override
  Future<AuthStatus> crateApiLogout() async {
    auth = const AuthStatus(loggedIn: false);
    authController.add(auth);
    return auth;
  }

  @override
  Future<AuthStatus> crateApiAuthStatus() async => auth;

  @override
  Future<List<Track>> crateApiListLiked() async => const <Track>[];

  @override
  Future<bool> crateApiToggleLike({required Track track}) async => true;

  @override
  Future<List<Track>> crateApiListRecent({required BigInt limit}) async =>
      const <Track>[];

  @override
  Future<LyricsDocument?> crateApiCurrentLyrics() async => _currentLyrics;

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
    positionMs: BigInt.from(4800),
    playMode: PlayMode.sequential,
  );

  @override
  Future<List<Track>> crateApiFetchToplist() async => const <Track>[];

  @override
  Future<List<Track>> crateApiFetchRegionRcmd({
    required int page,
    required int count,
  }) async => const <Track>[];

  @override
  Future<List<Track>> crateApiFetchRelatedTracks({
    required String bvid,
  }) async => const <Track>[];

  @override
  Future<List<Track>> crateApiStartRoaming({String? seedBvid}) async =>
      const <Track>[];

  @override
  Future<List<BiliCollection>> crateApiSearchCollections({
    required String keyword,
    required int page,
  }) async => const <BiliCollection>[];

  @override
  Future<List<FavFolder>> crateApiFetchFavFolders({required int uid}) async =>
      const <FavFolder>[];

  @override
  Future<FavItemsPage> crateApiFetchFavItems({
    required FavFolder folder,
    required int page,
    required int pageSize,
  }) async => const FavItemsPage(items: <Track>[], hasMore: false);

  @override
  Future<GeetestChallenge> crateApiStartSmsCaptcha() async {
    final err = smsCaptchaError;
    if (err != null) {
      throw err;
    }
    return const GeetestChallenge(
      token: 'SECRET_TOKEN_XYZ',
      gt: 'SECRET_GT_ABC',
      challenge: 'SECRET_CHAL_123',
    );
  }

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
  Future<List<BiliCollection>> crateApiListSavedCollections() async =>
      const <BiliCollection>[];

  @override
  Future<bool> crateApiToggleSavedCollection({
    required BiliCollection collection,
  }) async => false;

  @override
  Future<bool> crateApiRemoveSavedCollection({
    required String collectionId,
  }) async => false;

  @override
  Future<List<Playlist>> crateApiListPlaylists() async => playlists;

  @override
  Future<Playlist> crateApiCreatePlaylist({required String name}) async {
    final created = _customPlaylist(playlists.length + 10, name, trackCount: 0);
    playlists.add(created);
    return created;
  }

  @override
  Future<Playlist> crateApiRenamePlaylist({
    required int playlistId,
    required String newName,
  }) async {
    final idx = playlists.indexWhere((p) => p.id == playlistId);
    final updated = _customPlaylist(
      playlistId,
      newName,
      trackCount: playlists[idx].trackCount.toInt(),
    );
    playlists[idx] = updated;
    return updated;
  }

  @override
  Future<void> crateApiDeletePlaylist({required int playlistId}) async {
    playlists.removeWhere((p) => p.id == playlistId);
  }

  @override
  Future<List<Track>> crateApiPlaylistTracks({required int playlistId}) async =>
      <Track>[_sampleTrack()];

  @override
  Future<bool> crateApiAddToPlaylist({
    required int playlistId,
    required Track track,
  }) async => true;

  @override
  Future<bool> crateApiRemoveFromPlaylist({
    required int playlistId,
    required String bvid,
    required String cid,
  }) async => true;

  @override
  Future<bool> crateApiMoveTrackBetweenPlaylists({
    required int fromId,
    required int toId,
    required Track track,
  }) async => true;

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
    weeklyTop: const <ListeningRankEntry>[],
    allTimeTop: const <ListeningRankEntry>[],
    annualTags: const <AnnualTag>[],
    weeklyDailyCounts: U64Array7.init(),
    timeDistributionPct: U8Array4.init(),
  );
}

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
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

void _expectModalGlass(
  WidgetTester tester, {
  required Color expectedBarrier,
  required bool expectBackdropFilter,
}) {
  final dialogFinder = find.byType(Dialog);
  expect(dialogFinder, findsOneWidget);
  final dialog = tester.widget<Dialog>(dialogFinder);
  expect(dialog.backgroundColor, Colors.transparent);
  expect(dialog.surfaceTintColor, Colors.transparent);
  expect(dialog.elevation, 0);

  final glassFinder = find.descendant(
    of: dialogFinder,
    matching: find.byType(LiquidGlassSurface),
  );
  expect(glassFinder, findsOneWidget);
  final glass = tester.widget<LiquidGlassSurface>(glassFinder);
  expect(glass.variant, LiquidGlassVariant.modal);
  expect(glass.useBackdropGroup, isFalse);
  expect(
    glass.borderRadius,
    BorderRadius.circular(BiliBeatsLayout.islandRadius),
  );

  final route = ModalRoute.of(tester.element(dialogFinder));
  expect(route?.barrierColor, expectedBarrier);

  final filterFinder = find.descendant(
    of: glassFinder,
    matching: find.byType(BackdropFilter),
  );
  if (expectBackdropFilter) {
    expect(filterFinder, findsOneWidget);
  } else {
    expect(filterFinder, findsNothing);
  }
}

void _expectDarkOverlayGlassAncestor(
  WidgetTester tester,
  Finder controlFinder, {
  required bool expectBackdropFilter,
}) {
  expect(controlFinder, findsOneWidget);
  final glassFinder = find.ancestor(
    of: controlFinder,
    matching: find.byType(LiquidGlassSurface),
  );
  expect(glassFinder, findsWidgets);
  final glass = tester.widget<LiquidGlassSurface>(glassFinder.first);
  expect(glass.variant, LiquidGlassVariant.darkOverlay);
  expect(glass.useBackdropGroup, isFalse);

  final filterFinder = find.descendant(
    of: glassFinder.first,
    matching: find.byType(BackdropFilter),
  );
  if (expectBackdropFilter) {
    expect(filterFinder, findsOneWidget);
  } else {
    expect(filterFinder, findsNothing);
  }
}

void main() {
  group('BiliBeatsTokens.modalBarrier', () {
    test('defines tuned Light/Dark tokens and wires copyWith and lerp', () {
      expect(BiliBeatsTokens.light.modalBarrier, const Color(0x38000000));
      expect(BiliBeatsTokens.dark.modalBarrier, const Color(0x66000000));

      const override = Color(0x44112233);
      expect(
        BiliBeatsTokens.light.copyWith(modalBarrier: override).modalBarrier,
        override,
      );

      final mid = BiliBeatsTokens.light.lerp(BiliBeatsTokens.dark, 0.5);
      expect(
        mid.modalBarrier,
        Color.lerp(
          BiliBeatsTokens.light.modalBarrier,
          BiliBeatsTokens.dark.modalBarrier,
          0.5,
        ),
      );
    });

    test('preserves WCAG AA >= 4.5:1 for textPrimary, textSecondary, and errorText on modal glassFillDense', () {
      const lightCanvas = Color(0xFFF4F5F8);
      const darkCanvas = Color(0xFF0A0B0F);

      final lightSurface = Color.alphaBlend(
        BiliBeatsTokens.light.glassFillDense,
        Color.alphaBlend(BiliBeatsTokens.light.modalBarrier, lightCanvas),
      );
      final darkSurface = Color.alphaBlend(
        BiliBeatsTokens.dark.glassFillDense,
        Color.alphaBlend(BiliBeatsTokens.dark.modalBarrier, darkCanvas),
      );

      for (final entry in <(String, Color, Color)>[
        ('light textPrimary', BiliBeatsTokens.light.textPrimary, lightSurface),
        (
          'light textSecondary',
          BiliBeatsTokens.light.textSecondary,
          lightSurface,
        ),
        ('light errorText', BiliBeatsTokens.light.errorText, lightSurface),
        ('dark textPrimary', BiliBeatsTokens.dark.textPrimary, darkSurface),
        ('dark textSecondary', BiliBeatsTokens.dark.textSecondary, darkSurface),
        ('dark errorText', BiliBeatsTokens.dark.errorText, darkSurface),
      ]) {
        final ratio = _contrastRatio(entry.$2, entry.$3);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '${entry.$1} contrast was ${ratio.toStringAsFixed(2)}:1',
        );
      }
    });
  });

  group('Unified Liquid Glass modals', () {
    for (final combo in <(ThemeMode, Locale, String)>[
      (ThemeMode.light, const Locale('zh'), 'immersive'),
      (ThemeMode.dark, const Locale('zh'), 'standard'),
      (ThemeMode.light, const Locale('en'), 'reduced'),
      (ThemeMode.dark, const Locale('en'), 'reduced'),
    ]) {
      final (themeMode, locale, motionMode) = combo;
      final label = '${themeMode.name}/${locale.languageCode}/$motionMode';
      final isDark = themeMode == ThemeMode.dark;
      final expectedBarrier = isDark
          ? BiliBeatsTokens.dark.modalBarrier
          : BiliBeatsTokens.light.modalBarrier;
      final expectBlur = motionMode != 'reduced';

      testWidgets(
        'QrLoginDialog (QR + SMS) and AddToPlaylistDialog render LiquidGlassSurface(modal) cleanly at 960x640 [$label]',
        (tester) async {
          await _setSurfaceSize(tester, const Size(960, 640));
          final api = _FakeBridgeApi(
            prefs: AppPreferences(
              themeMode: themeMode.name,
              locale: locale.languageCode,
              motionMode: motionMode,
              audioQuality: AudioQuality.high,
              volume: 0.7,
              playMode: PlayMode.sequential,
            ),
          );
          addTearDown(api.close);
          late BuildContext hostContext;

          await tester.pumpWidget(
            _buildTestApp(
              api: api,
              themeMode: themeMode,
              locale: locale,
              child: Scaffold(
                body: Builder(
                  builder: (context) {
                    hostContext = context;
                    return const SizedBox.expand();
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // QrLoginDialog (QR tab)
          unawaited(QrLoginDialog.show(hostContext));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          _expectModalGlass(
            tester,
            expectedBarrier: expectedBarrier,
            expectBackdropFilter: expectBlur,
          );
          expect(find.byKey(QrLoginDialog.qrPaintKey), findsOneWidget);
          _expectNoFlutterErrors(tester);

          // Switch to SMS tab
          await tester.tap(find.byKey(QrLoginDialog.smsTabKey));
          await tester.pump();
          _expectModalGlass(
            tester,
            expectedBarrier: expectedBarrier,
            expectBackdropFilter: expectBlur,
          );
          expect(find.byKey(QrLoginDialog.smsPhoneFieldKey), findsOneWidget);
          expect(find.byKey(QrLoginDialog.smsCodeFieldKey), findsOneWidget);
          _expectNoFlutterErrors(tester);

          await tester.tap(find.byKey(QrLoginDialog.closeButtonKey));
          await tester.pumpAndSettle();

          // AddToPlaylistDialog
          unawaited(
            AddToPlaylistDialog.show(hostContext, track: _sampleTrack()),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          _expectModalGlass(
            tester,
            expectedBarrier: expectedBarrier,
            expectBackdropFilter: expectBlur,
          );
          expect(
            find.byKey(AddToPlaylistDialog.createNameFieldKey),
            findsOneWidget,
          );
          _expectNoFlutterErrors(tester);

          await tester.tap(find.byKey(AddToPlaylistDialog.closeButtonKey));
          await tester.pumpAndSettle();
        },
      );

      testWidgets(
        '_AccountDialog, _PlaylistNameDialog, and _DeletePlaylistDialog render LiquidGlassSurface(modal) cleanly at 960x640 [$label]',
        (tester) async {
          await _setSurfaceSize(tester, const Size(960, 640));
          final api = _FakeBridgeApi(
            prefs: AppPreferences(
              themeMode: themeMode.name,
              locale: locale.languageCode,
              motionMode: motionMode,
              audioQuality: AudioQuality.high,
              volume: 0.7,
              playMode: PlayMode.sequential,
            ),
            auth: AuthStatus(
              loggedIn: true,
              uid: '123456',
              username: 'GlassTester',
            ),
          );
          addTearDown(api.close);

          await tester.pumpWidget(
            _buildTestApp(
              api: api,
              themeMode: themeMode,
              locale: locale,
              child: const BiliBeatsShell(initialSection: AppSection.library),
            ),
          );
          api.authController.add(api.auth);
          await tester.pumpAndSettle();

          // _AccountDialog
          await tester.tap(find.byKey(BiliBeatsShell.authChipKey));
          await tester.pumpAndSettle();
          _expectModalGlass(
            tester,
            expectedBarrier: expectedBarrier,
            expectBackdropFilter: expectBlur,
          );
          expect(find.byKey(BiliBeatsShell.accountLogoutKey), findsOneWidget);
          _expectNoFlutterErrors(tester);
          await tester.tap(find.byKey(BiliBeatsShell.accountCloseKey));
          await tester.pumpAndSettle();

          // Library -> Playlists tab -> _PlaylistNameDialog
          await tester.tap(find.byKey(LibraryPage.playlistsTabKey));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(LibraryPage.newPlaylistButtonKey));
          await tester.pumpAndSettle();
          _expectModalGlass(
            tester,
            expectedBarrier: expectedBarrier,
            expectBackdropFilter: expectBlur,
          );
          expect(find.byKey(LibraryPage.playlistNameFieldKey), findsOneWidget);
          expect(
            find.byKey(LibraryPage.playlistDialogConfirmKey),
            findsOneWidget,
          );
          _expectNoFlutterErrors(tester);
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();

          // _DeletePlaylistDialog
          await tester.tap(find.byKey(LibraryPage.deletePlaylistButtonKey));
          await tester.pumpAndSettle();
          _expectModalGlass(
            tester,
            expectedBarrier: expectedBarrier,
            expectBackdropFilter: expectBlur,
          );
          expect(
            find.byKey(LibraryPage.playlistDeleteConfirmKey),
            findsOneWidget,
          );
          _expectNoFlutterErrors(tester);
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
        },
      );
    }

    testWidgets('QrLoginDialog SMS error redacts secrets inside modal glass', (
      tester,
    ) async {
      await _setSurfaceSize(tester, const Size(960, 640));
      final api = _FakeBridgeApi()
        ..smsCaptchaError = const BridgeError(
          code: 'captcha_err',
          message: 'failed for 13800138000 key SECRET_QR_KEY_9988',
        );
      addTearDown(api.close);
      late BuildContext hostContext;

      await tester.pumpWidget(
        _buildTestApp(
          api: api,
          child: Scaffold(
            body: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      unawaited(QrLoginDialog.show(hostContext));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byKey(QrLoginDialog.smsTabKey));
      await tester.pump();
      await tester.enterText(
        find.byKey(QrLoginDialog.smsPhoneFieldKey),
        '13800138000',
      );
      await tester.tap(find.byKey(QrLoginDialog.smsSendButtonKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final statusText = tester
          .widget<Text>(find.byKey(QrLoginDialog.smsStatusTextKey))
          .data!;
      expect(statusText, isNot(contains('13800138000')));
      expect(statusText, isNot(contains('SECRET_QR_KEY_9988')));
      expect(statusText, contains('<redacted>'));

      await tester.tap(find.byKey(QrLoginDialog.closeButtonKey));
      await tester.pumpAndSettle();
    });
  });

  group('LyricsOverlay Liquid Glass controls and shell clearance', () {
    for (final motionMode in <String>['immersive', 'standard', 'reduced']) {
      testWidgets(
        'wraps close and translation toggle in darkOverlay glass [$motionMode]',
        (tester) async {
          await _setSurfaceSize(tester, const Size(1280, 800));
          final api = _FakeBridgeApi(
            prefs: AppPreferences(
              themeMode: 'light',
              locale: 'en',
              motionMode: motionMode,
              audioQuality: AudioQuality.high,
              volume: 0.7,
              playMode: PlayMode.sequential,
            ),
            initialLyrics: _sampleLyrics(),
          );
          addTearDown(api.close);

          await tester.pumpWidget(
            _buildTestApp(
              api: api,
              themeMode: ThemeMode.light,
              locale: const Locale('en'),
              child: Scaffold(body: LyricsOverlay(onClose: () {})),
            ),
          );
          await tester.pump();
          api.queueController.add(
            QueueSnapshot(
              items: api.queueItems,
              currentIndex: BigInt.zero,
              positionMs: BigInt.from(4800),
              playMode: PlayMode.sequential,
            ),
          );
          api.lyricsController.add(_sampleLyrics());
          api.clockController.add(
            PlaybackClockAnchor(
              positionMs: BigInt.from(4800),
              durationMs: BigInt.from(215000),
              monotonicAnchorMs: BigInt.zero,
              isPlaying: false,
              playbackRate: 1.0,
            ),
          );
          await tester.pump();
          await tester.pump();

          final expectBlur = motionMode != 'reduced';
          _expectDarkOverlayGlassAncestor(
            tester,
            find.byKey(LyricsOverlay.closeButtonKey),
            expectBackdropFilter: expectBlur,
          );
          _expectDarkOverlayGlassAncestor(
            tester,
            find.byKey(LyricsOverlay.translationToggleKey),
            expectBackdropFilter: expectBlur,
          );
          expect(find.byKey(LyricsOverlay.playPauseButtonKey), findsOneWidget);
          expect(find.text('-200ms'), findsNothing);
          expect(find.text('+200ms'), findsNothing);

          if (!expectBlur) {
            expect(
              find.descendant(
                of: find.byType(LyricsOverlay),
                matching: find.byType(BackdropFilter),
              ),
              findsNothing,
            );
          }

          // Zero idle ticks while paused once initial transition settles.
          await tester.pumpAndSettle();
          expect(tester.binding.transientCallbackCount, 0);
          expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

          _expectNoFlutterErrors(tester);
        },
      );
    }

    for (final size in <Size>[const Size(960, 640), const Size(1280, 800)]) {
      testWidgets(
        'BiliBeatsShell passes bottomSafeInset=100 so LyricsOverlay clears floating PlayerBar at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await _setSurfaceSize(tester, size);
          final api = _FakeBridgeApi(
            prefs: const AppPreferences(
              themeMode: 'light',
              locale: 'zh',
              motionMode: 'reduced',
              audioQuality: AudioQuality.high,
              volume: 0.7,
              playMode: PlayMode.sequential,
            ),
            initialLyrics: _sampleLyrics(),
          );
          addTearDown(api.close);

          await tester.pumpWidget(
            _buildTestApp(api: api, child: const BiliBeatsShell()),
          );
          await tester.pump();
          api.queueController.add(
            QueueSnapshot(
              items: api.queueItems,
              currentIndex: BigInt.zero,
              positionMs: BigInt.from(4800),
              playMode: PlayMode.sequential,
            ),
          );
          api.lyricsController.add(_sampleLyrics());
          api.clockController.add(
            PlaybackClockAnchor(
              positionMs: BigInt.from(4800),
              durationMs: BigInt.from(215000),
              monotonicAnchorMs: BigInt.zero,
              isPlaying: false,
              playbackRate: 1.0,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(PlayerBar.lyricsButtonKey));
          await tester.pumpAndSettle();

          final overlay = tester.widget<LyricsOverlay>(
            find.byType(LyricsOverlay),
          );
          expect(overlay.bottomSafeInset, 100.0);

          final playerBarRect = tester.getRect(find.byType(PlayerBar));
          final transportRect = tester.getRect(
            find.byKey(LyricsOverlay.playPauseButtonKey),
          );
          final lyricsListRect = tester.getRect(
            find.descendant(
              of: find.byType(LyricsOverlay),
              matching: find.byType(SingleChildScrollView).last,
            ),
          );

          expect(transportRect.bottom, lessThanOrEqualTo(playerBarRect.top));
          expect(lyricsListRect.bottom, lessThanOrEqualTo(playerBarRect.top));
          _expectNoFlutterErrors(tester);
        },
      );
    }
  });

  group('PlayerBar root Theme stability', () {
    testWidgets(
      'keeps Theme as root widget across isLyricsOpen toggles in Light mode',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1000, 120));
        final api = _FakeBridgeApi();
        addTearDown(api.close);

        await tester.pumpWidget(
          _buildTestApp(
            api: api,
            themeMode: ThemeMode.light,
            child: const Scaffold(body: PlayerBar(isLyricsOpen: false)),
          ),
        );
        await tester.pump();
        final barElement = tester.element(find.byType(PlayerBar));
        Widget? firstChildWidget;
        barElement.visitChildren((child) {
          firstChildWidget = child.widget;
        });
        expect(firstChildWidget, isA<Theme>());

        await tester.pumpWidget(
          _buildTestApp(
            api: api,
            themeMode: ThemeMode.light,
            child: const Scaffold(body: PlayerBar(isLyricsOpen: true)),
          ),
        );
        await tester.pump();
        final barElementOpen = tester.element(find.byType(PlayerBar));
        Widget? openFirstChildWidget;
        barElementOpen.visitChildren((child) {
          openFirstChildWidget = child.widget;
        });
        expect(openFirstChildWidget, isA<Theme>());
      },
    );
  });
}
