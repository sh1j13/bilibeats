import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bridge/api.dart';
import '../../core/bridge/app_providers.dart';
import '../../core/bridge/bridge_session.dart';
import '../../core/design_system/tokens.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../music/matched_track_artwork.dart';
import '../music/song_display.dart';
import '../utils/formatters.dart';
import '../utils/local_toast.dart';
import '../utils/lyrics_clock.dart';
import 'artwork_image.dart';
import 'bili_glass.dart';
import 'liquid_glass_surface.dart';

/// Persistent frosted bottom playback bar driving transport, local
/// [LyricsClock] seek interpolation, play-mode cycling, like toggle, lyrics,
/// queue drawer toggle, and volume controls.
class PlayerBar extends ConsumerStatefulWidget {
  const PlayerBar({
    super.key,
    this.onOpenLyrics,
    this.onToggleQueue,
    this.isQueueOpen = false,
    this.isLyricsOpen = false,
    this.keepOverlayBackdrop = false,
  });

  static const artworkTapKey = ValueKey<String>('player_bar_artwork_tap');
  static const likeButtonKey = ValueKey<String>('player_bar_like');
  static const playModeButtonKey = ValueKey<String>('player_bar_play_mode');
  static const prevButtonKey = ValueKey<String>('player_bar_prev');
  static const playPauseButtonKey = ValueKey<String>('player_bar_play_pause');
  static const nextButtonKey = ValueKey<String>('player_bar_next');
  static const seekSliderKey = ValueKey<String>('player_bar_seek_slider');
  static const lyricsButtonKey = ValueKey<String>('player_bar_lyrics');
  static const queueButtonKey = ValueKey<String>('player_bar_queue');
  static const muteButtonKey = ValueKey<String>('player_bar_mute');
  static const volumeSliderKey = ValueKey<String>('player_bar_volume_slider');

  final VoidCallback? onOpenLyrics;
  final VoidCallback? onToggleQueue;
  final bool isQueueOpen;
  final bool isLyricsOpen;

  /// Keeps standalone blur active while an overlying `LyricsOverlay` is fading
  /// out so glass doesn't pop back to the shell backdrop group mid-transition.
  final bool keepOverlayBackdrop;

  @override
  ConsumerState<PlayerBar> createState() => _PlayerBarState();
}

class _PlayerBarState extends ConsumerState<PlayerBar>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _defaultVolume = 0.8;
  static const _clock = LyricsClock();

  final _stopwatch = Stopwatch()..start();
  late final Ticker _ticker;

  PlaybackClockAnchor _anchor = PlaybackClockAnchor(
    positionMs: BigInt.zero,
    durationMs: null,
    monotonicAnchorMs: BigInt.zero,
    isPlaying: false,
    playbackRate: 1.0,
  );
  int _clockOffsetMs = 0;
  int _displayPositionMs = 0;
  double _dragSeekMs = 0;
  bool _isDraggingSeek = false;
  String? _activeTrackKey;

  double _volume = _defaultVolume;
  double _lastNonZeroVolume = _defaultVolume;
  int _pendingVolumeWrites = 0;
  int _volumeWriteSeq = 0;
  PlayMode? _optimisticPlayMode;
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;

  bool get _isVisible => _lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _lifecycleState =
        WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker((_) {
      if (!mounted || _isDraggingSeek) {
        return;
      }
      final nextPos = _interpolatedMs();
      final duration = _anchor.durationMs?.toInt();
      final reachedBoundary =
          nextPos == 0 || (duration != null && nextPos >= duration);
      final crossedTick =
          (nextPos - _displayPositionMs).abs() >= 100 ||
          (nextPos ~/ 1000) != (_displayPositionMs ~/ 1000);
      if (reachedBoundary || crossedTick) {
        setState(() => _displayPositionMs = nextPos);
      }
    });

    final initialAnchor = ref.read(clockAnchorProvider).value;
    if (initialAnchor != null) {
      _applyAnchor(initialAnchor, notify: false);
    }
    _activeTrackKey = _trackKeyFor(ref.read(queueSnapshotProvider).value);
    final initialPrefs = ref.read(appPreferencesProvider).value;
    if (initialPrefs != null) {
      _applyPreferredVolume(initialPrefs.volume, notify: false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    _syncTicker();
  }

  int _interpolatedMs() {
    final nowMonotonicMs = _stopwatch.elapsedMilliseconds + _clockOffsetMs;
    return _clock.interpolatedPositionMs(_anchor, nowMonotonicMs);
  }

  void _syncTicker() {
    final shouldTick = _anchor.isPlaying && _isVisible;
    if (shouldTick) {
      if (!_ticker.isActive) {
        unawaited(_ticker.start());
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _applyAnchor(PlaybackClockAnchor anchor, {bool notify = true}) {
    _anchor = anchor;
    _clockOffsetMs =
        anchor.monotonicAnchorMs.toInt() - _stopwatch.elapsedMilliseconds;
    final hasDuration =
        anchor.durationMs != null && anchor.durationMs! > BigInt.zero;
    final nextPos = _interpolatedMs();
    if (!notify) {
      if (!hasDuration) {
        _isDraggingSeek = false;
      }
      if (!_isDraggingSeek) {
        _displayPositionMs = nextPos;
      }
      _syncTicker();
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      if (!hasDuration) {
        _isDraggingSeek = false;
      }
      if (!_isDraggingSeek) {
        _displayPositionMs = nextPos;
      }
    });
    _syncTicker();
  }

  void _applyPreferredVolume(double raw, {bool notify = true}) {
    if (_pendingVolumeWrites > 0) {
      return;
    }
    final clamped = raw.clamp(0.0, 1.0);
    _volume = clamped;
    if (clamped > 0.01) {
      _lastNonZeroVolume = clamped;
    }
    if (notify && mounted) {
      setState(() {});
    }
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

  String? _trackKeyFor(QueueSnapshot? queue) {
    final track = _activeTrack(queue);
    return track == null ? null : trackIdKey(track.id);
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

  PlayMode _nextPlayMode(PlayMode current) {
    return switch (current) {
      PlayMode.sequential => PlayMode.loopAll,
      PlayMode.loopAll => PlayMode.loopOne,
      PlayMode.loopOne => PlayMode.shuffle,
      PlayMode.shuffle => PlayMode.sequential,
    };
  }

  IconData _playModeIcon(PlayMode mode) {
    return switch (mode) {
      PlayMode.sequential => Icons.repeat_rounded,
      PlayMode.loopAll => Icons.repeat_rounded,
      PlayMode.loopOne => Icons.repeat_one_rounded,
      PlayMode.shuffle => Icons.shuffle_rounded,
    };
  }

  String _playModeLabel(AppLocalizations l10n, PlayMode mode) {
    return switch (mode) {
      PlayMode.sequential => l10n.playModeSequential,
      PlayMode.loopAll => l10n.playModeLoopAll,
      PlayMode.loopOne => l10n.playModeLoopOne,
      PlayMode.shuffle => l10n.playModeShuffle,
    };
  }

  IconData _volumeIcon(double volume) {
    if (volume <= 0.001) {
      return Icons.volume_off_rounded;
    }
    if (volume < 0.5) {
      return Icons.volume_down_rounded;
    }
    return Icons.volume_up_rounded;
  }

  void _cyclePlayMode(PlayMode current) {
    final next = _nextPlayMode(current);
    setState(() => _optimisticPlayMode = next);
    unawaited(() async {
      try {
        await ref.read(appPreferencesProvider.notifier).setPlayMode(next);
      } on Object catch (error) {
        if (mounted && _optimisticPlayMode == next) {
          setState(() => _optimisticPlayMode = null);
        }
        _reportError(error);
      }
    }());
  }

  Future<void> _writeVolume({
    required double target,
    required double nextLastNonZero,
  }) async {
    final prevVolume = _volume;
    final prevLastNonZero = _lastNonZeroVolume;
    final writeId = ++_volumeWriteSeq;
    _pendingVolumeWrites++;
    setState(() {
      _volume = target;
      _lastNonZeroVolume = nextLastNonZero;
    });
    try {
      await ref.read(appPreferencesProvider.notifier).setVolume(target);
    } on Object catch (error) {
      if (mounted && writeId == _volumeWriteSeq) {
        setState(() {
          _volume = prevVolume;
          _lastNonZeroVolume = prevLastNonZero;
        });
      }
      _reportError(error);
    } finally {
      if (_pendingVolumeWrites > 0) {
        _pendingVolumeWrites--;
      }
    }
  }

  void _setVolume(double value) {
    final clamped = value.clamp(0.0, 1.0);
    unawaited(
      _writeVolume(
        target: clamped,
        nextLastNonZero: clamped > 0.01 ? clamped : _lastNonZeroVolume,
      ),
    );
  }

  void _toggleMute() {
    if (_volume > 0.001) {
      unawaited(_writeVolume(target: 0.0, nextLastNonZero: _volume));
    } else {
      final restored = _lastNonZeroVolume > 0.01
          ? _lastNonZeroVolume
          : _defaultVolume;
      unawaited(_writeVolume(target: restored, nextLastNonZero: restored));
    }
  }

  void _commitSeek(double valueMs) {
    if (!_isDraggingSeek) {
      return;
    }
    final targetMs = valueMs.round();
    setState(() {
      _isDraggingSeek = false;
      _displayPositionMs = targetMs;
    });
    unawaited(_invoke((s) => s.seekMs(targetMs)));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<PlaybackClockAnchor>>(clockAnchorProvider, (_, next) {
      final anchor = next.value;
      if (anchor != null) {
        _applyAnchor(anchor);
      }
    });
    ref.listen<AsyncValue<QueueSnapshot>>(queueSnapshotProvider, (_, next) {
      if (!next.hasValue || !mounted) {
        return;
      }
      final nextTrackKey = _trackKeyFor(next.value);
      final trackChanged = nextTrackKey != _activeTrackKey;
      if (trackChanged || _optimisticPlayMode != null) {
        setState(() {
          if (trackChanged) {
            _activeTrackKey = nextTrackKey;
            _isDraggingSeek = false;
            _dragSeekMs = 0;
            _displayPositionMs = next.value!.positionMs.toInt();
          }
          _optimisticPlayMode = null;
        });
      }
    });
    ref.listen<AsyncValue<AppPreferences>>(appPreferencesProvider, (_, next) {
      final prefs = next.value;
      if (prefs != null) {
        _applyPreferredVolume(prefs.volume);
      }
    });

    final parentTheme = Theme.of(context);
    final wrapInDarkTheme =
        widget.isLyricsOpen && parentTheme.brightness != Brightness.dark;
    final tokens = widget.isLyricsOpen
        ? BiliBeatsTokens.dark
        : BiliBeatsTokens.of(context);
    final useOverlayBackdrop =
        widget.isLyricsOpen || widget.keepOverlayBackdrop;
    final l10n = AppLocalizations.of(context);
    final queue = ref.watch(queueSnapshotProvider).value;
    final states = ref.watch(engineStatesProvider).value;
    final likedIds = ref.watch(likedIdsProvider);
    final prefs = ref.watch(appPreferencesProvider).value;

    final track = _activeTrack(queue);
    final preferredCoverUrl = track == null
        ? null
        : ref.watch(
            matchedTrackArtworkProvider.select((artwork) => artwork[track.id]),
          );
    final songDisplay = track == null
        ? null
        : ref.watch(
                matchedTrackDisplayProvider.select((songs) => songs[track.id]),
              ) ??
              describeTrack(track);
    final isLiked = track != null && likedIds.contains(trackIdKey(track.id));
    final playbackState = states?.playback ?? PlaybackState.idle;
    final isBusy =
        playbackState == PlaybackState.loading ||
        playbackState == PlaybackState.buffering;
    final isPlaying =
        playbackState == PlaybackState.playing || _anchor.isPlaying;
    final playMode =
        _optimisticPlayMode ??
        queue?.playMode ??
        prefs?.playMode ??
        PlayMode.sequential;

    final durationMs = _anchor.durationMs?.toInt() ?? 0;
    final canSeek = durationMs > 0;
    final sliderMax = canSeek ? durationMs.toDouble() : 1.0;
    final effectivePosMs = canSeek
        ? math.min(
            durationMs,
            math.max(
              0,
              _isDraggingSeek ? _dragSeekMs.round() : _displayPositionMs,
            ),
          )
        : 0;

    final barContent = LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 760;
        final volumeWidth = isCompact ? 76.0 : 96.0;
        const controlSize = Size.square(BiliBeatsLayout.chromeControlHeight);
        final seekLabelWidth =
            (MediaQuery.textScalerOf(context).scale(11) * 4.3)
                .clamp(40.0, 64.0)
                .toDouble();

        return BiliGlass(
          variant: widget.isLyricsOpen
              ? LiquidGlassVariant.darkOverlay
              : LiquidGlassVariant.island,
          frosted: true,
          borderRadius: BiliBeatsRadii.borderPill,
          useBackdropGroup: !useOverlayBackdrop,
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? tokens.spaceLg : tokens.spaceXl,
          ),
          child: SizedBox(
            height: BiliBeatsLayout.playerBarHeight,
            child: Row(
              children: <Widget>[
                // Left: artwork, track info, like
                Expanded(
                  flex: 3,
                  child: _NowPlayingCluster(
                    track: track,
                    preferredCoverUrl: preferredCoverUrl,
                    songDisplay: songDisplay,
                    isLiked: isLiked,
                    l10n: l10n,
                    tokens: tokens,
                    onOpenLyrics: widget.onOpenLyrics,
                    onToggleLike: track == null
                        ? null
                        : () {
                            unawaited(
                              ref
                                  .read(likedTracksProvider.notifier)
                                  .toggleLike(track)
                                  .then<void>((_) {}, onError: _reportError),
                            );
                          },
                  ),
                ),
                SizedBox(width: tokens.spaceMd),
                // Center: transport controls + seek bar
                Expanded(
                  flex: 4,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          IconButton(
                            key: PlayerBar.playModeButtonKey,
                            tooltip: _playModeLabel(l10n, playMode),
                            onPressed: () => _cyclePlayMode(playMode),
                            iconSize: 18,
                            padding: EdgeInsets.zero,
                            style: IconButton.styleFrom(
                              minimumSize: controlSize,
                              fixedSize: controlSize,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor: playMode == PlayMode.sequential
                                  ? tokens.textSecondary
                                  : tokens.accent,
                            ),
                            icon: Icon(_playModeIcon(playMode)),
                          ),
                          SizedBox(width: tokens.spaceXs),
                          IconButton(
                            key: PlayerBar.prevButtonKey,
                            tooltip: l10n.playerPrevious,
                            onPressed: () =>
                                unawaited(_invoke((s) => s.prevTrack())),
                            iconSize: 22,
                            padding: EdgeInsets.zero,
                            style: IconButton.styleFrom(
                              minimumSize: controlSize,
                              fixedSize: controlSize,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor: tokens.textPrimary,
                            ),
                            icon: const Icon(Icons.skip_previous_rounded),
                          ),
                          SizedBox(width: tokens.spaceXs),
                          _PlayPauseButton(
                            key: PlayerBar.playPauseButtonKey,
                            isPlaying: isPlaying,
                            isBusy: isBusy,
                            tooltip: isPlaying
                                ? l10n.playerPause
                                : l10n.playerPlay,
                            tokens: tokens,
                            onPressed: () =>
                                unawaited(_invoke((s) => s.togglePause())),
                          ),
                          SizedBox(width: tokens.spaceXs),
                          IconButton(
                            key: PlayerBar.nextButtonKey,
                            tooltip: l10n.playerNext,
                            onPressed: () =>
                                unawaited(_invoke((s) => s.nextTrack())),
                            iconSize: 22,
                            padding: EdgeInsets.zero,
                            style: IconButton.styleFrom(
                              minimumSize: controlSize,
                              fixedSize: controlSize,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor: tokens.textPrimary,
                            ),
                            icon: const Icon(Icons.skip_next_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: <Widget>[
                          SizedBox(
                            width: seekLabelWidth,
                            child: Text(
                              formatDurationMs(effectivePosMs),
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: tokens.spaceSm),
                          Expanded(
                            child: Semantics(
                              label: l10n.playerSeek,
                              child: SizedBox(
                                height: 18,
                                child: Slider(
                                  key: PlayerBar.seekSliderKey,
                                  min: 0,
                                  max: sliderMax,
                                  value: effectivePosMs.toDouble().clamp(
                                    0.0,
                                    sliderMax,
                                  ),
                                  onChangeStart: canSeek
                                      ? (value) {
                                          setState(() {
                                            _isDraggingSeek = true;
                                            _dragSeekMs = value;
                                          });
                                        }
                                      : null,
                                  onChanged: canSeek
                                      ? (value) {
                                          setState(() => _dragSeekMs = value);
                                        }
                                      : null,
                                  onChangeEnd: canSeek ? _commitSeek : null,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: tokens.spaceSm),
                          SizedBox(
                            width: seekLabelWidth,
                            child: Text(
                              formatDurationMs(durationMs),
                              textAlign: TextAlign.start,
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                fontSize: 11,
                                color: tokens.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: tokens.spaceMd),
                // Right: lyrics, queue, volume
                Expanded(
                  flex: 3,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      IconButton(
                        key: PlayerBar.lyricsButtonKey,
                        tooltip: l10n.playerLyrics,
                        onPressed: widget.onOpenLyrics,
                        isSelected: widget.isLyricsOpen,
                        selectedIcon: const Icon(Icons.lyrics_rounded),
                        iconSize: 19,
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          minimumSize: controlSize,
                          fixedSize: controlSize,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: widget.isLyricsOpen
                              ? tokens.accentSoft
                              : Colors.transparent,
                          foregroundColor: widget.isLyricsOpen
                              ? tokens.accent
                              : tokens.textSecondary,
                        ),
                        icon: const Icon(Icons.lyrics_outlined),
                      ),
                      const SizedBox(width: 2),
                      IconButton(
                        key: PlayerBar.queueButtonKey,
                        tooltip: l10n.playerQueue,
                        onPressed: widget.onToggleQueue,
                        isSelected: widget.isQueueOpen,
                        iconSize: 20,
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          minimumSize: controlSize,
                          fixedSize: controlSize,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: widget.isQueueOpen
                              ? tokens.accentSoft
                              : Colors.transparent,
                          foregroundColor: widget.isQueueOpen
                              ? tokens.accent
                              : tokens.textSecondary,
                        ),
                        icon: const Icon(Icons.queue_music_rounded),
                      ),
                      const SizedBox(width: 2),
                      IconButton(
                        key: PlayerBar.muteButtonKey,
                        tooltip: _volume <= 0.001
                            ? l10n.playerUnmute
                            : l10n.playerMute,
                        onPressed: _toggleMute,
                        iconSize: 19,
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          minimumSize: controlSize,
                          fixedSize: controlSize,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: tokens.textSecondary,
                        ),
                        icon: Icon(_volumeIcon(_volume)),
                      ),
                      SizedBox(width: tokens.spaceXs),
                      Flexible(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: volumeWidth),
                          child: Semantics(
                            label: l10n.playerVolume,
                            child: SizedBox(
                              height: 24,
                              child: Slider(
                                key: PlayerBar.volumeSliderKey,
                                min: 0.0,
                                max: 1.0,
                                value: _volume.clamp(0.0, 1.0),
                                onChanged: _setVolume,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    return Theme(
      data: wrapInDarkTheme ? BiliBeatsTheme.dark() : parentTheme,
      child: barContent,
    );
  }
}

class _NowPlayingCluster extends StatelessWidget {
  const _NowPlayingCluster({
    required this.track,
    required this.preferredCoverUrl,
    required this.songDisplay,
    required this.isLiked,
    required this.l10n,
    required this.tokens,
    required this.onOpenLyrics,
    required this.onToggleLike,
  });

  final Track? track;
  final String? preferredCoverUrl;
  final SongDisplay? songDisplay;
  final bool isLiked;
  final AppLocalizations l10n;
  final BiliBeatsTokens tokens;
  final VoidCallback? onOpenLyrics;
  final VoidCallback? onToggleLike;

  @override
  Widget build(BuildContext context) {
    final active = track;
    return Row(
      children: <Widget>[
        Flexible(
          child: InkWell(
            key: PlayerBar.artworkTapKey,
            onTap: onOpenLyrics,
            borderRadius: BorderRadius.circular(tokens.radiusSm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ArtworkImage(
                    url: preferredCoverUrl ?? active?.coverUrl,
                    fallbackUrl: preferredCoverUrl == null
                        ? null
                        : active?.coverUrl,
                    size: 48,
                    borderRadius: tokens.radiusMd,
                  ),
                  SizedBox(width: tokens.spaceMd),
                  Flexible(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          songDisplay?.title ?? l10n.playerNoTrack,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: active == null
                                ? tokens.textSecondary
                                : tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          songDisplay?.artist ?? l10n.playerNoArtist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: tokens.spaceXs),
        IconButton(
          key: PlayerBar.likeButtonKey,
          tooltip: isLiked ? l10n.playerUnlike : l10n.playerLike,
          onPressed: onToggleLike,
          iconSize: 19,
          constraints: const BoxConstraints.tightFor(width: 32, height: 32),
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            foregroundColor: isLiked ? tokens.accent : tokens.textSecondary,
          ),
          icon: Icon(
            isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          ),
        ),
      ],
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    super.key,
    required this.isPlaying,
    required this.isBusy,
    required this.tooltip,
    required this.tokens,
    required this.onPressed,
  });

  final bool isPlaying;
  final bool isBusy;
  final String tooltip;
  final BiliBeatsTokens tokens;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      style:
          IconButton.styleFrom(
            fixedSize: const Size.square(BiliBeatsLayout.chromeControlHeight),
            minimumSize: const Size.square(BiliBeatsLayout.chromeControlHeight),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: tokens.accent,
            foregroundColor: onPrimary,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(color: tokens.textPrimary, width: 2)
                  : BorderSide.none,
            ),
          ),
      icon: isBusy
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: onPrimary,
              ),
            )
          : Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 22,
            ),
    );
  }
}
