import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bridge/api.dart';
import '../../core/bridge/app_providers.dart';
import '../../core/design_system/tokens.dart';
import '../shaders/cover_palette.dart';

/// Whisper-quiet full-window ambient backdrop behind `BiliBeatsShell` so
/// floating Liquid Glass chrome always has soft depth.
///
/// - In `immersive` mode, extracts a 4-color cover palette via
///   [CoverPaletteExtractor] and crossfades over `420ms` only when the active
///   track palette or theme changes, stopping cleanly at `1.0` with zero idle
///   animation ticks.
/// - In `standard` and `reduced` modes, skips [CoverPaletteExtractor]
///   completely and renders a static theme-accent wash with zero ticks.
class AmbientGlassCanvas extends ConsumerStatefulWidget {
  const AmbientGlassCanvas({super.key, this.paletteExtractor});

  final CoverPaletteExtractor? paletteExtractor;

  @override
  ConsumerState<AmbientGlassCanvas> createState() => AmbientGlassCanvasState();
}

@visibleForTesting
class AmbientGlassCanvasState extends ConsumerState<AmbientGlassCanvas>
    with SingleTickerProviderStateMixin {
  static const Duration _crossfadeDuration = Duration(milliseconds: 420);
  static const List<double> _lightBloomAlphas = <double>[
    0.07,
    0.055,
    0.05,
    0.055,
  ];
  static const List<double> _darkBloomAlphas = <double>[0.16, 0.13, 0.11, 0.12];

  late final AnimationController _controller;
  bool _initialized = false;
  int _requestGen = 0;
  String? _lastCoverUrl;
  List<Color>? _extractedPalette;

  Brightness _brightness = Brightness.light;
  BiliBeatsTokens _tokens = BiliBeatsTokens.light;
  String _motionMode = 'standard';
  bool _systemReducesMotion = false;
  String? _rawCoverUrl;

  Color _fromBase = BiliBeatsTokens.light.bgCanvas;
  Color _toBase = BiliBeatsTokens.light.bgCanvas;
  List<Color> _fromPalette = const <Color>[];
  List<Color> _toPalette = const <Color>[];

  @visibleForTesting
  bool get isAnimating => _controller.isAnimating;

  @visibleForTesting
  List<Color> get activePalette => List<Color>.unmodifiable(_toPalette);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _crossfadeDuration,
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = Theme.of(context);
    final tokens = BiliBeatsTokens.of(context);
    final nextBrightness = theme.brightness;
    final themeChanged =
        !_initialized ||
        nextBrightness != _brightness ||
        tokens.accent != _tokens.accent ||
        tokens.bgCanvas != _tokens.bgCanvas;
    _brightness = nextBrightness;
    _tokens = tokens;
    final nextReducesMotion = MediaQuery.disableAnimationsOf(context);
    final motionChanged = nextReducesMotion != _systemReducesMotion;
    _systemReducesMotion = nextReducesMotion;

    if (!_initialized) {
      _initialized = true;
      _rawCoverUrl = _readCurrentCoverUrl();
      _motionMode = _readMotionMode();
      final base = _tokens.bgCanvas;
      final target = _resolveTargetPalette();
      _fromBase = base;
      _toBase = base;
      _fromPalette = target;
      _toPalette = target;
      _controller.value = 1.0;
      _syncCoverPalette(_rawCoverUrl, _motionMode);
      return;
    }

    if (themeChanged || motionChanged) {
      _applyTarget(animate: _motionMode == 'immersive' && !motionChanged);
    }
  }

  @override
  void didUpdateWidget(covariant AmbientGlassCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paletteExtractor != widget.paletteExtractor) {
      _lastCoverUrl = null;
      _syncCoverPalette(_rawCoverUrl, _motionMode);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _selectCoverUrl(AsyncValue<QueueSnapshot> async) {
    final snapshot = async.value;
    if (snapshot == null) {
      return null;
    }
    final idx = snapshot.currentIndex?.toInt();
    if (idx == null || idx < 0 || idx >= snapshot.items.length) {
      return null;
    }
    return snapshot.items[idx].coverUrl;
  }

  String? _readCurrentCoverUrl() {
    return _selectCoverUrl(ref.read(queueSnapshotProvider));
  }

  String _readMotionMode() {
    return (ref.read(appPreferencesProvider).value?.motionMode ?? 'standard')
        .trim()
        .toLowerCase();
  }

  static List<Color> _themeWashPalette(
    BiliBeatsTokens tokens, {
    required bool isDark,
  }) {
    final accent = HSLColor.fromColor(tokens.accent);
    final raw = <Color>[
      accent.withSaturation(0.18).toColor(),
      accent.withHue((accent.hue + 15) % 360).withSaturation(0.14).toColor(),
      accent.withHue((accent.hue + 338) % 360).withSaturation(0.12).toColor(),
      accent.withSaturation(0.08).toColor(),
    ];
    return _tintPalette(raw, isDark: isDark);
  }

  static List<Color> _tintPalette(
    List<Color> rawColors, {
    required bool isDark,
  }) {
    final alphas = isDark ? _darkBloomAlphas : _lightBloomAlphas;
    final colors = rawColors.isEmpty
        ? const <Color>[Color(0xFF8E8E93)]
        : rawColors;
    return List<Color>.generate(4, (index) {
      final source = colors[index % colors.length];
      final hsl = HSLColor.fromColor(source);
      final isChromatic = hsl.saturation >= 0.08;
      final Color tinted;
      if (isDark) {
        final sat = isChromatic
            ? hsl.saturation.clamp(0.12, 0.40)
            : hsl.saturation.clamp(0.0, 0.10);
        final light = isChromatic
            ? hsl.lightness.clamp(0.28, 0.44)
            : hsl.lightness.clamp(0.18, 0.28);
        tinted = HSLColor.fromAHSL(1.0, hsl.hue, sat, light).toColor();
      } else {
        final sat = isChromatic
            ? hsl.saturation.clamp(0.12, 0.36)
            : hsl.saturation.clamp(0.0, 0.08);
        final light = isChromatic
            ? hsl.lightness.clamp(0.62, 0.78)
            : hsl.lightness.clamp(0.70, 0.84);
        tinted = HSLColor.fromAHSL(1.0, hsl.hue, sat, light).toColor();
      }
      return tinted.withValues(alpha: alphas[index]);
    }, growable: false);
  }

  List<Color> _resolveTargetPalette() {
    final isDark = _brightness == Brightness.dark;
    if (_motionMode == 'immersive' && _extractedPalette != null) {
      return _tintPalette(_extractedPalette!, isDark: isDark);
    }
    return _themeWashPalette(_tokens, isDark: isDark);
  }

  bool _palettesEqual(List<Color> a, List<Color> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  List<Color> _currentInterpolatedPalette() {
    final t = Curves.easeOutCubic.transform(_controller.value.clamp(0.0, 1.0));
    if (_fromPalette.length != 4 || _toPalette.length != 4) {
      return _toPalette;
    }
    return List<Color>.generate(
      4,
      (i) => Color.lerp(_fromPalette[i], _toPalette[i], t) ?? _toPalette[i],
      growable: false,
    );
  }

  void _applyTarget({required bool animate}) {
    final nextBase = _tokens.bgCanvas;
    final nextPalette = _resolveTargetPalette();
    final unchanged =
        nextBase == _toBase && _palettesEqual(nextPalette, _toPalette);
    if (unchanged && (!animate || _controller.isCompleted)) {
      if (!animate && _controller.isAnimating) {
        _controller.stop(canceled: false);
        _controller.value = 1.0;
      }
      return;
    }

    if (animate && !_systemReducesMotion) {
      final t = Curves.easeOutCubic.transform(
        _controller.value.clamp(0.0, 1.0),
      );
      _fromBase = Color.lerp(_fromBase, _toBase, t) ?? _toBase;
      _fromPalette = _currentInterpolatedPalette();
      _toBase = nextBase;
      _toPalette = nextPalette;
      unawaited(_controller.forward(from: 0.0));
    } else {
      _controller.stop(canceled: false);
      _fromBase = nextBase;
      _toBase = nextBase;
      _fromPalette = nextPalette;
      _toPalette = nextPalette;
      _controller.value = 1.0;
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _syncCoverPalette(String? rawCoverUrl, String motionMode) {
    final normalized = CoverPaletteExtractor.normalizeUrl(rawCoverUrl);
    if (motionMode != 'immersive' || normalized == null) {
      _requestGen++;
      _lastCoverUrl = null;
      _extractedPalette = null;
      _applyTarget(animate: motionMode == 'immersive');
      return;
    }
    if (normalized == _lastCoverUrl) {
      return;
    }

    _lastCoverUrl = normalized;
    final gen = ++_requestGen;
    final CoverPaletteExtractor extractor =
        widget.paletteExtractor ?? ref.read(coverPaletteExtractorProvider);
    unawaited(
      extractor
          .extract(normalized)
          .then(
            (palette) {
              if (!mounted ||
                  gen != _requestGen ||
                  _motionMode != 'immersive') {
                return;
              }
              _extractedPalette = palette;
              _applyTarget(animate: true);
            },
            onError: (Object _) {
              if (!mounted || gen != _requestGen) {
                return;
              }
              _extractedPalette = null;
              _applyTarget(animate: _motionMode == 'immersive');
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(queueSnapshotProvider.select(_selectCoverUrl), (
      _,
      nextCoverUrl,
    ) {
      _rawCoverUrl = nextCoverUrl;
      _syncCoverPalette(_rawCoverUrl, _motionMode);
    });

    ref.listen<String>(
      appPreferencesProvider.select(
        (async) => (async.value?.motionMode ?? 'standard').trim().toLowerCase(),
      ),
      (_, nextMode) {
        if (nextMode == _motionMode) {
          return;
        }
        _motionMode = nextMode;
        _syncCoverPalette(_rawCoverUrl, _motionMode);
      },
    );

    return RepaintBoundary(
      child: CustomPaint(
        painter: _AmbientGlassCanvasPainter(
          fromBase: _fromBase,
          toBase: _toBase,
          fromPalette: _fromPalette,
          toPalette: _toPalette,
          progress: _controller,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _AmbientGlassCanvasPainter extends CustomPainter {
  _AmbientGlassCanvasPainter({
    required this.fromBase,
    required this.toBase,
    required this.fromPalette,
    required this.toPalette,
    required this.progress,
  }) : super(repaint: progress);

  static const List<Alignment> _bloomCenters = <Alignment>[
    Alignment(-0.78, -0.72),
    Alignment(0.82, -0.56),
    Alignment(0.68, 0.80),
    Alignment(-0.62, 0.84),
  ];

  static const List<double> _bloomRadiusFactors = <double>[
    0.78,
    0.68,
    0.72,
    0.66,
  ];

  final Color fromBase;
  final Color toBase;
  final List<Color> fromPalette;
  final List<Color> toPalette;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final t = Curves.easeOutCubic.transform(progress.value.clamp(0.0, 1.0));
    final rect = Offset.zero & size;
    final base = Color.lerp(fromBase, toBase, t) ?? toBase;
    canvas.drawRect(rect, Paint()..color = base);

    final maxDim = math.max(size.width, size.height);
    for (var i = 0; i < 4; i++) {
      final fromColor = i < fromPalette.length ? fromPalette[i] : toPalette[i];
      final toColor = i < toPalette.length ? toPalette[i] : fromColor;
      final bloom = Color.lerp(fromColor, toColor, t) ?? toColor;
      final center = _bloomCenters[i].alongSize(size);
      final radius = maxDim * _bloomRadiusFactors[i];
      final bloomPaint = Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            bloom,
            bloom.withValues(alpha: bloom.a * 0.35),
            bloom.withValues(alpha: 0.0),
          ],
          stops: const <double>[0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawRect(rect, bloomPaint);
    }
  }

  static bool _listsEqual(List<Color> a, List<Color> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  bool shouldRepaint(covariant _AmbientGlassCanvasPainter oldDelegate) {
    return !identical(oldDelegate.progress, progress) ||
        oldDelegate.fromBase != fromBase ||
        oldDelegate.toBase != toBase ||
        !_listsEqual(oldDelegate.fromPalette, fromPalette) ||
        !_listsEqual(oldDelegate.toPalette, toPalette);
  }
}
