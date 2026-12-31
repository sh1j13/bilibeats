import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FragmentProgram;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bridge/api.dart';
import '../../core/bridge/app_providers.dart';
import '../../core/bridge/bridge_session.dart';
import '../../core/design_system/tokens.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../shared/shaders/cover_palette.dart';
import '../../shared/shaders/fluid_glow_background.dart';
import '../../shared/utils/local_toast.dart';
import '../../shared/utils/lyrics_clock.dart';
import '../../shared/widgets/artwork_image.dart';
import '../../shared/widgets/liquid_glass_surface.dart';

/// Returns the active lyric line index for [positionMs] adjusted by [offsetMs],
/// matching `bilibeats_core::lyrics::active_lyric_index`.
int? activeLyricIndex(List<LyricLine> lines, int positionMs, int offsetMs) {
  if (lines.isEmpty) {
    return null;
  }
  final effectivePos = math.max(0, positionMs + offsetMs);
  for (var i = lines.length - 1; i >= 0; i--) {
    if (lines[i].timeMs.toInt() <= effectivePos) {
      return i;
    }
  }
  return null;
}

/// Full-screen Apple Music–style Now Playing lyrics overlay driven by a local
/// [Ticker] and [LyricsClock] interpolating Rust [PlaybackClockAnchor] updates.
///
/// Supports three-tier karaoke rendering:
/// 1. Word-by-word YRC sweep when `line.words.isNotEmpty` in `immersive` or
///    `standard` motion mode (scoped to the active line via [ValueNotifier]).
/// 2. Crisp line-level highlight in `reduced` motion mode without sweep shaders.
/// 3. Line-level LRC highlight with click-any-line seek when `line.words` is empty.
///
/// In `immersive` mode, [CoverPaletteExtractor] derives a legible dark ambient
/// 4-color palette from the active track's artwork and crossfades it into
/// [FluidGlowBackground]. Closing or unmounting disposes all tickers cleanly.
class LyricsOverlay extends ConsumerStatefulWidget {
  const LyricsOverlay({
    super.key,
    required this.onClose,
    this.glowProgramOverride,
    this.glowProgramLoader,
    this.paletteExtractor,
    this.bottomSafeInset = 0.0,
    @visibleForTesting this.elapsedNowOverride,
  });

  static const int offsetStepMs = 200;
  static const int minOffsetMs = -10000;
  static const int maxOffsetMs = 10000;

  static const closeButtonKey = ValueKey<String>('lyrics_overlay_close');
  static const translationToggleKey = ValueKey<String>(
    'lyrics_overlay_translation_toggle',
  );
  static const likeButtonKey = ValueKey<String>('lyrics_overlay_like');
  static const prevButtonKey = ValueKey<String>('lyrics_overlay_prev');
  static const playPauseButtonKey = ValueKey<String>(
    'lyrics_overlay_play_pause',
  );
  static const nextButtonKey = ValueKey<String>('lyrics_overlay_next');
  static const emptyStateKey = ValueKey<String>('lyrics_overlay_empty_state');
  static const offsetBarKey = ValueKey<String>('lyrics_overlay_offset_bar');
  static const offsetDecreaseKey = ValueKey<String>(
    'lyrics_overlay_offset_decrease',
  );
  static const offsetValueKey = ValueKey<String>('lyrics_overlay_offset_value');
  static const offsetIncreaseKey = ValueKey<String>(
    'lyrics_overlay_offset_increase',
  );

  static Key lineKey(int index) => ValueKey<String>('lyrics_line_$index');
  static Key translationTextKey(int index) =>
      ValueKey<String>('lyrics_translation_$index');
  static Key karaokeWordKey(int lineIndex, int wordIndex) =>
      ValueKey<String>('lyrics_word_${lineIndex}_$wordIndex');

  final VoidCallback onClose;
  final FragmentProgram? glowProgramOverride;
  final Future<FragmentProgram> Function()? glowProgramLoader;
  final CoverPaletteExtractor? paletteExtractor;

  /// Bottom clearance reserved for floating shell chrome (e.g. `PlayerBar`)
  /// when mounted inside `BiliBeatsShell`. Defaults to `0.0` standalone.
  final double bottomSafeInset;

  /// Optional monotonic elapsed-time source used for deterministic lifecycle
  /// catch-up tests.
  final Duration Function()? elapsedNowOverride;

  @override
  ConsumerState<LyricsOverlay> createState() => _LyricsOverlayState();
}

class _LyricsOverlayState extends ConsumerState<LyricsOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _clock = LyricsClock();

  final _scrollController = ScrollController();
  final _stopwatch = Stopwatch()..start();
  final _effectiveMsNotifier = ValueNotifier<int>(0);
  late final Ticker _ticker;

  PlaybackClockAnchor _anchor = PlaybackClockAnchor(
    positionMs: BigInt.zero,
    durationMs: null,
    monotonicAnchorMs: BigInt.zero,
    isPlaying: false,
    playbackRate: 1.0,
  );
  Duration _lastTickerElapsed = Duration.zero;
  Duration _anchorTickerElapsed = Duration.zero;
  Duration? _hiddenAt;
  int _accumulatedHiddenMs = 0;

  LyricsDocument? _lyrics;
  List<GlobalKey> _lineKeys = const [];
  int? _activeLineIndex;
  String? _activeTrackKey;
  bool _showTranslations = true;
  bool _scrollScheduled = false;
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;

  int? _localOffsetMs;
  String? _localOffsetTrackKey;
  bool _offsetUpdating = false;
  int _offsetRequestGen = 0;

  List<Color>? _coverPalette;
  String? _paletteCoverUrl;
  int _paletteRequestGen = 0;

  bool get _isVisible => _lifecycleState == AppLifecycleState.resumed;

  String _motionMode() {
    return (ref.read(appPreferencesProvider).value?.motionMode ?? 'immersive')
        .trim()
        .toLowerCase();
  }

  bool _isReducedMotion() =>
      MediaQuery.disableAnimationsOf(context) || _motionMode() == 'reduced';

  bool get _shouldTick {
    final states = ref.read(engineStatesProvider).value;
    final stateAllowsTick =
        states == null || states.playback == PlaybackState.playing;
    final hasLines = _lyrics?.lines.isNotEmpty ?? false;
    return _isVisible && _anchor.isPlaying && stateAllowsTick && hasLines;
  }

  int _effectiveOffsetMs(LyricsDocument? doc) {
    if (_localOffsetMs != null && _localOffsetTrackKey == _activeTrackKey) {
      return _localOffsetMs!;
    }
    return doc?.offsetMs.toInt() ?? 0;
  }

  @override
  void initState() {
    super.initState();
    _lifecycleState =
        WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);

    _ticker = createTicker(_onTick);

    final initialQueue = ref.read(queueSnapshotProvider).value;
    _activeTrackKey = _trackKeyFor(initialQueue);
    _syncLyricsDocument(ref.read(currentLyricsProvider).value, notify: false);
    final initialAnchor = ref.read(clockAnchorProvider).value;
    if (initialAnchor != null) {
      _applyAnchor(initialAnchor, notify: false);
    } else {
      _recomputeActiveLine(notify: false, scrollOnChange: false);
    }
    _syncCoverPalette(_activeTrack(initialQueue)?.coverUrl, _motionMode());
  }

  @override
  void dispose() {
    _paletteRequestGen++;
    _offsetRequestGen++;
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _effectiveMsNotifier.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Duration _now() => widget.elapsedNowOverride?.call() ?? _stopwatch.elapsed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final wasVisible = _isVisible;
    _lifecycleState = state;
    final nowVisible = _isVisible;

    if (wasVisible && !nowVisible && _anchor.isPlaying) {
      final deltaMs =
          (_lastTickerElapsed - _anchorTickerElapsed).inMilliseconds;
      _accumulatedHiddenMs += deltaMs < 0 ? 0 : deltaMs;
      _hiddenAt = _now();
      _stopTicker();
      return;
    }

    if (!wasVisible && nowVisible) {
      final hiddenAt = _hiddenAt;
      _hiddenAt = null;
      if (hiddenAt != null && _anchor.isPlaying) {
        final hiddenDeltaMs = (_now() - hiddenAt).inMilliseconds;
        _accumulatedHiddenMs += hiddenDeltaMs < 0 ? 0 : hiddenDeltaMs;
      }
      _syncTicker();
      _recomputeActiveLine(notify: true, scrollOnChange: true);
    }
  }

  void _stopTicker() {
    if (_ticker.isActive) {
      _ticker.stop();
    }
    _lastTickerElapsed = Duration.zero;
    _anchorTickerElapsed = Duration.zero;
  }

  void _syncTicker() {
    if (_shouldTick) {
      if (!_ticker.isActive) {
        _lastTickerElapsed = Duration.zero;
        _anchorTickerElapsed = Duration.zero;
        unawaited(_ticker.start());
      }
    } else {
      _stopTicker();
    }
  }

  int _interpolatedMs(Duration tickerElapsed) {
    final deltaMs = (tickerElapsed - _anchorTickerElapsed).inMilliseconds;
    final elapsedSinceAnchorMs =
        _accumulatedHiddenMs + (deltaMs < 0 ? 0 : deltaMs);
    final nowMonotonicMs =
        _anchor.monotonicAnchorMs.toInt() + elapsedSinceAnchorMs;
    return _clock.interpolatedPositionMs(_anchor, nowMonotonicMs);
  }

  void _onTick(Duration elapsed) {
    if (!mounted) {
      return;
    }
    _lastTickerElapsed = elapsed;
    final nextPos = _interpolatedMs(elapsed);
    final doc = _lyrics;
    final nextEffective = math.max(0, nextPos + _effectiveOffsetMs(doc));
    final nextIndex = _computeActiveIndex(nextPos);
    if (nextIndex != _activeLineIndex) {
      _effectiveMsNotifier.value = nextEffective;
      setState(() => _activeLineIndex = nextIndex);
      _scheduleScrollToActive(nextIndex);
      return;
    }

    final activeLine =
        (doc != null &&
            nextIndex != null &&
            nextIndex >= 0 &&
            nextIndex < doc.lines.length)
        ? doc.lines[nextIndex]
        : null;
    if (activeLine != null &&
        activeLine.words.isNotEmpty &&
        !_isReducedMotion()) {
      _effectiveMsNotifier.value = nextEffective;
    }
  }

  int? _computeActiveIndex(int positionMs) {
    final doc = _lyrics;
    if (doc == null || doc.lines.isEmpty) {
      return null;
    }
    return activeLyricIndex(doc.lines, positionMs, _effectiveOffsetMs(doc));
  }

  void _recomputeActiveLine({
    required bool notify,
    required bool scrollOnChange,
    bool forceScroll = false,
  }) {
    final nextPos = _interpolatedMs(_lastTickerElapsed);
    final nextEffective = math.max(0, nextPos + _effectiveOffsetMs(_lyrics));
    _effectiveMsNotifier.value = nextEffective;
    final nextIndex = _computeActiveIndex(nextPos);
    final changed = nextIndex != _activeLineIndex;
    if (!changed && !forceScroll) {
      return;
    }
    if (notify && mounted) {
      setState(() => _activeLineIndex = nextIndex);
    } else {
      _activeLineIndex = nextIndex;
    }
    if (scrollOnChange || forceScroll) {
      _scheduleScrollToActive(nextIndex);
    }
  }

  void _applyAnchor(PlaybackClockAnchor anchor, {bool notify = true}) {
    _anchor = anchor;
    _hiddenAt = (!_isVisible && anchor.isPlaying) ? _now() : null;
    _accumulatedHiddenMs = 0;
    _anchorTickerElapsed = _lastTickerElapsed;
    _syncTicker();
    _recomputeActiveLine(notify: notify, scrollOnChange: true);
  }

  void _syncLyricsDocument(LyricsDocument? doc, {bool notify = true}) {
    final prevDoc = _lyrics;
    if (prevDoc == doc) {
      return;
    }
    _lyrics = doc;
    if (!_offsetUpdating && _localOffsetMs != null) {
      _localOffsetMs = null;
      _localOffsetTrackKey = null;
    }
    final linesChanged =
        prevDoc == null ||
        doc == null ||
        prevDoc.lines.length != doc.lines.length ||
        !identical(prevDoc.lines, doc.lines);
    if (linesChanged) {
      _lineKeys = doc == null
          ? const []
          : List<GlobalKey>.generate(
              doc.lines.length,
              (_) => GlobalKey(),
              growable: false,
            );
    }
    _syncTicker();
    _recomputeActiveLine(
      notify: notify,
      scrollOnChange: true,
      forceScroll: linesChanged,
    );
  }

  void _syncCoverPalette(String? rawCoverUrl, String motionMode) {
    final normalized = CoverPaletteExtractor.normalizeUrl(rawCoverUrl);
    if (motionMode != 'immersive' || normalized == null) {
      _paletteRequestGen++;
      _paletteCoverUrl = null;
      if (_coverPalette != null) {
        if (mounted) {
          setState(() => _coverPalette = null);
        } else {
          _coverPalette = null;
        }
      }
      return;
    }
    if (normalized == _paletteCoverUrl) {
      return;
    }

    _paletteCoverUrl = normalized;
    final gen = ++_paletteRequestGen;
    final CoverPaletteExtractor extractor =
        widget.paletteExtractor ?? ref.read(coverPaletteExtractorProvider);
    unawaited(
      extractor
          .extract(normalized)
          .then(
            (palette) {
              if (!mounted || gen != _paletteRequestGen) {
                return;
              }
              setState(() => _coverPalette = palette);
            },
            onError: (Object _) {
              if (!mounted || gen != _paletteRequestGen) {
                return;
              }
              setState(() => _coverPalette = null);
            },
          ),
    );
  }

  void _scheduleScrollToActive(int? index) {
    if (index == null ||
        index < 0 ||
        index >= _lineKeys.length ||
        _scrollScheduled) {
      return;
    }
    _scrollScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollScheduled = false;
      if (!mounted || !_scrollController.hasClients) {
        return;
      }
      final currentIndex = _activeLineIndex;
      if (currentIndex == null || currentIndex >= _lineKeys.length) {
        return;
      }
      final targetContext = _lineKeys[currentIndex].currentContext;
      if (targetContext == null) {
        return;
      }
      final reducedMotion = _isReducedMotion();
      final tokens = BiliBeatsTokens.of(context);
      unawaited(
        Scrollable.ensureVisible(
          targetContext,
          alignment: 0.35,
          duration: reducedMotion ? Duration.zero : tokens.motionSlow,
          curve: tokens.curveStandard,
        ),
      );
    });
  }

  Track? _activeTrack(QueueSnapshot? queue) {
    if (queue == null) {
      return null;
    }
    final idx = queue.currentIndex?.toInt();
    if (idx == null || idx < 0 || idx >= queue.items.length) {
      return null;
    }
    return queue.items[idx];
  }

  String? _trackKeyFor(QueueSnapshot? queue) {
    final track = _activeTrack(queue);
    return track == null ? null : trackIdKey(track.id);
  }

  void _reportError(Object error) {
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    ref
        .read(localToastProvider.notifier)
        .showError(formatCommandError(l10n, error));
  }

  Future<void> _invoke(Future<void> Function(BridgeSession s) action) async {
    try {
      await action(ref.read(bridgeSessionProvider));
    } on Object catch (error) {
      _reportError(error);
    }
  }

  Future<void> _setOffset(int targetOffsetMs) async {
    if (_offsetUpdating) {
      return;
    }
    final track = _activeTrack(ref.read(queueSnapshotProvider).value);
    final doc = _lyrics;
    if (track == null || doc == null) {
      return;
    }
    final currentOffset = _effectiveOffsetMs(doc);
    final nextOffset = targetOffsetMs.clamp(
      LyricsOverlay.minOffsetMs,
      LyricsOverlay.maxOffsetMs,
    );
    if (nextOffset == currentOffset) {
      return;
    }

    final targetTrackKey = trackIdKey(track.id);
    final previousOffsetMs = _localOffsetMs;
    final previousOffsetTrackKey = _localOffsetTrackKey;
    final gen = ++_offsetRequestGen;
    _offsetUpdating = true;
    setState(() {
      _localOffsetMs = nextOffset;
      _localOffsetTrackKey = targetTrackKey;
    });
    _recomputeActiveLine(notify: true, scrollOnChange: true);

    try {
      final saved = await ref
          .read(bridgeSessionProvider)
          .setLyricOffset(track.id.bvid, track.id.cid, nextOffset);
      if (!mounted ||
          gen != _offsetRequestGen ||
          _activeTrackKey != targetTrackKey) {
        return;
      }
      setState(() {
        _localOffsetMs = saved;
        _localOffsetTrackKey = targetTrackKey;
        final latest = _lyrics;
        if (latest != null && latest.offsetMs.toInt() != saved) {
          _lyrics = LyricsDocument(
            source: latest.source,
            lines: latest.lines,
            offsetMs: saved,
          );
        }
      });
      _recomputeActiveLine(notify: true, scrollOnChange: true);
    } on Object catch (error) {
      if (!mounted ||
          gen != _offsetRequestGen ||
          _activeTrackKey != targetTrackKey) {
        return;
      }
      setState(() {
        _localOffsetMs = previousOffsetMs;
        _localOffsetTrackKey = previousOffsetTrackKey;
      });
      _recomputeActiveLine(notify: true, scrollOnChange: true);
      _reportError(error);
    } finally {
      if (gen == _offsetRequestGen) {
        _offsetUpdating = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<PlaybackClockAnchor>>(clockAnchorProvider, (_, next) {
      final anchor = next.value;
      if (anchor != null) {
        _applyAnchor(anchor);
      }
    });
    ref.listen<AsyncValue<EngineStates>>(engineStatesProvider, (_, _) {
      _syncTicker();
    });
    ref.listen<AsyncValue<LyricsDocument?>>(currentLyricsProvider, (_, next) {
      if (next.hasValue) {
        _syncLyricsDocument(next.value);
      }
    });
    ref.listen<AsyncValue<QueueSnapshot>>(queueSnapshotProvider, (_, next) {
      if (!next.hasValue) {
        return;
      }
      final nextTrackKey = _trackKeyFor(next.value);
      if (nextTrackKey != _activeTrackKey) {
        _activeTrackKey = nextTrackKey;
        _offsetRequestGen++;
        _offsetUpdating = false;
        _localOffsetMs = null;
        _localOffsetTrackKey = null;
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
        _recomputeActiveLine(
          notify: true,
          scrollOnChange: true,
          forceScroll: true,
        );
      }
      _syncCoverPalette(_activeTrack(next.value)?.coverUrl, _motionMode());
    });
    ref.listen<AsyncValue<AppPreferences>>(appPreferencesProvider, (_, next) {
      if (!next.hasValue) {
        return;
      }
      final mode = (next.value?.motionMode ?? 'immersive').trim().toLowerCase();
      _syncCoverPalette(
        _activeTrack(ref.read(queueSnapshotProvider).value)?.coverUrl,
        mode,
      );
      _syncTicker();
    });

    final themeTokens = BiliBeatsTokens.of(context);
    const overlayTokens = BiliBeatsTokens.dark;
    final l10n = AppLocalizations.of(context);

    final queue = ref.watch(queueSnapshotProvider).value;
    final states = ref.watch(engineStatesProvider).value;
    final likedIds = ref.watch(likedIdsProvider);
    final prefs = ref.watch(appPreferencesProvider).value;
    final lyricsAsync = ref.watch(currentLyricsProvider);
    final lyrics = lyricsAsync.hasValue ? lyricsAsync.value : _lyrics;

    final track = _activeTrack(queue);
    final isLiked = track != null && likedIds.contains(trackIdKey(track.id));
    final playbackState = states?.playback ?? PlaybackState.idle;
    final isBusy =
        playbackState == PlaybackState.loading ||
        playbackState == PlaybackState.buffering;
    final effectiveIsPlaying = states != null
        ? states.playback == PlaybackState.playing
        : _anchor.isPlaying;

    final motionMode = (prefs?.motionMode ?? 'immersive').trim().toLowerCase();
    final reducedMotion = motionMode == 'reduced';
    final animateBackground = !reducedMotion && effectiveIsPlaying;
    final scrimAlpha = reducedMotion
        ? 0.50
        : (motionMode == 'standard' ? 0.58 : 0.40);

    final defaultPalette = CoverPaletteExtractor.defaultPalette(themeTokens);
    final targetPalette = (motionMode == 'immersive' && _coverPalette != null)
        ? _coverPalette!
        : defaultPalette;

    final lines = lyrics?.lines ?? const <LyricLine>[];
    final hasTranslations = lines.any(
      (line) => line.translation != null && line.translation!.trim().isNotEmpty,
    );
    final sourceLabel = lyrics?.source.trim() ?? '';
    final offsetMs = _effectiveOffsetMs(lyrics);

    return _AnimatedFluidGlowBackground(
      targetPalette: targetPalette,
      animate: animateBackground,
      reducedMotion: reducedMotion,
      duration: overlayTokens.motionSlow,
      curve: overlayTokens.curveStandard,
      programOverride: widget.glowProgramOverride,
      programLoader: widget.glowProgramLoader,
      child: ColoredBox(
        color: overlayTokens.bgCanvas.withValues(alpha: scrimAlpha),
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact =
                  constraints.maxWidth < BiliBeatsLayout.compactBreakpoint;
              final horizontalPadding = isCompact
                  ? overlayTokens.spaceLg
                  : overlayTokens.space2xl;
              final bodyHeight = math.max(
                200.0,
                constraints.maxHeight -
                    BiliBeatsLayout.topBarHeight -
                    widget.bottomSafeInset,
              );
              final artworkSize = math.min(
                340.0,
                math.max(
                  140.0,
                  math.min(constraints.maxWidth * 0.28, bodyHeight * 0.44),
                ),
              );

              return Column(
                children: <Widget>[
                  _OverlayHeader(
                    sourceLabel: sourceLabel,
                    hasTranslations: hasTranslations,
                    showTranslations: _showTranslations,
                    reducedMotion: reducedMotion,
                    tokens: overlayTokens,
                    accentColor: themeTokens.accent,
                    l10n: l10n,
                    horizontalPadding: horizontalPadding,
                    onToggleTranslations: () {
                      setState(() => _showTranslations = !_showTranslations);
                    },
                    onClose: widget.onClose,
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        overlayTokens.spaceSm,
                        horizontalPadding,
                        overlayTokens.spaceLg + widget.bottomSafeInset,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Expanded(
                            flex: isCompact ? 5 : 4,
                            child: _NowPlayingPane(
                              track: track,
                              artworkSize: artworkSize,
                              isLiked: isLiked,
                              isPlaying: effectiveIsPlaying,
                              isBusy: isBusy,
                              showOffsetBar: track != null && lines.isNotEmpty,
                              offsetMs: offsetMs,
                              reducedMotion: reducedMotion,
                              tokens: overlayTokens,
                              accentColor: themeTokens.accent,
                              l10n: l10n,
                              onToggleLike: track == null
                                  ? null
                                  : () {
                                      unawaited(
                                        ref
                                            .read(likedTracksProvider.notifier)
                                            .toggleLike(track)
                                            .then<void>(
                                              (_) {},
                                              onError: _reportError,
                                            ),
                                      );
                                    },
                              onPrev: () =>
                                  unawaited(_invoke((s) => s.prevTrack())),
                              onPlayPause: () =>
                                  unawaited(_invoke((s) => s.togglePause())),
                              onNext: () =>
                                  unawaited(_invoke((s) => s.nextTrack())),
                              onDecreaseOffset: () => unawaited(
                                _setOffset(
                                  offsetMs - LyricsOverlay.offsetStepMs,
                                ),
                              ),
                              onIncreaseOffset: () => unawaited(
                                _setOffset(
                                  offsetMs + LyricsOverlay.offsetStepMs,
                                ),
                              ),
                              onResetOffset: offsetMs == 0
                                  ? null
                                  : () => unawaited(_setOffset(0)),
                            ),
                          ),
                          SizedBox(
                            width: isCompact
                                ? overlayTokens.spaceLg
                                : overlayTokens.space2xl,
                          ),
                          Expanded(
                            flex: 6,
                            child: lines.isEmpty
                                ? _EmptyLyricsPane(
                                    hasTrack: track != null,
                                    isLoading:
                                        lyricsAsync.isLoading &&
                                        track != null &&
                                        lyrics == null,
                                    tokens: overlayTokens,
                                    l10n: l10n,
                                  )
                                : _LyricsLineList(
                                    lines: lines,
                                    lineKeys: _lineKeys,
                                    activeIndex: _activeLineIndex,
                                    effectiveMsListenable: _effectiveMsNotifier,
                                    showTranslations:
                                        hasTranslations && _showTranslations,
                                    reducedMotion: reducedMotion,
                                    scrollController: _scrollController,
                                    tokens: overlayTokens,
                                    isCompact: isCompact,
                                    onTapLine: (line) => unawaited(
                                      _invoke(
                                        (s) => s.seekMs(line.timeMs.toInt()),
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AnimatedFluidGlowBackground extends StatefulWidget {
  const _AnimatedFluidGlowBackground({
    required this.targetPalette,
    required this.animate,
    required this.reducedMotion,
    required this.duration,
    required this.curve,
    this.programOverride,
    this.programLoader,
    required this.child,
  });

  final List<Color> targetPalette;
  final bool animate;
  final bool reducedMotion;
  final Duration duration;
  final Curve curve;
  final FragmentProgram? programOverride;
  final Future<FragmentProgram> Function()? programLoader;
  final Widget child;

  @override
  State<_AnimatedFluidGlowBackground> createState() =>
      _AnimatedFluidGlowBackgroundState();
}

class _AnimatedFluidGlowBackgroundState
    extends State<_AnimatedFluidGlowBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<Color> _fromPalette;
  late List<Color> _toPalette;

  static bool _palettesEqual(List<Color> a, List<Color> b) {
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

  List<Color> _currentPalette() {
    if (widget.reducedMotion || _controller.value >= 1.0) {
      return _toPalette;
    }
    final t = widget.curve.transform(_controller.value);
    return List<Color>.generate(
      _toPalette.length,
      (i) => Color.lerp(_fromPalette[i], _toPalette[i], t) ?? _toPalette[i],
      growable: false,
    );
  }

  @override
  void initState() {
    super.initState();
    _fromPalette = List<Color>.of(widget.targetPalette, growable: false);
    _toPalette = List<Color>.of(widget.targetPalette, growable: false);
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant _AnimatedFluidGlowBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    final paletteChanged = !_palettesEqual(_toPalette, widget.targetPalette);
    if (widget.reducedMotion) {
      if (_controller.isAnimating) {
        _controller.stop(canceled: false);
      }
      _controller.value = 1.0;
      _fromPalette = List<Color>.of(widget.targetPalette, growable: false);
      _toPalette = List<Color>.of(widget.targetPalette, growable: false);
      return;
    }
    if (paletteChanged) {
      _fromPalette = _currentPalette();
      _toPalette = List<Color>.of(widget.targetPalette, growable: false);
      unawaited(_controller.forward(from: 0.0));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        return FluidGlowBackground(
          palette: _currentPalette(),
          animate: widget.animate,
          reducedMotion: widget.reducedMotion,
          programOverride: widget.programOverride,
          programLoader: widget.programLoader,
          child: child,
        );
      },
    );
  }
}

class _OverlayHeader extends StatelessWidget {
  const _OverlayHeader({
    required this.sourceLabel,
    required this.hasTranslations,
    required this.showTranslations,
    required this.reducedMotion,
    required this.tokens,
    required this.accentColor,
    required this.l10n,
    required this.horizontalPadding,
    required this.onToggleTranslations,
    required this.onClose,
  });

  final String sourceLabel;
  final bool hasTranslations;
  final bool showTranslations;
  final bool reducedMotion;
  final BiliBeatsTokens tokens;
  final Color accentColor;
  final AppLocalizations l10n;
  final double horizontalPadding;
  final VoidCallback onToggleTranslations;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final mutedText = tokens.textPrimary.withValues(alpha: 0.65);

    return SizedBox(
      height: BiliBeatsLayout.topBarHeight,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Row(
          children: <Widget>[
            LiquidGlassSurface(
              variant: LiquidGlassVariant.darkOverlay,
              useBackdropGroup: false,
              borderRadius: BiliBeatsRadii.borderPill,
              reducedMotion: reducedMotion,
              child: IconButton(
                key: LyricsOverlay.closeButtonKey,
                tooltip: l10n.lyricsCollapse,
                onPressed: onClose,
                iconSize: 24,
                style: IconButton.styleFrom(
                  foregroundColor: tokens.textPrimary,
                  backgroundColor: Colors.transparent,
                ),
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
              ),
            ),
            SizedBox(width: tokens.spaceMd),
            if (sourceLabel.isNotEmpty)
              Flexible(
                child: Text(
                  l10n.lyricsSourceLabel(sourceLabel),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: mutedText,
                  ),
                ),
              ),
            const Spacer(),
            if (hasTranslations)
              Tooltip(
                message: showTranslations
                    ? l10n.lyricsHideTranslation
                    : l10n.lyricsShowTranslation,
                child: LiquidGlassSurface(
                  variant: LiquidGlassVariant.darkOverlay,
                  useBackdropGroup: false,
                  borderRadius: BiliBeatsRadii.borderPill,
                  reducedMotion: reducedMotion,
                  child: OutlinedButton.icon(
                    key: LyricsOverlay.translationToggleKey,
                    onPressed: onToggleTranslations,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: showTranslations
                          ? tokens.textPrimary
                          : mutedText,
                      backgroundColor: showTranslations
                          ? accentColor.withValues(alpha: 0.24)
                          : Colors.transparent,
                      side: BorderSide(
                        color: showTranslations
                            ? accentColor.withValues(alpha: 0.72)
                            : Colors.transparent,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.spaceMd,
                        vertical: 6,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.translate_rounded, size: 15),
                    label: Text(
                      l10n.lyricsTranslationLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NowPlayingPane extends StatelessWidget {
  const _NowPlayingPane({
    required this.track,
    required this.artworkSize,
    required this.isLiked,
    required this.isPlaying,
    required this.isBusy,
    required this.showOffsetBar,
    required this.offsetMs,
    required this.reducedMotion,
    required this.tokens,
    required this.accentColor,
    required this.l10n,
    required this.onToggleLike,
    required this.onPrev,
    required this.onPlayPause,
    required this.onNext,
    required this.onDecreaseOffset,
    required this.onIncreaseOffset,
    required this.onResetOffset,
  });

  final Track? track;
  final double artworkSize;
  final bool isLiked;
  final bool isPlaying;
  final bool isBusy;
  final bool showOffsetBar;
  final int offsetMs;
  final bool reducedMotion;
  final BiliBeatsTokens tokens;
  final Color accentColor;
  final AppLocalizations l10n;
  final VoidCallback? onToggleLike;
  final VoidCallback onPrev;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final VoidCallback onDecreaseOffset;
  final VoidCallback onIncreaseOffset;
  final VoidCallback? onResetOffset;

  @override
  Widget build(BuildContext context) {
    final active = track;
    final secondaryText = tokens.textPrimary.withValues(alpha: 0.72);

    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: artworkSize + 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(tokens.radiusLg),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: tokens.shadowColor.withValues(alpha: 0.55),
                      blurRadius: 36,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                child: ArtworkImage(
                  url: active?.coverUrl,
                  size: artworkSize,
                  borderRadius: tokens.radiusLg,
                ),
              ),
              SizedBox(height: tokens.spaceLg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          active?.title ?? l10n.playerNoTrack,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            height: 1.2,
                            color: tokens.textPrimary,
                          ),
                        ),
                        SizedBox(height: tokens.spaceXs),
                        Text(
                          active?.artist.name ?? l10n.playerNoArtist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: tokens.spaceSm),
                  IconButton(
                    key: LyricsOverlay.likeButtonKey,
                    tooltip: isLiked ? l10n.playerUnlike : l10n.playerLike,
                    onPressed: onToggleLike,
                    iconSize: 22,
                    style: IconButton.styleFrom(
                      foregroundColor: isLiked
                          ? accentColor
                          : tokens.textPrimary.withValues(alpha: 0.78),
                      backgroundColor: tokens.textPrimary.withValues(
                        alpha: 0.10,
                      ),
                    ),
                    icon: Icon(
                      isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                    ),
                  ),
                ],
              ),
              SizedBox(height: tokens.spaceLg),
              LiquidGlassSurface(
                variant: LiquidGlassVariant.darkOverlay,
                useBackdropGroup: false,
                borderRadius: BiliBeatsRadii.borderPill,
                reducedMotion: reducedMotion,
                padding: EdgeInsets.symmetric(
                  horizontal: tokens.spaceMd,
                  vertical: tokens.spaceXs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    IconButton(
                      key: LyricsOverlay.prevButtonKey,
                      tooltip: l10n.playerPrevious,
                      onPressed: onPrev,
                      iconSize: 28,
                      style: IconButton.styleFrom(
                        foregroundColor: tokens.textPrimary,
                      ),
                      icon: const Icon(Icons.skip_previous_rounded),
                    ),
                    SizedBox(width: tokens.spaceMd),
                    SizedBox(
                      width: 52,
                      height: 52,
                      child: IconButton(
                        key: LyricsOverlay.playPauseButtonKey,
                        tooltip: isPlaying ? l10n.playerPause : l10n.playerPlay,
                        onPressed: onPlayPause,
                        style: IconButton.styleFrom(
                          backgroundColor: tokens.textPrimary,
                          foregroundColor: tokens.bgCanvas,
                          shape: const CircleBorder(),
                        ),
                        icon: isBusy
                            ? SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: tokens.bgCanvas,
                                ),
                              )
                            : Icon(
                                isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 30,
                              ),
                      ),
                    ),
                    SizedBox(width: tokens.spaceMd),
                    IconButton(
                      key: LyricsOverlay.nextButtonKey,
                      tooltip: l10n.playerNext,
                      onPressed: onNext,
                      iconSize: 28,
                      style: IconButton.styleFrom(
                        foregroundColor: tokens.textPrimary,
                      ),
                      icon: const Icon(Icons.skip_next_rounded),
                    ),
                  ],
                ),
              ),
              if (showOffsetBar) ...<Widget>[
                SizedBox(height: tokens.spaceMd),
                _LyricOffsetBar(
                  offsetMs: offsetMs,
                  reducedMotion: reducedMotion,
                  tokens: tokens,
                  accentColor: accentColor,
                  l10n: l10n,
                  onDecrease: onDecreaseOffset,
                  onIncrease: onIncreaseOffset,
                  onReset: onResetOffset,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LyricOffsetBar extends StatelessWidget {
  const _LyricOffsetBar({
    required this.offsetMs,
    required this.reducedMotion,
    required this.tokens,
    required this.accentColor,
    required this.l10n,
    required this.onDecrease,
    required this.onIncrease,
    required this.onReset,
  });

  final int offsetMs;
  final bool reducedMotion;
  final BiliBeatsTokens tokens;
  final Color accentColor;
  final AppLocalizations l10n;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final formattedValue = offsetMs > 0 ? '+$offsetMs' : '$offsetMs';
    final displayText = l10n.lyricsOffsetValue(formattedValue);
    final isNonZero = offsetMs != 0;
    final hairline = tokens.textPrimary.withValues(alpha: 0.18);
    final pillBorder = isNonZero
        ? accentColor.withValues(alpha: 0.60)
        : hairline;
    final pillFill = tokens.bgCanvas.withValues(alpha: 0.60);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: LiquidGlassSurface(
        variant: LiquidGlassVariant.darkOverlay,
        useBackdropGroup: false,
        borderRadius: BorderRadius.circular(tokens.radiusPill),
        reducedMotion: reducedMotion,
        child: DecoratedBox(
          key: LyricsOverlay.offsetBarKey,
          decoration: BoxDecoration(
            color: pillFill,
            borderRadius: BorderRadius.circular(tokens.radiusPill),
            border: Border.all(color: pillBorder, width: 0.9),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Tooltip(
                message: l10n.lyricsOffsetDecreaseTooltip,
                child: InkWell(
                  key: LyricsOverlay.offsetDecreaseKey,
                  onTap: offsetMs <= LyricsOverlay.minOffsetMs
                      ? null
                      : onDecrease,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(tokens.radiusPill),
                  ),
                  hoverColor: tokens.textPrimary.withValues(alpha: 0.12),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.spaceMd,
                      vertical: 6,
                    ),
                    child: Text(
                      l10n.lyricsOffsetDecrease,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: offsetMs <= LyricsOverlay.minOffsetMs
                            ? tokens.textPrimary.withValues(alpha: 0.35)
                            : tokens.textPrimary.withValues(alpha: 0.92),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 16,
                width: 1,
                child: ColoredBox(color: hairline),
              ),
              Tooltip(
                message: isNonZero
                    ? l10n.lyricsOffsetResetTooltip
                    : l10n.lyricsOffsetLabel,
                child: InkWell(
                  key: LyricsOverlay.offsetValueKey,
                  onTap: onReset,
                  hoverColor: isNonZero
                      ? tokens.textPrimary.withValues(alpha: 0.12)
                      : Colors.transparent,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.spaceMd,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (isNonZero) ...<Widget>[
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: accentColor,
                              shape: BoxShape.circle,
                            ),
                            child: const SizedBox(width: 6, height: 6),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          displayText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                            color: isNonZero
                                ? tokens.textPrimary
                                : tokens.textPrimary.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 16,
                width: 1,
                child: ColoredBox(color: hairline),
              ),
              Tooltip(
                message: l10n.lyricsOffsetIncreaseTooltip,
                child: InkWell(
                  key: LyricsOverlay.offsetIncreaseKey,
                  onTap: offsetMs >= LyricsOverlay.maxOffsetMs
                      ? null
                      : onIncrease,
                  borderRadius: BorderRadius.horizontal(
                    right: Radius.circular(tokens.radiusPill),
                  ),
                  hoverColor: tokens.textPrimary.withValues(alpha: 0.12),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.spaceMd,
                      vertical: 6,
                    ),
                    child: Text(
                      l10n.lyricsOffsetIncrease,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: offsetMs >= LyricsOverlay.maxOffsetMs
                            ? tokens.textPrimary.withValues(alpha: 0.35)
                            : tokens.textPrimary.withValues(alpha: 0.92),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyLyricsPane extends StatelessWidget {
  const _EmptyLyricsPane({
    required this.hasTrack,
    required this.isLoading,
    required this.tokens,
    required this.l10n,
  });

  final bool hasTrack;
  final bool isLoading;
  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final secondaryText = tokens.textPrimary.withValues(alpha: 0.70);
    return Center(
      key: LyricsOverlay.emptyStateKey,
      child: Padding(
        padding: EdgeInsets.all(tokens.spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.lyrics_outlined,
              size: 48,
              color: tokens.textPrimary.withValues(alpha: 0.55),
            ),
            SizedBox(height: tokens.spaceMd),
            Text(
              isLoading ? l10n.lyricsLoading : l10n.lyricsEmpty,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            SizedBox(height: tokens.spaceSm),
            Text(
              hasTrack ? l10n.lyricsInstrumentalHint : l10n.lyricsNoTrack,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}

class _LyricsLineList extends StatelessWidget {
  const _LyricsLineList({
    required this.lines,
    required this.lineKeys,
    required this.activeIndex,
    required this.effectiveMsListenable,
    required this.showTranslations,
    required this.reducedMotion,
    required this.scrollController,
    required this.tokens,
    required this.isCompact,
    required this.onTapLine,
  });

  final List<LyricLine> lines;
  final List<GlobalKey> lineKeys;
  final int? activeIndex;
  final ValueListenable<int> effectiveMsListenable;
  final bool showTranslations;
  final bool reducedMotion;
  final ScrollController scrollController;
  final BiliBeatsTokens tokens;
  final bool isCompact;
  final ValueChanged<LyricLine> onTapLine;

  @override
  Widget build(BuildContext context) {
    final activeFontSize = isCompact ? 22.0 : 28.0;
    final inactiveFontSize = isCompact ? 18.0 : 22.0;
    final animDuration = reducedMotion ? Duration.zero : tokens.motionMedium;

    return RepaintBoundary(
      child: SingleChildScrollView(
        controller: scrollController,
        padding: EdgeInsets.only(
          top: isCompact ? 48 : 88,
          bottom: isCompact ? 96 : 160,
          right: tokens.spaceMd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < lines.length; i++)
              _LyricLineTile(
                key: i < lineKeys.length ? lineKeys[i] : null,
                index: i,
                line: lines[i],
                isActive: i == activeIndex,
                effectiveMsListenable:
                    (i == activeIndex &&
                        !reducedMotion &&
                        lines[i].words.isNotEmpty)
                    ? effectiveMsListenable
                    : null,
                showTranslation: showTranslations,
                activeFontSize: activeFontSize,
                inactiveFontSize: inactiveFontSize,
                animDuration: animDuration,
                tokens: tokens,
                onTap: () => onTapLine(lines[i]),
              ),
          ],
        ),
      ),
    );
  }
}

class _LyricLineTile extends StatelessWidget {
  const _LyricLineTile({
    super.key,
    required this.index,
    required this.line,
    required this.isActive,
    this.effectiveMsListenable,
    required this.showTranslation,
    required this.activeFontSize,
    required this.inactiveFontSize,
    required this.animDuration,
    required this.tokens,
    required this.onTap,
  });

  final int index;
  final LyricLine line;
  final bool isActive;
  final ValueListenable<int>? effectiveMsListenable;
  final bool showTranslation;
  final double activeFontSize;
  final double inactiveFontSize;
  final Duration animDuration;
  final BiliBeatsTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final trimmedTranslation = line.translation?.trim();
    final hasTranslation =
        showTranslation &&
        trimmedTranslation != null &&
        trimmedTranslation.isNotEmpty;

    final primaryColor = isActive
        ? tokens.textPrimary
        : tokens.textPrimary.withValues(alpha: 0.48);
    final unlitKaraokeColor = tokens.textPrimary.withValues(alpha: 0.42);
    final translationColor = isActive
        ? tokens.textPrimary.withValues(alpha: 0.80)
        : tokens.textPrimary.withValues(alpha: 0.40);
    final listenable = effectiveMsListenable;

    final activeTextStyle = TextStyle(
      fontSize: activeFontSize,
      fontWeight: FontWeight.w700,
      height: 1.32,
      letterSpacing: -0.35,
      color: tokens.textPrimary,
    );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: tokens.spaceSm),
      child: Semantics(
        key: LyricsOverlay.lineKey(index),
        label: listenable != null ? line.text : null,
        button: true,
        selected: isActive,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(tokens.radiusMd),
            hoverColor: tokens.textPrimary.withValues(alpha: 0.08),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.spaceMd,
                vertical: tokens.spaceSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (listenable != null)
                    ExcludeSemantics(
                      child: ValueListenableBuilder<int>(
                        valueListenable: listenable,
                        builder: (context, effectiveMs, _) {
                          final progress = karaokeWordProgress(
                            line,
                            effectiveMs,
                          );
                          return Wrap(
                            spacing: 0,
                            runSpacing: 2,
                            children: <Widget>[
                              for (var w = 0; w < line.words.length; w++)
                                KaraokeWordText(
                                  key: LyricsOverlay.karaokeWordKey(index, w),
                                  text: line.words[w].text,
                                  fraction: w < progress.wordFractions.length
                                      ? progress.wordFractions[w]
                                      : 0.0,
                                  style: activeTextStyle,
                                  litColor: tokens.textPrimary,
                                  unlitColor: unlitKaraokeColor,
                                ),
                            ],
                          );
                        },
                      ),
                    )
                  else
                    AnimatedDefaultTextStyle(
                      duration: animDuration,
                      curve: tokens.curveStandard,
                      style: TextStyle(
                        fontSize: isActive ? activeFontSize : inactiveFontSize,
                        fontWeight: isActive
                            ? FontWeight.w700
                            : FontWeight.w600,
                        height: 1.32,
                        letterSpacing: isActive ? -0.35 : -0.15,
                        color: primaryColor,
                      ),
                      child: Text(line.text),
                    ),
                  if (hasTranslation) ...<Widget>[
                    SizedBox(height: tokens.spaceXs),
                    AnimatedDefaultTextStyle(
                      duration: animDuration,
                      curve: tokens.curveStandard,
                      style: TextStyle(
                        fontSize: isActive ? 15 : 13,
                        fontWeight: isActive
                            ? FontWeight.w500
                            : FontWeight.w400,
                        height: 1.35,
                        color: translationColor,
                      ),
                      child: Text(
                        trimmedTranslation,
                        key: LyricsOverlay.translationTextKey(index),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders a single YRC karaoke word with a smooth left-to-right gradient
/// sweep while `0 < fraction < 1`, skipping [ShaderMask] at `0.0` and `1.0`
/// to avoid unnecessary offscreen save-layers.
class KaraokeWordText extends StatelessWidget {
  const KaraokeWordText({
    super.key,
    required this.text,
    required this.fraction,
    required this.style,
    required this.litColor,
    required this.unlitColor,
  });

  static const double _feather = 0.12;

  final String text;
  final double fraction;
  final TextStyle style;
  final Color litColor;
  final Color unlitColor;

  @override
  Widget build(BuildContext context) {
    final clamped = fraction.isFinite ? fraction.clamp(0.0, 1.0) : 0.0;
    if (clamped <= 0.0) {
      return Text(text, style: style.copyWith(color: unlitColor));
    }
    if (clamped >= 1.0) {
      return Text(text, style: style.copyWith(color: litColor));
    }
    final stopStart = (clamped * (1.0 + _feather) - _feather).clamp(0.0, 1.0);
    final stopEnd = (clamped * (1.0 + _feather)).clamp(0.0, 1.0);
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        return LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[litColor, unlitColor],
          stops: <double>[stopStart, stopEnd],
        ).createShader(bounds);
      },
      child: Text(text, style: style.copyWith(color: litColor)),
    );
  }
}
