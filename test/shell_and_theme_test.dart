import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImmutableBuffer;

import 'package:bilibeats/app/app.dart';
import 'package:bilibeats/app/shell_page.dart';
import 'package:bilibeats/core/bridge/api.dart';
import 'package:bilibeats/core/bridge/app_providers.dart';
import 'package:bilibeats/core/bridge/bridge_session.dart';
import 'package:bilibeats/core/bridge/frb_generated.dart';
import 'package:bilibeats/core/design_system/tokens.dart';
import 'package:bilibeats/core/l10n/generated/app_localizations.dart';
import 'package:bilibeats/core/theme/app_theme.dart';
import 'package:bilibeats/features/settings/settings_page.dart';
import 'package:bilibeats/shared/widgets/artwork_image.dart';
import 'package:bilibeats/shared/widgets/player_bar.dart';
import 'package:bilibeats/shared/widgets/queue_drawer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Track _track(
  String bvid,
  String cid, {
  String title = 'Midnight City',
  String artist = 'Synth Artist',
  int durationSecs = 215,
  String coverUrl = 'https://i0.hdslb.com/bfs/archive/sample.jpg',
}) {
  return Track(
    id: TrackId(bvid: bvid, cid: cid),
    title: title,
    artist: Artist(id: '100', name: artist),
    durationSecs: BigInt.from(durationSecs),
    coverUrl: coverUrl,
    pageCount: 1,
  );
}

class _FailingImageProvider extends ImageProvider<_FailingImageProvider> {
  const _FailingImageProvider();

  @override
  Future<_FailingImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<_FailingImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _FailingImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      Future<ImageInfo>.error(StateError('image failed')),
    );
  }
}

class _ValidImageProvider extends ImageProvider<_ValidImageProvider> {
  const _ValidImageProvider(this.bytes);

  final Uint8List bytes;

  @override
  Future<_ValidImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<_ValidImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _ValidImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: ImmutableBuffer.fromUint8List(bytes).then(decode),
      scale: 1.0,
    );
  }
}

class _FakeBridgeApi implements RustLibApi {
  final statesController = StreamController<EngineStates>.broadcast();
  final clockController = StreamController<PlaybackClockAnchor>.broadcast();
  final queueController = StreamController<QueueSnapshot>.broadcast();
  final lyricsController = StreamController<LyricsDocument?>.broadcast();
  final authController = StreamController<AuthStatus>.broadcast();
  final toastsController = StreamController<ToastEvent>.broadcast();

  final List<Track> liked = [];
  final List<PlayMode> playModes = [];
  final List<int> playedQueueIndices = [];
  final List<int> removedQueueIndices = [];
  final List<double> volumeCalls = [];
  final List<BigInt> seekCalls = [];
  final List<AppPreferences> updatedPrefs = [];
  int prevCalls = 0;
  int nextCalls = 0;
  int togglePauseCalls = 0;
  int clearQueueCalls = 0;
  Object? setVolumeError;
  Object? clearQueueError;
  Completer<void>? setVolumeCompleter;
  Completer<AppPreferences>? prefsCompleter;
  AppPreferences prefs = const AppPreferences(
    themeMode: 'light',
    locale: 'zh',
    motionMode: 'immersive',
    audioQuality: AudioQuality.high,
    volume: 0.7,
    playMode: PlayMode.sequential,
  );
  AuthStatus currentAuth = const AuthStatus(loggedIn: false);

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
  Future<void> crateApiPlayQueueIndex({required BigInt index}) async {
    playedQueueIndices.add(index.toInt());
  }

  @override
  Future<void> crateApiRemoveQueueIndex({required BigInt index}) async {
    removedQueueIndices.add(index.toInt());
  }

  @override
  Future<void> crateApiClearQueue() async {
    clearQueueCalls++;
    final error = clearQueueError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> crateApiNextTrack() async {
    nextCalls++;
  }

  @override
  Future<void> crateApiPrevTrack() async {
    prevCalls++;
  }

  @override
  Future<void> crateApiTogglePause() async {
    togglePauseCalls++;
  }

  @override
  Future<void> crateApiSeekMs({required BigInt positionMs}) async {
    seekCalls.add(positionMs);
  }

  @override
  Future<void> crateApiSetVolume({required double volume}) async {
    volumeCalls.add(volume);
    final completer = setVolumeCompleter;
    if (completer != null) {
      await completer.future;
    }
    final error = setVolumeError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> crateApiSetPlayMode({required PlayMode mode}) async {
    playModes.add(mode);
  }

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
  Future<AuthStatus> crateApiRestoreSession() async => currentAuth;

  @override
  Future<AuthStatus> crateApiLogout() async =>
      const AuthStatus(loggedIn: false);

  @override
  Future<AuthStatus> crateApiAuthStatus() async => currentAuth;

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
  Future<AppPreferences> crateApiPreferences() async {
    final completer = prefsCompleter;
    if (completer != null) {
      return completer.future;
    }
    return prefs;
  }

  @override
  Future<AppPreferences> crateApiUpdatePreferences({
    required AppPreferences prefs,
  }) async {
    this.prefs = prefs;
    updatedPrefs.add(prefs);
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

Widget _wrapApp({required _FakeBridgeApi api, required Widget child}) {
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

Future<void> _setSurfaceSize(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() async {
    await tester.binding.setSurfaceSize(null);
  });
}

void main() {
  group('BiliBeatsTokens & BiliBeatsTheme', () {
    test('defines expected light/dark palette tokens and supports lerp', () {
      final light = BiliBeatsTheme.light();
      final dark = BiliBeatsTheme.dark();

      final lt = light.extension<BiliBeatsTokens>()!;
      final dt = dark.extension<BiliBeatsTokens>()!;

      expect(lt.bgCanvas, const Color(0xFFF5F5F7));
      expect(lt.bgSidebar, const Color(0xFFEFEFF4));
      expect(lt.bgSurface, const Color(0xFFFFFFFF));
      expect(lt.bgElevated, const Color(0xFFFFFFFF));
      expect(lt.accent, const Color(0xFFE11D48));

      expect(dt.bgCanvas, const Color(0xFF000000));
      expect(dt.bgSidebar, const Color(0xFF1C1C1E));
      expect(dt.bgSurface, const Color(0xFF1C1C1E));
      expect(dt.bgElevated, const Color(0xFF2C2C2E));
      expect(dt.accent, const Color(0xFFE11D48));
      expect(dt.hairline, Colors.white.withValues(alpha: 0.12));

      expect(lt.copyWith(accent: Colors.blue).accent, Colors.blue);
      final mid = lt.lerp(dt, 0.5);
      expect(mid.bgCanvas, Color.lerp(lt.bgCanvas, dt.bgCanvas, 0.5));
    });

    test('primary controls stay readable in both appearances', () {
      for (final theme in [BiliBeatsTheme.light(), BiliBeatsTheme.dark()]) {
        final foreground = theme.colorScheme.onPrimary.computeLuminance();
        final background = theme.colorScheme.primary.computeLuminance();
        expect(
          (math.max(foreground, background) + 0.05) /
              (math.min(foreground, background) + 0.05),
          greaterThanOrEqualTo(4.5),
        );
      }
    });

    test(
      'all toast variants meet WCAG AA 4.5:1 contrast in light and dark',
      () {
        double linearize(double channel) {
          return channel <= 0.04045
              ? channel / 12.92
              : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
        }

        double luminance(Color c) {
          return 0.2126 * linearize(c.r) +
              0.7152 * linearize(c.g) +
              0.0722 * linearize(c.b);
        }

        double contrastRatio(Color fg, Color bg) {
          final l1 = math.max(luminance(fg), luminance(bg));
          final l2 = math.min(luminance(fg), luminance(bg));
          return (l1 + 0.05) / (l2 + 0.05);
        }

        for (final (name, tokens) in const [
          ('light', BiliBeatsTokens.light),
          ('dark', BiliBeatsTokens.dark),
        ]) {
          expect(
            contrastRatio(tokens.toastInfoForeground, tokens.toastInfo),
            greaterThanOrEqualTo(4.5),
            reason: '$name toastInfo contrast must be >= 4.5:1',
          );
          expect(
            contrastRatio(tokens.toastWarningForeground, tokens.toastWarning),
            greaterThanOrEqualTo(4.5),
            reason: '$name toastWarning contrast must be >= 4.5:1',
          );
          expect(
            contrastRatio(tokens.toastErrorForeground, tokens.toastError),
            greaterThanOrEqualTo(4.5),
            reason: '$name toastError contrast must be >= 4.5:1',
          );
        }
      },
    );

    test(
      'errorText meets WCAG AA 4.5:1 across all light and dark surfaces',
      () {
        double linearize(double channel) {
          return channel <= 0.04045
              ? channel / 12.92
              : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
        }

        double luminance(Color c) {
          return 0.2126 * linearize(c.r) +
              0.7152 * linearize(c.g) +
              0.0722 * linearize(c.b);
        }

        double contrastRatio(Color fg, Color bg) {
          final l1 = math.max(luminance(fg), luminance(bg));
          final l2 = math.min(luminance(fg), luminance(bg));
          return (l1 + 0.05) / (l2 + 0.05);
        }

        final lightSurfaces = <String, Color>{
          'bgCanvas': BiliBeatsTokens.light.bgCanvas,
          'bgSidebar': BiliBeatsTokens.light.bgSidebar,
          'bgSurface': BiliBeatsTokens.light.bgSurface,
          'bgElevated': BiliBeatsTokens.light.bgElevated,
          'refF5F5F7': const Color(0xFFF5F5F7),
          'refECECEE': const Color(0xFFECECEE),
          'refFFFFFF': const Color(0xFFFFFFFF),
          'refFBFBFD': const Color(0xFFFBFBFD),
        };
        for (final entry in lightSurfaces.entries) {
          expect(
            contrastRatio(BiliBeatsTokens.light.errorText, entry.value),
            greaterThanOrEqualTo(4.5),
            reason: 'light errorText on ${entry.key} must be >= 4.5:1',
          );
        }

        final darkSurfaces = <String, Color>{
          'bgCanvas': BiliBeatsTokens.dark.bgCanvas,
          'bgSidebar': BiliBeatsTokens.dark.bgSidebar,
          'bgSurface': BiliBeatsTokens.dark.bgSurface,
          'bgElevated': BiliBeatsTokens.dark.bgElevated,
          'ref0D0D10': const Color(0xFF0D0D10),
          'ref141418': const Color(0xFF141418),
          'ref1B1B21': const Color(0xFF1B1B21),
          'ref23232B': const Color(0xFF23232B),
        };
        for (final entry in darkSurfaces.entries) {
          expect(
            contrastRatio(BiliBeatsTokens.dark.errorText, entry.value),
            greaterThanOrEqualTo(4.5),
            reason: 'dark errorText on ${entry.key} must be >= 4.5:1',
          );
        }

        expect(
          BiliBeatsTheme.light().colorScheme.error,
          BiliBeatsTokens.light.errorText,
        );
        expect(
          BiliBeatsTheme.dark().colorScheme.error,
          BiliBeatsTokens.dark.errorText,
        );
        expect(
          BiliBeatsTokens.light.copyWith(errorText: Colors.pink).errorText,
          Colors.pink,
        );
        expect(
          BiliBeatsTokens.light.lerp(BiliBeatsTokens.dark, 0.5).errorText,
          Color.lerp(
            BiliBeatsTokens.light.errorText,
            BiliBeatsTokens.dark.errorText,
            0.5,
          ),
        );
      },
    );
  });

  group('ArtworkImage', () {
    testWidgets(
      'passes Bilibili Referer and User-Agent headers and decode width cap',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: BiliBeatsTheme.light(),
            home: const MediaQuery(
              data: MediaQueryData(devicePixelRatio: 2.0),
              child: Scaffold(
                body: ArtworkImage(
                  url: '//i0.hdslb.com/bfs/archive/test.jpg',
                  size: 48,
                  borderRadius: 10,
                ),
              ),
            ),
          ),
        );
        final image = tester.widget<Image>(find.byType(Image));
        final resize = image.image as ResizeImage;
        expect(resize.width, 144);
        expect(resize.height, isNull);
        final provider = resize.imageProvider as NetworkImage;
        expect(provider.url, 'https://i0.hdslb.com/bfs/archive/test.jpg');
        expect(provider.headers?['Referer'], 'https://www.bilibili.com/');
        expect(provider.headers?['User-Agent'], contains('Mozilla/5.0'));
      },
    );

    testWidgets(
      'clamps aspect-preserving cacheWidth across sizes without cacheHeight',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: BiliBeatsTheme.light(),
            home: const MediaQuery(
              data: MediaQueryData(devicePixelRatio: 2.0),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      ArtworkImage(
                        url: 'https://i0.hdslb.com/tiny.jpg',
                        size: 20,
                      ),
                      ArtworkImage(
                        url: 'https://i0.hdslb.com/mid.jpg',
                        size: 60,
                      ),
                      ArtworkImage(
                        url: 'https://i0.hdslb.com/hero.jpg',
                        size: 800,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        final images = tester.widgetList<Image>(find.byType(Image)).toList();
        expect(images, hasLength(3));
        final resizes = images.map((img) => img.image as ResizeImage).toList();
        expect(resizes[0].width, 64);
        expect(resizes[0].height, isNull);
        expect(resizes[1].width, 180);
        expect(resizes[1].height, isNull);
        expect(resizes[2].width, 1024);
        expect(resizes[2].height, isNull);
      },
    );

    testWidgets('renders placeholder for null/empty url and on load error', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: BiliBeatsTheme.dark(),
          home: const Scaffold(
            body: Column(
              children: [
                ArtworkImage(url: null, size: 48),
                ArtworkImage(url: '   ', size: 48),
                ArtworkImage(
                  url: 'https://i0.hdslb.com/fail.jpg',
                  size: 48,
                  imageProviderOverride: _FailingImageProvider(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(ArtworkImage.placeholderKey), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders imageProviderOverride without error', (tester) async {
      // 1x1 transparent PNG
      final pngBytes = Uint8List.fromList(<int>[
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        0x00,
        0x00,
        0x00,
        0x0D,
        0x49,
        0x48,
        0x44,
        0x52,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
        0x01,
        0x08,
        0x06,
        0x00,
        0x00,
        0x00,
        0x1F,
        0x15,
        0xC4,
        0x89,
        0x00,
        0x00,
        0x00,
        0x0A,
        0x49,
        0x44,
        0x41,
        0x54,
        0x78,
        0x9C,
        0x63,
        0x00,
        0x01,
        0x00,
        0x00,
        0x05,
        0x00,
        0x01,
        0x0D,
        0x0A,
        0x2D,
        0xB4,
        0x00,
        0x00,
        0x00,
        0x00,
        0x49,
        0x45,
        0x4E,
        0x44,
        0xAE,
        0x42,
        0x60,
        0x82,
      ]);
      await tester.pumpWidget(
        MaterialApp(
          theme: BiliBeatsTheme.light(),
          home: Scaffold(
            body: ArtworkImage(
              url: 'https://i0.hdslb.com/ok.png',
              size: 48,
              imageProviderOverride: _ValidImageProvider(pngBytes),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
      expect(find.byKey(ArtworkImage.placeholderKey), findsNothing);
    });
  });

  group('BiliBeatsApp theme & locale toggles', () {
    testWidgets(
      'switches between light/dark theme and zh/en locales via top bar',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi();
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapApp(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        expect(
          PaintingBinding.instance.imageCache.maximumSizeBytes,
          BiliBeatsApp.maxImageCacheBytes,
        );

        final zhMaterialApp = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(zhMaterialApp.themeMode, ThemeMode.light);
        expect(zhMaterialApp.locale, const Locale('zh'));
        expect(
          find.descendant(
            of: find.byKey(BiliBeatsShell.navItemKey(AppSection.discover)),
            matching: find.text('发现'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(BiliBeatsShell.navItemKey(AppSection.search)),
            matching: find.text('搜索'),
          ),
          findsOneWidget,
        );
        expect(find.text('资料库'), findsOneWidget);
        expect(find.text('设置'), findsOneWidget);

        await tester.tap(find.byKey(BiliBeatsShell.themeToggleKey));
        await tester.pumpAndSettle();
        expect(api.prefs.themeMode, 'dark');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
          ThemeMode.dark,
        );

        await tester.tap(find.byKey(BiliBeatsShell.localeToggleKey));
        await tester.pumpAndSettle();
        expect(api.prefs.locale, 'en');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
          const Locale('en'),
        );
        expect(
          find.descendant(
            of: find.byKey(BiliBeatsShell.navItemKey(AppSection.discover)),
            matching: find.text('Discover'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(BiliBeatsShell.navItemKey(AppSection.search)),
            matching: find.text('Search'),
          ),
          findsOneWidget,
        );
        expect(find.text('Library'), findsOneWidget);
        expect(find.text('Settings'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  });

  group('Responsive layout without overflow', () {
    for (final size in const [
      Size(800, 600),
      Size(960, 640),
      Size(1260, 840),
    ]) {
      for (final locale in const ['zh', 'en']) {
        testWidgets(
          'shell renders overflow-free at ${size.width.toInt()}x${size.height.toInt()} in $locale',
          (tester) async {
            await _setSurfaceSize(tester, size);
            final api = _FakeBridgeApi()
              ..prefs = AppPreferences(
                themeMode: locale == 'zh' ? 'light' : 'dark',
                locale: locale,
                motionMode: 'immersive',
                audioQuality: AudioQuality.high,
                volume: 0.65,
                playMode: PlayMode.loopAll,
              );
            addTearDown(api.close);

            await tester.pumpWidget(
              _wrapApp(api: api, child: const BiliBeatsApp()),
            );
            await tester.pumpAndSettle();

            final longTrack = _track(
              'BV1long',
              '1',
              title: 'A Very Long Symphonic Track Title That Must Ellipsize Cleanly',
              artist: 'Orchestra Name With Many Words And Characters',
              coverUrl: '',
            );
            api.queueController.add(
              QueueSnapshot(
                items: [
                  longTrack,
                  _track('BV1next', '2', coverUrl: ''),
                ],
                currentIndex: BigInt.zero,
                positionMs: BigInt.from(42000),
                playMode: PlayMode.loopAll,
              ),
            );
            api.clockController.add(
              PlaybackClockAnchor(
                positionMs: BigInt.from(42000),
                durationMs: BigInt.from(215000),
                monotonicAnchorMs: BigInt.from(1000),
                isPlaying: false,
                playbackRate: 1.0,
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // Open QueueDrawer at this viewport size too.
            await tester.tap(find.byKey(PlayerBar.queueButtonKey));
            await tester.pumpAndSettle();
            expect(find.byType(QueueDrawer), findsOneWidget);
            expect(tester.takeException(), isNull);

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
          },
        );
      }
    }
  });

  group('PlayerBar, QueueDrawer, navigation & Toast', () {
    testWidgets(
      'drives transport, seek, play-mode cycle, volume, like, and lyrics overlay',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi()
          ..prefs = const AppPreferences(
            themeMode: 'dark',
            locale: 'en',
            motionMode: 'immersive',
            audioQuality: AudioQuality.hiRes,
            volume: 0.75,
            playMode: PlayMode.sequential,
          );
        addTearDown(api.close);

        String? lastSubmittedQuery;
        var authTapped = 0;

        await tester.pumpWidget(
          _wrapApp(
            api: api,
            child: BiliBeatsApp(
              onSearchSubmit: (q) => lastSubmittedQuery = q,
              onAuthTap: () => authTapped++,
              searchBuilder: (ctx, query) =>
                  Center(child: Text('SEARCH:$query')),
              libraryBuilder: (ctx) =>
                  const Center(child: Text('LIBRARY_VIEW')),
              settingsBuilder: (ctx) =>
                  const Center(child: Text('SETTINGS_VIEW')),
              lyricsOverlayBuilder: (ctx, onClose) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('LYRICS_OVERLAY'),
                    TextButton(onPressed: onClose, child: const Text('DONE')),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final t1 = _track('BV1a', '1', title: 'Track One', coverUrl: '');
        final t2 = _track('BV1b', '2', title: 'Track Two', coverUrl: '');
        api.queueController.add(
          QueueSnapshot(
            items: [t1, t2],
            currentIndex: BigInt.zero,
            positionMs: BigInt.from(10000),
            playMode: PlayMode.sequential,
          ),
        );
        api.statesController.add(
          const EngineStates(
            playback: PlaybackState.playing,
            network: NetworkState.streaming,
            outputDevice: OutputDeviceState.ready,
          ),
        );
        api.clockController.add(
          PlaybackClockAnchor(
            positionMs: BigInt.from(10000),
            durationMs: BigInt.from(100000),
            monotonicAnchorMs: BigInt.from(500),
            isPlaying: true,
            playbackRate: 1.0,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Navigation + search submission + auth chip
        await tester.tap(find.text('Library'));
        await tester.pump();
        expect(find.text('LIBRARY_VIEW'), findsOneWidget);

        await tester.tap(find.text('Settings'));
        await tester.pump();
        expect(find.text('SETTINGS_VIEW'), findsOneWidget);

        await tester.enterText(
          find.byKey(BiliBeatsShell.searchFieldKey),
          'vocaloid',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump();
        expect(lastSubmittedQuery, 'vocaloid');
        expect(find.text('SEARCH:vocaloid'), findsOneWidget);

        await tester.tap(find.byKey(BiliBeatsShell.authChipKey));
        await tester.pump();
        expect(authTapped, 1);

        // Transport controls
        await tester.tap(find.byKey(PlayerBar.prevButtonKey));
        await tester.tap(find.byKey(PlayerBar.playPauseButtonKey));
        await tester.tap(find.byKey(PlayerBar.nextButtonKey));
        await tester.pump();
        expect(api.prevCalls, 1);
        expect(api.togglePauseCalls, 1);
        expect(api.nextCalls, 1);

        // Like toggle
        await tester.tap(find.byKey(PlayerBar.likeButtonKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 20));
        expect(api.liked, [t1]);

        // Play mode cycle: sequential -> loopAll -> loopOne -> shuffle -> sequential
        for (final expected in [
          PlayMode.loopAll,
          PlayMode.loopOne,
          PlayMode.shuffle,
          PlayMode.sequential,
        ]) {
          await tester.tap(find.byKey(PlayerBar.playModeButtonKey));
          await tester.pump();
          api.queueController.add(
            QueueSnapshot(
              items: [t1, t2],
              currentIndex: BigInt.zero,
              positionMs: BigInt.from(10000),
              playMode: expected,
            ),
          );
          await tester.pump();
        }
        expect(api.playModes, [
          PlayMode.loopAll,
          PlayMode.loopOne,
          PlayMode.shuffle,
          PlayMode.sequential,
        ]);

        // Seek commit
        final seekSlider = tester.widget<Slider>(
          find.byKey(PlayerBar.seekSliderKey),
        );
        seekSlider.onChangeStart!(25000);
        seekSlider.onChanged!(45000);
        seekSlider.onChangeEnd!(45000);
        await tester.pump();
        expect(api.seekCalls, [BigInt.from(45000)]);

        // Zero-duration disables seek slider
        api.clockController.add(
          PlaybackClockAnchor(
            positionMs: BigInt.zero,
            durationMs: BigInt.zero,
            monotonicAnchorMs: BigInt.from(1000),
            isPlaying: false,
            playbackRate: 1.0,
          ),
        );
        await tester.pump();
        final disabledSeek = tester.widget<Slider>(
          find.byKey(PlayerBar.seekSliderKey),
        );
        expect(disabledSeek.onChangeEnd, isNull);

        // Mute / unmute & volume slider
        await tester.tap(find.byKey(PlayerBar.muteButtonKey));
        await tester.pump();
        expect(api.volumeCalls.last, 0.0);

        await tester.tap(find.byKey(PlayerBar.muteButtonKey));
        await tester.pump();
        expect(api.volumeCalls.last, closeTo(0.75, 0.001));

        final volSlider = tester.widget<Slider>(
          find.byKey(PlayerBar.volumeSliderKey),
        );
        volSlider.onChanged!(0.4);
        await tester.pump();
        expect(api.volumeCalls.last, closeTo(0.4, 0.001));

        // Open lyrics overlay via artwork tap, close via builder callback
        await tester.tap(find.byKey(PlayerBar.artworkTapKey));
        await tester.pumpAndSettle();
        expect(find.text('LYRICS_OVERLAY'), findsOneWidget);
        await tester.tap(find.text('DONE'));
        await tester.pumpAndSettle();
        expect(find.text('LYRICS_OVERLAY'), findsNothing);

        // Re-open lyrics overlay via PlayerBar lyrics button
        await tester.tap(find.byKey(PlayerBar.lyricsButtonKey));
        await tester.pumpAndSettle();
        expect(find.text('LYRICS_OVERLAY'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'QueueDrawer toggles, jumps, removes, clears, and handles empty state',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi()
          ..prefs = const AppPreferences(
            themeMode: 'light',
            locale: 'en',
            motionMode: 'immersive',
            audioQuality: AudioQuality.high,
            volume: 0.8,
            playMode: PlayMode.sequential,
          );
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapApp(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        final t1 = _track('BV1q1', '1', title: 'Queue First', coverUrl: '');
        final t2 = _track('BV1q2', '2', title: 'Queue Second', coverUrl: '');
        api.queueController.add(
          QueueSnapshot(
            items: [t1, t2],
            currentIndex: BigInt.zero,
            positionMs: BigInt.zero,
            playMode: PlayMode.sequential,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(QueueDrawer), findsNothing);
        await tester.tap(find.byKey(PlayerBar.queueButtonKey));
        await tester.pumpAndSettle();
        expect(find.byType(QueueDrawer), findsOneWidget);

        final l10n = AppLocalizations.of(
          tester.element(find.byType(QueueDrawer)),
        );
        expect(find.text(l10n.queueCount(2)), findsOneWidget);

        await tester.tap(find.byKey(QueueDrawer.itemKey(1)));
        await tester.pump();
        expect(api.playedQueueIndices, [1]);

        await tester.tap(find.byKey(QueueDrawer.removeItemKey(0)));
        await tester.pump();
        expect(api.removedQueueIndices, [0]);

        await tester.tap(find.byKey(QueueDrawer.clearButtonKey));
        await tester.pumpAndSettle();
        expect(api.clearQueueCalls, 0);
        await tester.tap(find.text(l10n.cancel));
        await tester.pumpAndSettle();
        expect(api.clearQueueCalls, 0);

        await tester.tap(find.byKey(QueueDrawer.clearButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(QueueDrawer.confirmClearButtonKey));
        await tester.pumpAndSettle();
        expect(api.clearQueueCalls, 1);

        api.queueController.add(
          QueueSnapshot(
            items: const [],
            currentIndex: null,
            positionMs: BigInt.zero,
            playMode: PlayMode.sequential,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.queueEmpty), findsOneWidget);

        await tester.tap(find.byKey(QueueDrawer.closeButtonKey));
        await tester.pumpAndSettle();
        expect(find.byType(QueueDrawer), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'displays global toast banner and supports manual & auto dismiss',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi()
          ..prefs = const AppPreferences(
            themeMode: 'dark',
            locale: 'en',
            motionMode: 'immersive',
            audioQuality: AudioQuality.high,
            volume: 0.8,
            playMode: PlayMode.sequential,
          );
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapApp(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        api.toastsController.add(
          const ToastEvent(
            level: ToastLevel.warning,
            code: ToastCode.custom,
            message: 'Reconnecting...',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Reconnecting...'), findsOneWidget);

        await tester.tap(find.byKey(BiliBeatsShell.toastCloseKey));
        await tester.pumpAndSettle();
        expect(find.text('Reconnecting...'), findsNothing);

        api.toastsController.add(
          const ToastEvent(
            level: ToastLevel.error,
            code: ToastCode.custom,
            message: 'Stream failed',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Stream failed'), findsOneWidget);

        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('Stream failed'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'localizes backend ToastCode events in English and Simplified Chinese',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi()
          ..prefs = const AppPreferences(
            themeMode: 'dark',
            locale: 'en',
            motionMode: 'immersive',
            audioQuality: AudioQuality.high,
            volume: 0.8,
            playMode: PlayMode.sequential,
          );
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapApp(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        final l10nEn = await AppLocalizations.delegate.load(const Locale('en'));
        final l10nZh = await AppLocalizations.delegate.load(const Locale('zh'));

        final cases = <(ToastEvent, String Function(AppLocalizations))>[
          (
            const ToastEvent(
              level: ToastLevel.info,
              code: ToastCode.queueEnd,
              message: '',
            ),
            (l) => l.toastQueueEnd,
          ),
          (
            const ToastEvent(
              level: ToastLevel.warning,
              code: ToastCode.loginProfileFetchFailed,
              message: '',
              detail: 'timeout',
            ),
            (l) => l.toastLoginProfileFetchFailed('timeout'),
          ),
          (
            const ToastEvent(
              level: ToastLevel.warning,
              code: ToastCode.credentialStoreUnavailable,
              message: '',
              detail: 'keyring locked',
            ),
            (l) => l.toastCredentialStoreUnavailable('keyring locked'),
          ),
          (
            const ToastEvent(
              level: ToastLevel.error,
              code: ToastCode.sessionRestoreFailed,
              message: '',
              detail: 'network down',
            ),
            (l) => l.toastSessionRestoreFailed('network down'),
          ),
          (
            const ToastEvent(
              level: ToastLevel.error,
              code: ToastCode.autoAdvanceFailed,
              message: '',
              detail: 'decode error',
            ),
            (l) => l.toastAutoAdvanceFailed('decode error'),
          ),
          (
            const ToastEvent(
              level: ToastLevel.error,
              code: ToastCode.consecutiveErrorsStopped,
              message: '',
              detail: 'http 503',
              count: 5,
            ),
            (l) => l.toastConsecutiveErrorsStopped(5, 'http 503'),
          ),
          (
            const ToastEvent(
              level: ToastLevel.error,
              code: ToastCode.trackSkippedOnError,
              message: '',
              detail: 'not found',
            ),
            (l) => l.toastTrackSkippedOnError('not found'),
          ),
          (
            const ToastEvent(
              level: ToastLevel.error,
              code: ToastCode.skipFailed,
              message: '',
              detail: 'busy',
            ),
            (l) => l.toastSkipFailed('busy'),
          ),
          (
            const ToastEvent(
              level: ToastLevel.error,
              code: ToastCode.playbackFailed,
              message: '',
              detail: 'sink lost',
            ),
            (l) => l.toastPlaybackFailed('sink lost'),
          ),
        ];

        for (final (event, expectedBuilder) in cases) {
          api.toastsController.add(event);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(find.text(expectedBuilder(l10nEn)), findsOneWidget);
        }

        // Switch locale to zh and confirm backend toasts render in Chinese.
        await tester.tap(find.byKey(BiliBeatsShell.localeToggleKey));
        await tester.pumpAndSettle();

        for (final (event, expectedBuilder) in cases) {
          api.toastsController.add(event);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(find.text(expectedBuilder(l10nZh)), findsOneWidget);
        }

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'preserves PlayerBar volume and playMode across top-bar toggles and SettingsPage changes',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi()
          ..prefs = const AppPreferences(
            themeMode: 'light',
            locale: 'en',
            motionMode: 'immersive',
            audioQuality: AudioQuality.high,
            volume: 0.75,
            playMode: PlayMode.sequential,
          );
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapApp(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        // Adjust volume & playMode via PlayerBar.
        tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).onChanged!(
          0.33,
        );
        await tester.tap(find.byKey(PlayerBar.playModeButtonKey));
        await tester.pumpAndSettle();

        expect(api.volumeCalls.last, closeTo(0.33, 0.001));
        expect(api.playModes.last, PlayMode.loopAll);

        // Toggle theme and locale from the top bar.
        await tester.tap(find.byKey(BiliBeatsShell.themeToggleKey));
        await tester.tap(find.byKey(BiliBeatsShell.localeToggleKey));
        await tester.pumpAndSettle();

        // Navigate to SettingsPage and update quality and motion.
        await tester.tap(
          find.byKey(BiliBeatsShell.navItemKey(AppSection.settings)),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(SettingsPage.qualityOptionKey(AudioQuality.hiRes)),
        );
        await tester.tap(find.byKey(SettingsPage.motionOptionKey('reduced')));
        await tester.pumpAndSettle();

        expect(api.updatedPrefs.length, 4);
        for (final saved in api.updatedPrefs) {
          expect(saved.volume, closeTo(0.33, 0.001));
          expect(saved.playMode, PlayMode.loopAll);
        }
        expect(api.prefs.themeMode, 'dark');
        expect(api.prefs.locale, 'zh');
        expect(api.prefs.audioQuality, AudioQuality.hiRes);
        expect(api.prefs.motionMode, 'reduced');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'ignores and disables top-bar theme and locale toggles while preferences are still loading',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final completer = Completer<AppPreferences>();
        final api = _FakeBridgeApi()..prefsCompleter = completer;
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapApp(api: api, child: const BiliBeatsApp()),
        );
        await tester.pump();

        expect(
          tester
              .widget<IconButton>(find.byKey(BiliBeatsShell.themeToggleKey))
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<OutlinedButton>(
                find.byKey(BiliBeatsShell.localeToggleKey),
              )
              .onPressed,
          isNull,
        );

        await tester.tap(
          find.byKey(BiliBeatsShell.themeToggleKey),
          warnIfMissed: false,
        );
        await tester.tap(
          find.byKey(BiliBeatsShell.localeToggleKey),
          warnIfMissed: false,
        );
        await tester.pump();
        expect(api.updatedPrefs, isEmpty);

        completer.complete(
          const AppPreferences(
            themeMode: 'dark',
            locale: 'en',
            motionMode: 'reduced',
            audioQuality: AudioQuality.hiRes,
            volume: 0.42,
            playMode: PlayMode.shuffle,
          ),
        );
        api.prefsCompleter = null;
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<IconButton>(find.byKey(BiliBeatsShell.themeToggleKey))
              .onPressed,
          isNotNull,
        );
        expect(
          tester
              .widget<OutlinedButton>(
                find.byKey(BiliBeatsShell.localeToggleKey),
              )
              .onPressed,
          isNotNull,
        );

        await tester.tap(find.byKey(BiliBeatsShell.themeToggleKey));
        await tester.pumpAndSettle();
        expect(api.updatedPrefs.length, 1);
        expect(api.updatedPrefs.single.themeMode, 'light');
        expect(api.updatedPrefs.single.locale, 'en');
        expect(api.updatedPrefs.single.motionMode, 'reduced');
        expect(api.updatedPrefs.single.audioQuality, AudioQuality.hiRes);
        expect(api.updatedPrefs.single.volume, closeTo(0.42, 0.001));
        expect(api.updatedPrefs.single.playMode, PlayMode.shuffle);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'resets seek drag state on track change and ignores stale onChangeEnd',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi()
          ..prefs = const AppPreferences(
            themeMode: 'light',
            locale: 'en',
            motionMode: 'immersive',
            audioQuality: AudioQuality.high,
            volume: 0.75,
            playMode: PlayMode.sequential,
          );
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapApp(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        final t1 = _track('BV1t1', '1', title: 'First Track', coverUrl: '');
        final t2 = _track('BV1t2', '2', title: 'Second Track', coverUrl: '');
        api.queueController.add(
          QueueSnapshot(
            items: [t1, t2],
            currentIndex: BigInt.zero,
            positionMs: BigInt.from(10000),
            playMode: PlayMode.sequential,
          ),
        );
        api.clockController.add(
          PlaybackClockAnchor(
            positionMs: BigInt.from(10000),
            durationMs: BigInt.from(100000),
            monotonicAnchorMs: BigInt.from(500),
            isPlaying: false,
            playbackRate: 1.0,
          ),
        );
        await tester.pumpAndSettle();

        final initialSlider = tester.widget<Slider>(
          find.byKey(PlayerBar.seekSliderKey),
        );
        initialSlider.onChangeStart!(25000);
        initialSlider.onChanged!(60000);
        await tester.pump();
        expect(
          tester.widget<Slider>(find.byKey(PlayerBar.seekSliderKey)).value,
          60000,
        );

        // Simulate auto-advance to t2 mid-drag.
        api.queueController.add(
          QueueSnapshot(
            items: [t1, t2],
            currentIndex: BigInt.one,
            positionMs: BigInt.zero,
            playMode: PlayMode.sequential,
          ),
        );
        await tester.pumpAndSettle();

        final resetSlider = tester.widget<Slider>(
          find.byKey(PlayerBar.seekSliderKey),
        );
        expect(resetSlider.value, 0);

        // Releasing the stale drag must not dispatch seekMs for the new track.
        resetSlider.onChangeEnd!(60000);
        await tester.pump();
        expect(api.seekCalls, isEmpty);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'surfaces RPC failures via error toast banner and rolls back optimistic volume',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi()
          ..prefs = const AppPreferences(
            themeMode: 'dark',
            locale: 'en',
            motionMode: 'immersive',
            audioQuality: AudioQuality.high,
            volume: 0.75,
            playMode: PlayMode.sequential,
          );
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapApp(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(PlayerBar)),
        );

        api.setVolumeError = const BridgeError(
          code: 'AUDIO',
          message: 'device busy',
        );
        final volSlider = tester.widget<Slider>(
          find.byKey(PlayerBar.volumeSliderKey),
        );
        expect(volSlider.value, closeTo(0.75, 0.001));

        volSlider.onChanged!(0.25);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text(l10n.errorWithDetail('device busy')), findsOneWidget);
        expect(
          tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).value,
          closeTo(0.75, 0.001),
        );

        // Dismiss and trigger the exact same BridgeError again; it must still display.
        await tester.tap(find.byKey(BiliBeatsShell.toastCloseKey));
        await tester.pumpAndSettle();
        expect(find.text(l10n.errorWithDetail('device busy')), findsNothing);

        tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).onChanged!(
          0.1,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text(l10n.errorWithDetail('device busy')), findsOneWidget);

        // QueueDrawer non-BridgeError failure surfaces localized errorGeneric.
        api.queueController.add(
          QueueSnapshot(
            items: [_track('BV1err', '1', title: 'Track', coverUrl: '')],
            currentIndex: BigInt.zero,
            positionMs: BigInt.zero,
            playMode: PlayMode.sequential,
          ),
        );
        api.clearQueueError = StateError('boom');
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(PlayerBar.queueButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(QueueDrawer.clearButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(QueueDrawer.confirmClearButtonKey));
        await tester.pumpAndSettle();
        expect(find.text(l10n.errorGeneric), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'applies external appPreferencesProvider volume updates after local volume writes finish',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi()
          ..prefs = const AppPreferences(
            themeMode: 'light',
            locale: 'en',
            motionMode: 'immersive',
            audioQuality: AudioQuality.high,
            volume: 0.75,
            playMode: PlayMode.sequential,
          );
        addTearDown(api.close);

        await tester.pumpWidget(
          _wrapApp(api: api, child: const BiliBeatsApp()),
        );
        await tester.pumpAndSettle();

        final container = ProviderScope.containerOf(
          tester.element(find.byType(PlayerBar)),
        );

        // First local write completes normally.
        tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).onChanged!(
          0.35,
        );
        await tester.pumpAndSettle();
        expect(api.volumeCalls.last, closeTo(0.35, 0.001));
        expect(
          tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).value,
          closeTo(0.35, 0.001),
        );

        // External preference update must apply once no local write is in flight.
        await container
            .read(appPreferencesProvider.notifier)
            .updatePreferences(
              const AppPreferences(
                themeMode: 'light',
                locale: 'en',
                motionMode: 'immersive',
                audioQuality: AudioQuality.high,
                volume: 0.2,
                playMode: PlayMode.sequential,
              ),
            );
        await tester.pumpAndSettle();
        expect(
          tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).value,
          closeTo(0.2, 0.001),
        );

        // While a local write is in flight, a queued external update waits until completion.
        final completer = Completer<void>();
        api.setVolumeCompleter = completer;
        tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).onChanged!(
          0.45,
        );
        await tester.pump();
        expect(
          tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).value,
          closeTo(0.45, 0.001),
        );

        final queuedExternalWrite = container
            .read(appPreferencesProvider.notifier)
            .updatePreferences(
              const AppPreferences(
                themeMode: 'light',
                locale: 'en',
                motionMode: 'immersive',
                audioQuality: AudioQuality.high,
                volume: 0.9,
                playMode: PlayMode.sequential,
              ),
            );
        await tester.pump();
        expect(
          tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).value,
          closeTo(0.45, 0.001),
        );

        completer.complete();
        api.setVolumeCompleter = null;
        await queuedExternalWrite;
        await tester.pumpAndSettle();
        expect(
          tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).value,
          closeTo(0.9, 0.001),
        );

        // After completion, external updates apply again.
        await container
            .read(appPreferencesProvider.notifier)
            .updatePreferences(
              const AppPreferences(
                themeMode: 'light',
                locale: 'en',
                motionMode: 'immersive',
                audioQuality: AudioQuality.high,
                volume: 0.6,
                playMode: PlayMode.sequential,
              ),
            );
        await tester.pumpAndSettle();
        expect(
          tester.widget<Slider>(find.byKey(PlayerBar.volumeSliderKey)).value,
          closeTo(0.6, 0.001),
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'lazily mounts tabs and keeps visited tab state alive via IndexedStack',
      (tester) async {
        await _setSurfaceSize(tester, const Size(1280, 800));
        final api = _FakeBridgeApi()
          ..prefs = const AppPreferences(
            themeMode: 'light',
            locale: 'en',
            motionMode: 'immersive',
            audioQuality: AudioQuality.high,
            volume: 0.75,
            playMode: PlayMode.sequential,
          );
        addTearDown(api.close);

        var libraryBuilds = 0;
        var settingsBuilds = 0;

        await tester.pumpWidget(
          _wrapApp(
            api: api,
            child: BiliBeatsApp(
              initialSection: AppSection.search,
              searchBuilder: (ctx, query) => const _StatefulCounterTab(
                key: ValueKey<String>('counter_search_tab'),
              ),
              libraryBuilder: (ctx) {
                libraryBuilds++;
                return const Center(child: Text('LIB_LAZY'));
              },
              settingsBuilder: (ctx) {
                settingsBuilds++;
                return const Center(child: Text('SET_LAZY'));
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(libraryBuilds, 0);
        expect(settingsBuilds, 0);
        expect(find.text('COUNT:0'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('counter_inc')));
        await tester.pump();
        expect(find.text('COUNT:1'), findsOneWidget);

        await tester.tap(
          find.byKey(BiliBeatsShell.navItemKey(AppSection.library)),
        );
        await tester.pumpAndSettle();
        expect(libraryBuilds, 1);
        expect(settingsBuilds, 0);
        expect(find.text('LIB_LAZY'), findsOneWidget);
        expect(find.text('COUNT:1'), findsNothing);

        await tester.tap(
          find.byKey(BiliBeatsShell.navItemKey(AppSection.search)),
        );
        await tester.pumpAndSettle();
        expect(find.text('COUNT:1'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  });
}

class _StatefulCounterTab extends StatefulWidget {
  const _StatefulCounterTab({super.key});

  @override
  State<_StatefulCounterTab> createState() => _StatefulCounterTabState();
}

class _StatefulCounterTabState extends State<_StatefulCounterTab> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('COUNT:$_count'),
          TextButton(
            key: const ValueKey<String>('counter_inc'),
            onPressed: () => setState(() => _count++),
            child: const Text('INC'),
          ),
        ],
      ),
    );
  }
}
