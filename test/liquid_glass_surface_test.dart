import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bilibeats/core/bridge/api.dart';
import 'package:bilibeats/core/bridge/app_providers.dart';
import 'package:bilibeats/core/design_system/tokens.dart';
import 'package:bilibeats/core/theme/app_theme.dart';
import 'package:bilibeats/shared/shaders/cover_palette.dart';
import 'package:bilibeats/shared/widgets/ambient_glass_canvas.dart';
import 'package:bilibeats/shared/widgets/liquid_glass_surface.dart';
import 'package:bilibeats/shared/widgets/shell_insets.dart';
import 'package:flutter/rendering.dart' show RenderBackdropFilter;
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

Track _track(String bvid, String cid, {required String coverUrl}) {
  return Track(
    id: TrackId(bvid: bvid, cid: cid),
    title: 'Track $bvid',
    artist: const Artist(id: '1', name: 'Artist'),
    durationSecs: BigInt.from(180),
    coverUrl: coverUrl,
    pageCount: 1,
  );
}

QueueSnapshot _snapshotWithCover(String? coverUrl, {String bvid = 'BV1'}) {
  if (coverUrl == null) {
    return QueueSnapshot(
      items: const <Track>[],
      currentIndex: null,
      positionMs: BigInt.zero,
      playMode: PlayMode.sequential,
    );
  }
  return QueueSnapshot(
    items: <Track>[_track(bvid, '1', coverUrl: coverUrl)],
    currentIndex: BigInt.zero,
    positionMs: BigInt.zero,
    playMode: PlayMode.sequential,
  );
}

AppPreferences _prefs({String motionMode = 'immersive', double volume = 0.7}) {
  return AppPreferences(
    themeMode: 'light',
    locale: 'en',
    motionMode: motionMode,
    audioQuality: AudioQuality.high,
    volume: volume,
    playMode: PlayMode.sequential,
  );
}

class _MutablePrefsNotifier extends AppPreferencesNotifier {
  _MutablePrefsNotifier(this._initial);

  final AppPreferences _initial;

  @override
  Future<AppPreferences> build() async => _initial;

  void emit(AppPreferences next) {
    state = AsyncData<AppPreferences>(next);
  }
}

class _PendingPrefsNotifier extends AppPreferencesNotifier {
  _PendingPrefsNotifier(this.completer);

  final Completer<AppPreferences> completer;

  @override
  Future<AppPreferences> build() => completer.future;
}

class _RecordingCoverPaletteExtractor extends CoverPaletteExtractor {
  _RecordingCoverPaletteExtractor({required this.loader})
    : super(rgbaLoader: loader);

  final Future<Uint8List?> Function(String normalizedUrl) loader;
  final List<String?> requestedUrls = <String?>[];
  final Map<String, Completer<List<Color>>> pending =
      <String, Completer<List<Color>>>{};
  final Map<String, List<Color>> results = <String, List<Color>>{};
  final Map<String, Object> errors = <String, Object>{};
  bool useManualCompleters = false;

  @override
  Future<List<Color>> extract(
    String? coverUrl, {
    BiliBeatsTokens fallbackTokens = BiliBeatsTokens.dark,
  }) {
    requestedUrls.add(coverUrl);
    if (useManualCompleters) {
      final normalized = CoverPaletteExtractor.normalizeUrl(coverUrl) ?? '';
      final completer = pending.putIfAbsent(
        normalized,
        Completer<List<Color>>.new,
      );
      return completer.future;
    }
    final normalized = CoverPaletteExtractor.normalizeUrl(coverUrl) ?? '';
    final err = errors[normalized];
    if (err != null) {
      return Future<List<Color>>.error(err);
    }
    final preset = results[normalized];
    if (preset != null) {
      return Future<List<Color>>.value(preset);
    }
    return super.extract(coverUrl, fallbackTokens: fallbackTokens);
  }
}

class _CountingBuildChild extends StatelessWidget {
  const _CountingBuildChild({required this.onBuild});

  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild();
    return const Text('Glass Child');
  }
}

/// Finds the first [DecoratedBox] directly painting a solid `color` matching
/// [expected], verifying glass fill selection without tying to widget depth.
bool _hasFilledDecoratedBox(WidgetTester tester, Finder root, Color expected) {
  final boxes = tester.widgetList<DecoratedBox>(
    find.descendant(of: root, matching: find.byType(DecoratedBox)),
  );
  for (final box in boxes) {
    final decoration = box.decoration;
    if (decoration is BoxDecoration && decoration.color == expected) {
      return true;
    }
  }
  return false;
}

bool _hasOuterShadow(WidgetTester tester, Finder root) {
  return find
      .descendant(
        of: root,
        matching: find.byKey(LiquidGlassSurface.shadowPaintKey),
      )
      .evaluate()
      .isNotEmpty;
}

bool _hasDecoratedBoxShadow(WidgetTester tester, Finder root) {
  final boxes = tester.widgetList<DecoratedBox>(
    find.descendant(of: root, matching: find.byType(DecoratedBox)),
  );
  for (final box in boxes) {
    final decoration = box.decoration;
    if (decoration is BoxDecoration &&
        decoration.boxShadow != null &&
        decoration.boxShadow!.isNotEmpty) {
      return true;
    }
  }
  return false;
}

void main() {
  group('BiliBeatsTokens & BiliBeatsLayout Liquid Glass tokens', () {
    test('define exact Light & Dark glass token and layout values', () {
      expect(BiliBeatsTokens.light.glassFill, const Color(0xE6FFFFFF));
      expect(BiliBeatsTokens.light.glassFillDense, const Color(0xF2FFFFFF));
      expect(BiliBeatsTokens.light.glassFillSubtle, const Color(0xE6F7F7F8));
      expect(BiliBeatsTokens.light.glassSpecularTop, const Color(0xCCFFFFFF));
      expect(
        BiliBeatsTokens.light.glassSpecularBottom,
        const Color(0x33FFFFFF),
      );
      expect(BiliBeatsTokens.light.glassInnerGlow, const Color(0x33FFFFFF));
      expect(BiliBeatsTokens.light.glassShadow, const Color(0x1A000000));

      expect(BiliBeatsTokens.dark.glassFill, const Color(0xF01C1C1E));
      expect(BiliBeatsTokens.dark.glassFillDense, const Color(0xF52C2C2E));
      expect(BiliBeatsTokens.dark.glassFillSubtle, const Color(0xEB1C1C1E));
      expect(BiliBeatsTokens.dark.glassSpecularTop, const Color(0x42FFFFFF));
      expect(BiliBeatsTokens.dark.glassSpecularBottom, const Color(0x14FFFFFF));
      expect(BiliBeatsTokens.dark.glassInnerGlow, const Color(0x0DFFFFFF));
      expect(BiliBeatsTokens.dark.glassShadow, const Color(0x66000000));

      expect(BiliBeatsLayout.islandMargin, 12.0);
      expect(BiliBeatsLayout.islandRadius, 20.0);
      expect(BiliBeatsLayout.dockRadius, 38.0);
      expect(BiliBeatsLayout.capsuleHeight, 44.0);
      expect(BiliBeatsLayout.playerBarHeight, 76.0);
      expect(BiliBeatsLayout.glassBlurSigma, 24.0);
      expect(BiliBeatsLayout.glassBlurSigmaLight, 18.0);
    });

    test('copyWith and lerp preserve and interpolate all glass tokens', () {
      const c1 = Color(0x11223344);
      const c2 = Color(0x22334455);
      const c3 = Color(0x33445566);
      const c4 = Color(0x44556677);
      const c5 = Color(0x55667788);
      const c6 = Color(0x66778899);
      const c7 = Color(0x778899AA);

      final copied = BiliBeatsTokens.light.copyWith(
        glassFill: c1,
        glassFillDense: c2,
        glassFillSubtle: c3,
        glassSpecularTop: c4,
        glassSpecularBottom: c5,
        glassInnerGlow: c6,
        glassShadow: c7,
      );
      expect(copied.glassFill, c1);
      expect(copied.glassFillDense, c2);
      expect(copied.glassFillSubtle, c3);
      expect(copied.glassSpecularTop, c4);
      expect(copied.glassSpecularBottom, c5);
      expect(copied.glassInnerGlow, c6);
      expect(copied.glassShadow, c7);
      expect(copied.accent, BiliBeatsTokens.light.accent);

      final mid = BiliBeatsTokens.light.lerp(BiliBeatsTokens.dark, 0.5);
      expect(
        mid.glassFill,
        Color.lerp(
          BiliBeatsTokens.light.glassFill,
          BiliBeatsTokens.dark.glassFill,
          0.5,
        ),
      );
      expect(
        mid.glassFillDense,
        Color.lerp(
          BiliBeatsTokens.light.glassFillDense,
          BiliBeatsTokens.dark.glassFillDense,
          0.5,
        ),
      );
      expect(
        mid.glassFillSubtle,
        Color.lerp(
          BiliBeatsTokens.light.glassFillSubtle,
          BiliBeatsTokens.dark.glassFillSubtle,
          0.5,
        ),
      );
      expect(
        mid.glassSpecularTop,
        Color.lerp(
          BiliBeatsTokens.light.glassSpecularTop,
          BiliBeatsTokens.dark.glassSpecularTop,
          0.5,
        ),
      );
      expect(
        mid.glassSpecularBottom,
        Color.lerp(
          BiliBeatsTokens.light.glassSpecularBottom,
          BiliBeatsTokens.dark.glassSpecularBottom,
          0.5,
        ),
      );
      expect(
        mid.glassInnerGlow,
        Color.lerp(
          BiliBeatsTokens.light.glassInnerGlow,
          BiliBeatsTokens.dark.glassInnerGlow,
          0.5,
        ),
      );
      expect(
        mid.glassShadow,
        Color.lerp(
          BiliBeatsTokens.light.glassShadow,
          BiliBeatsTokens.dark.glassShadow,
          0.5,
        ),
      );
      expect(
        identical(BiliBeatsTokens.light.lerp(null, 0.5), BiliBeatsTokens.light),
        isTrue,
      );
    });

    test(
      'maintains WCAG AA >= 4.5:1 contrast for textPrimary over glass fills',
      () {
        final lightCanvas = BiliBeatsTokens.light.bgCanvas;
        final darkCanvas = BiliBeatsTokens.dark.bgCanvas;

        for (final entry in <(String, Color, Color, Color)>[
          (
            'light glassFill over canvas',
            BiliBeatsTokens.light.textPrimary,
            BiliBeatsTokens.light.glassFill,
            lightCanvas,
          ),
          (
            'light glassFillDense over canvas',
            BiliBeatsTokens.light.textPrimary,
            BiliBeatsTokens.light.glassFillDense,
            lightCanvas,
          ),
          (
            'light glassFill over worst-case black',
            BiliBeatsTokens.light.textPrimary,
            BiliBeatsTokens.light.glassFill,
            Colors.black,
          ),
          (
            'light glassFillDense over worst-case black',
            BiliBeatsTokens.light.textPrimary,
            BiliBeatsTokens.light.glassFillDense,
            Colors.black,
          ),
          (
            'light textSecondary over glassFill on canvas',
            BiliBeatsTokens.light.textSecondary,
            BiliBeatsTokens.light.glassFill,
            lightCanvas,
          ),
          (
            'dark glassFill over canvas',
            BiliBeatsTokens.dark.textPrimary,
            BiliBeatsTokens.dark.glassFill,
            darkCanvas,
          ),
          (
            'dark glassFillDense over canvas',
            BiliBeatsTokens.dark.textPrimary,
            BiliBeatsTokens.dark.glassFillDense,
            darkCanvas,
          ),
          (
            'dark glassFill over worst-case white',
            BiliBeatsTokens.dark.textPrimary,
            BiliBeatsTokens.dark.glassFill,
            Colors.white,
          ),
          (
            'dark glassFillDense over worst-case white',
            BiliBeatsTokens.dark.textPrimary,
            BiliBeatsTokens.dark.glassFillDense,
            Colors.white,
          ),
          (
            'dark textSecondary over glassFill on canvas',
            BiliBeatsTokens.dark.textSecondary,
            BiliBeatsTokens.dark.glassFill,
            darkCanvas,
          ),
        ]) {
          final composited = Color.alphaBlend(entry.$3, entry.$4);
          final ratio = _contrastRatio(entry.$2, composited);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '${entry.$1} contrast was ${ratio.toStringAsFixed(2)}',
          );
        }
      },
    );
  });

  test('glass keeps secondary labels readable over extreme backdrops', () {
    for (final (tokens, backdrop) in [
      (BiliBeatsTokens.light, Colors.black),
      (BiliBeatsTokens.dark, Colors.white),
    ]) {
      for (final fill in [
        tokens.glassFill,
        tokens.glassFillSubtle,
        tokens.glassFillDense,
      ]) {
        final base = Color.alphaBlend(fill, backdrop);
        final lit = Color.alphaBlend(tokens.glassInnerGlow, base);
        expect(
          _contrastRatio(tokens.textSecondary, base),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.textSecondary, lit),
          greaterThanOrEqualTo(4.5),
        );
      }
    }
  });

  testWidgets(
    'increased system contrast replaces glass blur with an opaque surface',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: BiliBeatsTheme.dark(),
          home: const MediaQuery(
            data: MediaQueryData(highContrast: true),
            child: Center(
              child: LiquidGlassSurface(
                reducedMotion: false,
                child: SizedBox.square(dimension: 80),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        _hasFilledDecoratedBox(
          tester,
          find.byType(LiquidGlassSurface),
          BiliBeatsTokens.dark.bgElevated,
        ),
        isTrue,
      );
    },
  );

  group('LiquidGlassSurface', () {
    testWidgets(
      'renders BackdropFilter in immersive and standard modes (grouped and standalone)',
      (WidgetTester tester) async {
        for (final mode in <String>['immersive', 'standard']) {
          for (final grouped in <bool>[false, true]) {
            Widget content = const LiquidGlassSurface(
              child: Text('Island Body'),
            );
            if (grouped) {
              content = BackdropGroup(child: content);
            }

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  appPreferencesProvider.overrideWith(
                    () => _MutablePrefsNotifier(_prefs(motionMode: mode)),
                  ),
                ],
                child: MaterialApp(
                  theme: BiliBeatsTheme.light(),
                  home: Scaffold(body: Center(child: content)),
                ),
              ),
            );
            await tester.pumpAndSettle();

            final filterFinder = find.byType(BackdropFilter);
            expect(
              filterFinder,
              findsOneWidget,
              reason: 'Expected BackdropFilter in mode=$mode grouped=$grouped',
            );
            final renderFilter = tester.renderObject<RenderBackdropFilter>(
              filterFinder,
            );
            expect(
              renderFilter.backdropKey != null,
              grouped,
              reason:
                  'backdropKey presence mismatch for mode=$mode grouped=$grouped',
            );
            expect(
              _hasFilledDecoratedBox(
                tester,
                find.byType(LiquidGlassSurface),
                BiliBeatsTokens.light.glassFill,
              ),
              isTrue,
            );
            expect(
              _hasOuterShadow(tester, find.byType(LiquidGlassSurface)),
              isTrue,
            );
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'mounts zero BackdropFilter widgets and uses glassFillDense in reduced mode',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appPreferencesProvider.overrideWith(
                () => _MutablePrefsNotifier(_prefs(motionMode: 'reduced')),
              ),
            ],
            child: MaterialApp(
              theme: BiliBeatsTheme.light(),
              home: const Scaffold(
                body: Center(
                  child: LiquidGlassSurface(
                    variant: LiquidGlassVariant.capsule,
                    child: Text('Reduced Capsule'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.text('Reduced Capsule'), findsOneWidget);
        expect(
          _hasFilledDecoratedBox(
            tester,
            find.byType(LiquidGlassSurface),
            BiliBeatsTokens.light.glassFillDense,
          ),
          isTrue,
        );
        expect(
          _hasOuterShadow(tester, find.byType(LiquidGlassSurface)),
          isTrue,
        );
        final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
        expect(clip.borderRadius, BiliBeatsRadii.borderPill);
        expect(
          find.descendant(
            of: find.byType(LiquidGlassSurface),
            matching: find.byKey(LiquidGlassSurface.borderPaintKey),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'explicit reducedMotion works standalone without ProviderScope and respects showShadow',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: BiliBeatsTheme.dark(),
            home: const Scaffold(
              body: Center(
                child: LiquidGlassSurface(
                  reducedMotion: true,
                  showShadow: false,
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                  padding: EdgeInsets.all(10),
                  child: Text('Standalone'),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(BackdropFilter), findsNothing);
        expect(
          _hasOuterShadow(tester, find.byType(LiquidGlassSurface)),
          isFalse,
        );
        expect(
          _hasDecoratedBoxShadow(tester, find.byType(LiquidGlassSurface)),
          isFalse,
        );
        expect(
          _hasFilledDecoratedBox(
            tester,
            find.byType(LiquidGlassSurface),
            BiliBeatsTokens.dark.glassFillDense,
          ),
          isTrue,
        );
        final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
        expect(clip.borderRadius, const BorderRadius.all(Radius.circular(14)));
        final pad = tester.widget<Padding>(
          find.descendant(
            of: find.byType(LiquidGlassSurface),
            matching: find.byType(Padding),
          ),
        );
        expect(pad.padding, const EdgeInsets.all(10));
      },
    );

    testWidgets('darkOverlay forces BiliBeatsTokens.dark even in Light theme', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: BiliBeatsTheme.light(),
          home: const Scaffold(
            body: Center(
              child: LiquidGlassSurface(
                variant: LiquidGlassVariant.darkOverlay,
                reducedMotion: false,
                useBackdropGroup: false,
                child: Text('Lyrics Pill'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BackdropFilter), findsOneWidget);
      final renderFilter = tester.renderObject<RenderBackdropFilter>(
        find.byType(BackdropFilter),
      );
      expect(renderFilter.backdropKey, isNull);
      expect(
        _hasFilledDecoratedBox(
          tester,
          find.byType(LiquidGlassSurface),
          BiliBeatsTokens.dark.glassFillSubtle,
        ),
        isTrue,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: BiliBeatsTheme.light(),
          home: const Scaffold(
            body: Center(
              child: LiquidGlassSurface(
                variant: LiquidGlassVariant.darkOverlay,
                reducedMotion: true,
                child: Text('Lyrics Pill Reduced'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        _hasFilledDecoratedBox(
          tester,
          find.byType(LiquidGlassSurface),
          BiliBeatsTokens.dark.glassFillDense,
        ),
        isTrue,
      );
    });

    testWidgets(
      'paints drop shadows strictly outside the glass RRect with zero interior bleed',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: BiliBeatsTheme.light(),
            home: const Scaffold(
              body: Center(
                child: SizedBox(
                  width: 100,
                  height: 60,
                  child: LiquidGlassSurface(
                    reducedMotion: false,
                    child: SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          _hasDecoratedBoxShadow(tester, find.byType(LiquidGlassSurface)),
          isFalse,
        );

        final shadowPaint = tester.widget<CustomPaint>(
          find.byKey(LiquidGlassSurface.shadowPaintKey),
        );
        expect(shadowPaint.painter, isNotNull);

        const canvasW = 260;
        const canvasH = 220;
        const originX = 80.0;
        const originY = 80.0;
        const surfaceSize = Size(100, 60);

        final rgba = await tester.runAsync(() async {
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          canvas.translate(originX, originY);
          shadowPaint.painter!.paint(canvas, surfaceSize);
          final picture = recorder.endRecording();
          final image = await picture.toImage(canvasW, canvasH);
          try {
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            );
            return bytes!.buffer.asUint8List();
          } finally {
            image.dispose();
            picture.dispose();
          }
        });

        int alphaAt(int x, int y) => rgba![(y * canvasW + x) * 4 + 3];

        // Interior center and near-bottom pixels must have zero shadow bleed.
        expect(alphaAt(130, 110), 0);
        expect(alphaAt(130, 138), 0);
        // Exterior pixel below the island bottom edge must show shadow alpha.
        expect(alphaAt(130, 146), greaterThan(0));
      },
    );

    testWidgets(
      'modal and capsule variants use their respective glass fills and radii',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: BiliBeatsTheme.light(),
            home: const Scaffold(
              body: Column(
                children: <Widget>[
                  LiquidGlassSurface(
                    key: ValueKey<String>('capsule'),
                    variant: LiquidGlassVariant.capsule,
                    reducedMotion: false,
                    child: Text('Search'),
                  ),
                  LiquidGlassSurface(
                    key: ValueKey<String>('modal'),
                    variant: LiquidGlassVariant.modal,
                    reducedMotion: false,
                    child: Text('Dialog'),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        final capsuleFinder = find.byKey(const ValueKey<String>('capsule'));
        final modalFinder = find.byKey(const ValueKey<String>('modal'));

        expect(
          _hasFilledDecoratedBox(
            tester,
            capsuleFinder,
            BiliBeatsTokens.light.glassFillSubtle,
          ),
          isTrue,
        );
        expect(
          _hasFilledDecoratedBox(
            tester,
            modalFinder,
            BiliBeatsTokens.light.glassFillDense,
          ),
          isTrue,
        );
        expect(
          tester
              .widget<ClipRRect>(
                find.descendant(
                  of: capsuleFinder,
                  matching: find.byType(ClipRRect),
                ),
              )
              .borderRadius,
          BiliBeatsRadii.borderPill,
        );
        expect(
          tester
              .widget<ClipRRect>(
                find.descendant(
                  of: modalFinder,
                  matching: find.byType(ClipRRect),
                ),
              )
              .borderRadius,
          BorderRadius.circular(BiliBeatsLayout.islandRadius),
        );
      },
    );

    testWidgets(
      'does not rebuild on unrelated preference updates when reducedMotion is null',
      (WidgetTester tester) async {
        final prefsNotifier = _MutablePrefsNotifier(
          _prefs(motionMode: 'immersive', volume: 0.4),
        );
        var buildCount = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appPreferencesProvider.overrideWith(() => prefsNotifier),
            ],
            child: MaterialApp(
              theme: BiliBeatsTheme.light(),
              home: Scaffold(
                body: LiquidGlassSurface(
                  child: _CountingBuildChild(onBuild: () => buildCount++),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final initialBuilds = buildCount;

        prefsNotifier.emit(_prefs(motionMode: 'immersive', volume: 0.9));
        await tester.pump();
        expect(buildCount, initialBuilds);

        prefsNotifier.emit(_prefs(motionMode: 'standard', volume: 0.9));
        await tester.pump();
        expect(buildCount, initialBuilds);
        expect(find.byType(BackdropFilter), findsOneWidget);

        prefsNotifier.emit(_prefs(motionMode: 'reduced', volume: 0.9));
        await tester.pump();
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );
  });

  group('AmbientGlassCanvas', () {
    testWidgets(
      'calls CoverPaletteExtractor in immersive mode, crossfades 420ms, and stops at 1.0',
      (WidgetTester tester) async {
        final extractor = _RecordingCoverPaletteExtractor(
          loader: (_) async => null,
        );
        const trackPalette = <Color>[
          Color(0xFF882233),
          Color(0xFF553366),
          Color(0xFF224466),
          Color(0xFF111822),
        ];
        extractor.results['https://i0.hdslb.com/cover-a.jpg'] = trackPalette;

        final queueController = StreamController<QueueSnapshot>.broadcast();
        addTearDown(queueController.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appPreferencesProvider.overrideWith(
                () => _MutablePrefsNotifier(_prefs(motionMode: 'immersive')),
              ),
              queueSnapshotProvider.overrideWith((_) => queueController.stream),
              coverPaletteExtractorProvider.overrideWithValue(extractor),
            ],
            child: MaterialApp(
              theme: BiliBeatsTheme.light(),
              home: const Scaffold(body: AmbientGlassCanvas()),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.descendant(
            of: find.byType(AmbientGlassCanvas),
            matching: find.byType(RepaintBoundary),
          ),
          findsOneWidget,
        );
        final state = tester.state<AmbientGlassCanvasState>(
          find.byType(AmbientGlassCanvas),
        );
        expect(state.isAnimating, isFalse);
        expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

        queueController.add(
          _snapshotWithCover('//i0.hdslb.com/cover-a.jpg', bvid: 'BV1'),
        );
        await tester.pump();
        await tester.pump();

        expect(extractor.requestedUrls, <String?>[
          'https://i0.hdslb.com/cover-a.jpg',
        ]);
        expect(state.isAnimating, isTrue);

        await tester.pump(const Duration(milliseconds: 210));
        expect(state.isAnimating, isTrue);

        await tester.pump(const Duration(milliseconds: 250));
        expect(state.isAnimating, isFalse);
        await tester.pump(const Duration(milliseconds: 16));
        expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      },
    );

    testWidgets(
      'skips CoverPaletteExtractor and schedules zero frames in standard and reduced modes',
      (WidgetTester tester) async {
        for (final mode in <String>['standard', 'reduced']) {
          final extractor = _RecordingCoverPaletteExtractor(
            loader: (_) async => null,
          );
          final queueController = StreamController<QueueSnapshot>.broadcast();
          addTearDown(queueController.close);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appPreferencesProvider.overrideWith(
                  () => _MutablePrefsNotifier(_prefs(motionMode: mode)),
                ),
                queueSnapshotProvider.overrideWith(
                  (_) => queueController.stream,
                ),
                coverPaletteExtractorProvider.overrideWithValue(extractor),
              ],
              child: MaterialApp(
                theme: BiliBeatsTheme.dark(),
                home: const Scaffold(body: AmbientGlassCanvas()),
              ),
            ),
          );
          await tester.pump();

          queueController.add(
            _snapshotWithCover('https://i0.hdslb.com/cover-$mode.jpg'),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(
            extractor.requestedUrls,
            isEmpty,
            reason: 'Extractor must not be called in $mode mode',
          );
          final state = tester.state<AmbientGlassCanvasState>(
            find.byType(AmbientGlassCanvas),
          );
          expect(
            state.isAnimating,
            isFalse,
            reason: 'Canvas must not animate in $mode mode',
          );
          expect(
            SchedulerBinding.instance.hasScheduledFrame,
            isFalse,
            reason: 'Canvas must schedule zero frames in $mode mode',
          );
        }
      },
    );

    testWidgets(
      'ignores stale extraction result when track switches before completion',
      (WidgetTester tester) async {
        final extractor = _RecordingCoverPaletteExtractor(
          loader: (_) async => null,
        )..useManualCompleters = true;

        const paletteA = <Color>[
          Color(0xFF991111),
          Color(0xFF771111),
          Color(0xFF551111),
          Color(0xFF220808),
        ];
        const paletteB = <Color>[
          Color(0xFF116699),
          Color(0xFF114477),
          Color(0xFF112255),
          Color(0xFF081422),
        ];

        final queueController = StreamController<QueueSnapshot>.broadcast();
        addTearDown(queueController.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appPreferencesProvider.overrideWith(
                () => _MutablePrefsNotifier(_prefs(motionMode: 'immersive')),
              ),
              queueSnapshotProvider.overrideWith((_) => queueController.stream),
            ],
            child: MaterialApp(
              theme: BiliBeatsTheme.dark(),
              home: Scaffold(
                body: AmbientGlassCanvas(paletteExtractor: extractor),
              ),
            ),
          ),
        );
        await tester.pump();

        queueController.add(
          _snapshotWithCover('https://i0.hdslb.com/a.jpg', bvid: 'BVA'),
        );
        await tester.pump();
        queueController.add(
          _snapshotWithCover('https://i0.hdslb.com/b.jpg', bvid: 'BVB'),
        );
        await tester.pump();

        // Complete Track B first, advance past the 420ms crossfade.
        extractor.pending['https://i0.hdslb.com/b.jpg']!.complete(paletteB);
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        final state = tester.state<AmbientGlassCanvasState>(
          find.byType(AmbientGlassCanvas),
        );
        final paletteAfterB = List<Color>.of(state.activePalette);
        expect(state.isAnimating, isFalse);

        // Now complete stale Track A late — must be ignored!
        extractor.pending['https://i0.hdslb.com/a.jpg']!.complete(paletteA);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(state.activePalette, paletteAfterB);
        expect(state.isAnimating, isFalse);
      },
    );

    testWidgets(
      'ignores in-flight extraction when switching from immersive to reduced',
      (WidgetTester tester) async {
        final extractor = _RecordingCoverPaletteExtractor(
          loader: (_) async => null,
        )..useManualCompleters = true;
        final prefsNotifier = _MutablePrefsNotifier(
          _prefs(motionMode: 'immersive'),
        );
        final queueController = StreamController<QueueSnapshot>.broadcast();
        addTearDown(queueController.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appPreferencesProvider.overrideWith(() => prefsNotifier),
              queueSnapshotProvider.overrideWith((_) => queueController.stream),
            ],
            child: MaterialApp(
              theme: BiliBeatsTheme.light(),
              home: Scaffold(
                body: AmbientGlassCanvas(paletteExtractor: extractor),
              ),
            ),
          ),
        );
        await tester.pump();

        final state = tester.state<AmbientGlassCanvasState>(
          find.byType(AmbientGlassCanvas),
        );
        final staticPalette = List<Color>.of(state.activePalette);

        queueController.add(
          _snapshotWithCover('https://i0.hdslb.com/slow.jpg', bvid: 'BVS'),
        );
        await tester.pump();

        prefsNotifier.emit(_prefs(motionMode: 'reduced'));
        await tester.pump();

        extractor.pending['https://i0.hdslb.com/slow.jpg']!.complete(
          const <Color>[
            Color(0xFF991111),
            Color(0xFF771111),
            Color(0xFF551111),
            Color(0xFF220808),
          ],
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(state.activePalette, staticPalette);
        expect(state.isAnimating, isFalse);
        expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      },
    );

    testWidgets('falls back cleanly when extractor throws', (
      WidgetTester tester,
    ) async {
      final extractor = _RecordingCoverPaletteExtractor(
        loader: (_) async => null,
      );
      extractor.errors['https://i0.hdslb.com/fail.jpg'] = StateError('boom');

      final queueController = StreamController<QueueSnapshot>.broadcast();
      addTearDown(queueController.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPreferencesProvider.overrideWith(
              () => _MutablePrefsNotifier(_prefs(motionMode: 'immersive')),
            ),
            queueSnapshotProvider.overrideWith((_) => queueController.stream),
          ],
          child: MaterialApp(
            theme: BiliBeatsTheme.dark(),
            home: Scaffold(
              body: AmbientGlassCanvas(paletteExtractor: extractor),
            ),
          ),
        ),
      );
      await tester.pump();

      final state = tester.state<AmbientGlassCanvasState>(
        find.byType(AmbientGlassCanvas),
      );
      final staticPalette = List<Color>.of(state.activePalette);

      queueController.add(
        _snapshotWithCover('https://i0.hdslb.com/fail.jpg', bvid: 'BVF'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      expect(state.activePalette, staticPalette);
      expect(state.isAnimating, isFalse);
    });

    testWidgets(
      'waits for pending appPreferencesProvider before calling CoverPaletteExtractor',
      (WidgetTester tester) async {
        // Pending -> standard and pending -> reduced must never invoke extractor.
        for (final resolvedMode in <String>['standard', 'reduced']) {
          final prefsCompleter = Completer<AppPreferences>();
          final extractor = _RecordingCoverPaletteExtractor(
            loader: (_) async => null,
          );
          final queueController = StreamController<QueueSnapshot>.broadcast();
          addTearDown(queueController.close);

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey<String>('pending_$resolvedMode'),
              overrides: [
                appPreferencesProvider.overrideWith(
                  () => _PendingPrefsNotifier(prefsCompleter),
                ),
                queueSnapshotProvider.overrideWith(
                  (_) => queueController.stream,
                ),
              ],
              child: MaterialApp(
                theme: BiliBeatsTheme.light(),
                home: Scaffold(
                  body: AmbientGlassCanvas(paletteExtractor: extractor),
                ),
              ),
            ),
          );
          await tester.pump();

          queueController.add(
            _snapshotWithCover(
              'https://i0.hdslb.com/pending-$resolvedMode.jpg',
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(
            extractor.requestedUrls,
            isEmpty,
            reason: 'Must not extract while preferences are still loading',
          );

          prefsCompleter.complete(_prefs(motionMode: resolvedMode));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          final state = tester.state<AmbientGlassCanvasState>(
            find.byType(AmbientGlassCanvas),
          );
          expect(extractor.requestedUrls, isEmpty);
          expect(state.isAnimating, isFalse);
          expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
        }

        // Pending -> immersive skips extraction while loading, then starts on resolution.
        final immersiveCompleter = Completer<AppPreferences>();
        final extractor = _RecordingCoverPaletteExtractor(
          loader: (_) async => null,
        );
        const coverUrl = 'https://i0.hdslb.com/deferred-immersive.jpg';
        extractor.results[coverUrl] = const <Color>[
          Color(0xFF882233),
          Color(0xFF553366),
          Color(0xFF224466),
          Color(0xFF111822),
        ];
        final queueController = StreamController<QueueSnapshot>.broadcast();
        addTearDown(queueController.close);

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('pending_immersive'),
            overrides: [
              appPreferencesProvider.overrideWith(
                () => _PendingPrefsNotifier(immersiveCompleter),
              ),
              queueSnapshotProvider.overrideWith((_) => queueController.stream),
            ],
            child: MaterialApp(
              theme: BiliBeatsTheme.light(),
              home: Scaffold(
                body: AmbientGlassCanvas(paletteExtractor: extractor),
              ),
            ),
          ),
        );
        await tester.pump();

        queueController.add(_snapshotWithCover(coverUrl, bvid: 'BVD'));
        await tester.pump();
        expect(extractor.requestedUrls, isEmpty);

        immersiveCompleter.complete(_prefs(motionMode: 'immersive'));
        await tester.pump();
        await tester.pump();

        expect(extractor.requestedUrls, <String?>[coverUrl]);
        final state = tester.state<AmbientGlassCanvasState>(
          find.byType(AmbientGlassCanvas),
        );
        expect(state.isAnimating, isTrue);

        await tester.pump(const Duration(milliseconds: 450));
        expect(state.isAnimating, isFalse);
        await tester.pump(const Duration(milliseconds: 16));
        expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      },
    );
  });

  group('BiliBeatsShellInsets', () {
    testWidgets(
      'returns EdgeInsets.zero when absent and provided insets when present',
      (WidgetTester tester) async {
        EdgeInsets? readInsets;

        Widget probe() => Builder(
          builder: (context) {
            readInsets = BiliBeatsShellInsets.of(context);
            return const SizedBox.shrink();
          },
        );

        await tester.pumpWidget(
          Directionality(textDirection: TextDirection.ltr, child: probe()),
        );
        expect(readInsets, EdgeInsets.zero);

        const expected = EdgeInsets.only(top: 68, bottom: 100);
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: BiliBeatsShellInsets(insets: expected, child: probe()),
          ),
        );
        expect(readInsets, expected);
      },
    );

    testWidgets('updateShouldNotify triggers rebuild only when insets change', (
      WidgetTester tester,
    ) async {
      var builds = 0;

      final child = Builder(
        builder: (context) {
          BiliBeatsShellInsets.of(context);
          builds++;
          return const SizedBox.shrink();
        },
      );

      await tester.pumpWidget(
        BiliBeatsShellInsets(
          insets: const EdgeInsets.only(top: 68, bottom: 100),
          child: child,
        ),
      );
      expect(builds, 1);

      await tester.pumpWidget(
        BiliBeatsShellInsets(
          insets: const EdgeInsets.only(top: 68, bottom: 100),
          child: child,
        ),
      );
      expect(builds, 1);

      await tester.pumpWidget(
        BiliBeatsShellInsets(
          insets: const EdgeInsets.only(top: 72, bottom: 100),
          child: child,
        ),
      );
      expect(builds, 2);
    });
  });
}
