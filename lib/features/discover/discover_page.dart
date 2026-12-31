import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bridge/api.dart';
import '../../core/bridge/app_providers.dart';
import '../../core/bridge/bridge_session.dart';
import '../../core/design_system/tokens.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../shared/music/song_display.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/utils/local_toast.dart';
import '../../shared/widgets/add_to_playlist_dialog.dart';
import '../../shared/widgets/artwork_image.dart';
import '../../shared/widgets/shell_insets.dart';
import '../../shared/widgets/track_row.dart';
import '../../shared/widgets/song_title_line.dart';

/// Apple Music–inspired Discover destination featuring an Infinite Roaming hero
/// banner, Hot Charts ranking list, and paginated Music Region picks.
class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({super.key});

  static const refreshButtonKey = ValueKey<String>('discover_refresh');
  static const roamingBannerKey = ValueKey<String>('discover_roaming_banner');
  static const roamingButtonKey = ValueKey<String>('discover_roaming_start');
  static const toplistPlayAllKey = ValueKey<String>('discover_toplist_play_all');
  static const toplistRetryKey = ValueKey<String>('discover_toplist_retry');
  static const regionPlayAllKey = ValueKey<String>('discover_region_play_all');
  static const regionRetryKey = ValueKey<String>('discover_region_retry');
  static const regionLoadMoreKey = ValueKey<String>('discover_region_load_more');

  static Key toplistRowKey(int index) =>
      ValueKey<String>('discover_toplist_row_$index');

  static Key toplistRoamKey(int index) =>
      ValueKey<String>('discover_toplist_roam_$index');

  static Key regionCardKey(int index) =>
      ValueKey<String>('discover_region_card_$index');

  static Key regionEnqueueKey(int index) =>
      ValueKey<String>('discover_region_enqueue_$index');

  static Key regionAddToPlaylistKey(int index) =>
      ValueKey<String>('discover_region_add_to_playlist_$index');

  static Key regionLikeKey(int index) =>
      ValueKey<String>('discover_region_like_$index');

  static Key regionRoamKey(int index) =>
      ValueKey<String>('discover_region_roam_$index');

  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage> {
  bool _isRefreshing = false;
  bool _isStartingRoaming = false;
  bool _isLoadingMoreRegion = false;

  void _reportError(Object error) {
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    ref
        .read(localToastProvider.notifier)
        .showError(formatCommandError(l10n, error));
  }

  void _showInfo(String message) {
    if (!mounted) {
      return;
    }
    ref
        .read(localToastProvider.notifier)
        .show(
          ToastEvent(
            level: ToastLevel.info,
            code: ToastCode.custom,
            message: message,
          ),
        );
  }

  Future<void> _refreshAll() async {
    if (_isRefreshing) {
      return;
    }
    setState(() => _isRefreshing = true);
    try {
      final results = await Future.wait<Object?>(<Future<Object?>>[
        ref
            .read(toplistProvider.notifier)
            .refresh()
            .then<Object?>((_) => null, onError: (Object error) => error),
        ref
            .read(regionRcmdProvider.notifier)
            .refresh()
            .then<Object?>((_) => null, onError: (Object error) => error),
      ]);
      for (final error in results) {
        if (error != null) {
          _reportError(error);
          break;
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _loadMoreRegion() async {
    if (_isLoadingMoreRegion) {
      return;
    }
    final notifier = ref.read(regionRcmdProvider.notifier);
    if (!notifier.hasMore || notifier.isLoadingMore) {
      return;
    }
    setState(() => _isLoadingMoreRegion = true);
    try {
      await notifier.loadMore();
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) {
        setState(() => _isLoadingMoreRegion = false);
      }
    }
  }

  Future<void> _startRoaming({String? seedBvid}) async {
    if (_isStartingRoaming) {
      return;
    }
    setState(() => _isStartingRoaming = true);
    try {
      final added = await ref
          .read(bridgeSessionProvider)
          .startRoaming(seedBvid: seedBvid);
      if (!mounted) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      if (added.isEmpty) {
        _showInfo(l10n.discoverRoamingEmpty);
      } else {
        _showInfo(l10n.discoverRoamingStarted(added.length));
      }
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) {
        setState(() => _isStartingRoaming = false);
      }
    }
  }

  Future<void> _playQueue(List<Track> tracks, {required int startIndex}) async {
    if (tracks.isEmpty) {
      return;
    }
    try {
      await ref
          .read(bridgeSessionProvider)
          .playQueue(tracks, startIndex: startIndex);
    } on Object catch (error) {
      _reportError(error);
    }
  }

  Future<void> _enqueue(Track track) async {
    try {
      await ref.read(bridgeSessionProvider).enqueueTrack(track);
    } on Object catch (error) {
      _reportError(error);
    }
  }

  Future<void> _toggleLike(Track track) async {
    try {
      await ref.read(likedTracksProvider.notifier).toggleLike(track);
    } on Object catch (error) {
      _reportError(error);
    }
  }

  Future<void> _openAddToPlaylist(Track track) async {
    await AddToPlaylistDialog.show(context, track: track);
  }

  Track? _currentTrack(QueueSnapshot? queue) {
    if (queue == null) {
      return null;
    }
    final idx = queue.currentIndex?.toInt();
    if (idx == null || idx < 0 || idx >= queue.items.length) {
      return null;
    }
    return queue.items[idx];
  }

  bool _isTrackPlaying(
    String? currentKey,
    PlaybackState? playback,
    Track track,
  ) {
    if (currentKey == null || currentKey != trackIdKey(track.id)) {
      return false;
    }
    return playback != null &&
        playback != PlaybackState.idle &&
        playback != PlaybackState.failed;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BiliBeatsTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final shellInsets = BiliBeatsShellInsets.of(context);
    final toplistAsync = ref.watch(toplistProvider);
    final regionAsync = ref.watch(regionRcmdProvider);
    final regionNotifier = ref.read(regionRcmdProvider.notifier);
    final likedIds = ref.watch(likedIdsProvider);
    final queue = ref.watch(queueSnapshotProvider).value;
    final playback = ref.watch(engineStatesProvider).value?.playback;
    final currentTrack = _currentTrack(queue);
    final currentKey = currentTrack != null
        ? trackIdKey(currentTrack.id)
        : null;

    final toplistTracks = toplistAsync.value?.where(isSingleSongCandidate).toList();
    final regionTracks = regionAsync.value?.where(isSingleSongCandidate).toList();
    final regionHasMore = regionNotifier.hasMore;
    final isRegionLoadingMore =
        _isLoadingMoreRegion || regionNotifier.isLoadingMore;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 760;
        final horizontalPadding = isCompact ? tokens.spaceLg : tokens.spaceXl;
        final contentWidth = constraints.maxWidth - horizontalPadding * 2;
        final regionColumns = contentWidth >= 680 ? 2 : 1;

        return CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                tokens.spaceLg + shellInsets.top,
                horizontalPadding,
                tokens.spaceLg,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                l10n.discoverTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              SizedBox(height: tokens.spaceXs),
                              Text(
                                l10n.discoverSubtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: tokens.spaceMd),
                        IconButton(
                          key: DiscoverPage.refreshButtonKey,
                          tooltip: l10n.discoverRefresh,
                          onPressed: _isRefreshing
                              ? null
                              : () => unawaited(_refreshAll()),
                          icon: _isRefreshing
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: tokens.accent,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded, size: 20),
                        ),
                      ],
                    ),
                    SizedBox(height: tokens.spaceLg),
                    _RoamingHeroBanner(
                      tokens: tokens,
                      l10n: l10n,
                      seedTitle: currentTrack?.title,
                      isStarting: _isStartingRoaming,
                      isCompact: isCompact,
                      onStart: () => unawaited(
                        _startRoaming(seedBvid: currentTrack?.id.bvid),
                      ),
                    ),
                    SizedBox(height: tokens.spaceXl),
                    _SectionHeader(
                      title: l10n.discoverToplistTitle,
                      count: toplistTracks?.length,
                      tokens: tokens,
                      l10n: l10n,
                      playAllKey: DiscoverPage.toplistPlayAllKey,
                      onPlayAll:
                          (toplistTracks != null && toplistTracks.isNotEmpty)
                          ? () => unawaited(
                              _playQueue(toplistTracks, startIndex: 0),
                            )
                          : null,
                    ),
                    SizedBox(height: tokens.spaceMd),
                    _buildToplistSection(
                      context: context,
                      tokens: tokens,
                      l10n: l10n,
                      asyncState: toplistAsync,
                      tracks: toplistTracks,
                      currentKey: currentKey,
                      playback: playback,
                      likedIds: likedIds,
                    ),
                    SizedBox(height: tokens.spaceXl),
                    _SectionHeader(
                      title: l10n.discoverRegionTitle,
                      count: regionTracks?.length,
                      tokens: tokens,
                      l10n: l10n,
                      playAllKey: DiscoverPage.regionPlayAllKey,
                      onPlayAll:
                          (regionTracks != null && regionTracks.isNotEmpty)
                          ? () => unawaited(
                              _playQueue(regionTracks, startIndex: 0),
                            )
                          : null,
                    ),
                    SizedBox(height: tokens.spaceMd),
                  ],
                ),
              ),
            ),
            ..._buildRegionSlivers(
              context: context,
              tokens: tokens,
              l10n: l10n,
              asyncState: regionAsync,
              tracks: regionTracks,
              columns: regionColumns,
              horizontalPadding: horizontalPadding,
              bottomInset: shellInsets.bottom,
              currentKey: currentKey,
              playback: playback,
              likedIds: likedIds,
              hasMore: regionHasMore,
              isLoadingMore: isRegionLoadingMore,
            ),
          ],
        );
      },
    );
  }

  Widget _buildToplistSection({
    required BuildContext context,
    required BiliBeatsTokens tokens,
    required AppLocalizations l10n,
    required AsyncValue<List<Track>> asyncState,
    required List<Track>? tracks,
    required String? currentKey,
    required PlaybackState? playback,
    required Set<String> likedIds,
  }) {
    if (tracks == null) {
      if (asyncState.hasError) {
        return _InlineErrorCard(
          tokens: tokens,
          l10n: l10n,
          message: formatCommandError(l10n, asyncState.error!),
          retryKey: DiscoverPage.toplistRetryKey,
          onRetry: () => ref.invalidate(toplistProvider),
        );
      }
      return _InlineLoadingCard(tokens: tokens, l10n: l10n);
    }

    if (tracks.isEmpty) {
      return _InlineEmptyCard(
        tokens: tokens,
        icon: Icons.bar_chart_rounded,
        message: l10n.discoverToplistEmpty,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        border: Border.all(color: tokens.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: <Widget>[
          for (var i = 0; i < tracks.length; i++) ...<Widget>[
            if (i > 0)
              Divider(
                height: 1,
                indent: 48,
                color: tokens.hairline,
              ),
            Row(
              children: <Widget>[
                Expanded(
                  child: TrackRow(
                    key: DiscoverPage.toplistRowKey(i),
                    track: tracks[i],
                    index: i + 1,
                    isPlaying: _isTrackPlaying(
                      currentKey,
                      playback,
                      tracks[i],
                    ),
                    isLiked: likedIds.contains(trackIdKey(tracks[i].id)),
                    onPlay: () =>
                        unawaited(_playQueue(tracks, startIndex: i)),
                    onToggleLike: () => unawaited(_toggleLike(tracks[i])),
                    onEnqueue: () => unawaited(_enqueue(tracks[i])),
                    onAddToPlaylist: () =>
                        unawaited(_openAddToPlaylist(tracks[i])),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(right: tokens.spaceSm),
                  child: IconButton(
                    key: DiscoverPage.toplistRoamKey(i),
                    tooltip: l10n.discoverRoamFromTrack,
                    onPressed: _isStartingRoaming
                        ? null
                        : () => unawaited(
                            _startRoaming(seedBvid: tracks[i].id.bvid),
                          ),
                    iconSize: 17,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      foregroundColor: tokens.textTertiary,
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildRegionSlivers({
    required BuildContext context,
    required BiliBeatsTokens tokens,
    required AppLocalizations l10n,
    required AsyncValue<List<Track>> asyncState,
    required List<Track>? tracks,
    required int columns,
    required double horizontalPadding,
    required double bottomInset,
    required String? currentKey,
    required PlaybackState? playback,
    required Set<String> likedIds,
    required bool hasMore,
    required bool isLoadingMore,
  }) {
    if (tracks == null) {
      return <Widget>[
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            0,
            horizontalPadding,
            tokens.spaceXl + bottomInset,
          ),
          sliver: SliverToBoxAdapter(
            child: asyncState.hasError
                ? _InlineErrorCard(
                    tokens: tokens,
                    l10n: l10n,
                    message: formatCommandError(l10n, asyncState.error!),
                    retryKey: DiscoverPage.regionRetryKey,
                    onRetry: () => ref.invalidate(regionRcmdProvider),
                  )
                : _InlineLoadingCard(tokens: tokens, l10n: l10n),
          ),
        ),
      ];
    }

    if (tracks.isEmpty && !hasMore) {
      return <Widget>[
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            0,
            horizontalPadding,
            tokens.spaceXl + bottomInset,
          ),
          sliver: SliverToBoxAdapter(
            child: _InlineEmptyCard(
              tokens: tokens,
              icon: Icons.explore_outlined,
              message: l10n.discoverRegionEmpty,
            ),
          ),
        ),
      ];
    }

    final rowCount = (tracks.length + columns - 1) ~/ columns;

    return <Widget>[
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        sliver: SliverList.separated(
          itemCount: rowCount,
          separatorBuilder: (_, _) => SizedBox(height: tokens.spaceMd),
          itemBuilder: (context, rowIndex) {
            final start = rowIndex * columns;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (var col = 0; col < columns; col++) ...<Widget>[
                  if (col > 0) SizedBox(width: tokens.spaceMd),
                  Expanded(
                    child: start + col < tracks.length
                        ? _RegionTrackCard(
                            key: DiscoverPage.regionCardKey(start + col),
                            index: start + col,
                            track: tracks[start + col],
                            isPlaying: _isTrackPlaying(
                              currentKey,
                              playback,
                              tracks[start + col],
                            ),
                            isLiked: likedIds.contains(
                              trackIdKey(tracks[start + col].id),
                            ),
                            isStartingRoaming: _isStartingRoaming,
                            tokens: tokens,
                            l10n: l10n,
                            onPlay: () => unawaited(
                              _playQueue(tracks, startIndex: start + col),
                            ),
                            onEnqueue: () =>
                                unawaited(_enqueue(tracks[start + col])),
                            onAddToPlaylist: () => unawaited(
                              _openAddToPlaylist(tracks[start + col]),
                            ),
                            onToggleLike: () =>
                                unawaited(_toggleLike(tracks[start + col])),
                            onRoam: () => unawaited(
                              _startRoaming(
                                seedBvid: tracks[start + col].id.bvid,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            );
          },
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          tokens.spaceLg,
          horizontalPadding,
          tokens.space2xl + bottomInset,
        ),
        sliver: SliverToBoxAdapter(
          child: hasMore
              ? Center(
                  child: OutlinedButton(
                    key: DiscoverPage.regionLoadMoreKey,
                    onPressed: isLoadingMore
                        ? null
                        : () => unawaited(_loadMoreRegion()),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.textPrimary,
                      side: BorderSide(color: tokens.hairline),
                      backgroundColor: tokens.bgSurface,
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.spaceXl,
                        vertical: tokens.spaceMd,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: isLoadingMore
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: tokens.accent,
                                ),
                              ),
                              SizedBox(width: tokens.spaceSm),
                              Text(l10n.loading),
                            ],
                          )
                        : Text(l10n.discoverLoadMore),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
    ];
  }
}

class _RoamingHeroBanner extends StatelessWidget {
  const _RoamingHeroBanner({
    required this.tokens,
    required this.l10n,
    required this.seedTitle,
    required this.isStarting,
    required this.isCompact,
    required this.onStart,
  });

  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final String? seedTitle;
  final bool isStarting;
  final bool isCompact;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final trimmedSeed = seedTitle?.trim();

    final button = FilledButton.icon(
      key: DiscoverPage.roamingButtonKey,
      onPressed: isStarting ? null : onStart,
      style: FilledButton.styleFrom(
        backgroundColor: tokens.accent,
        foregroundColor: onPrimary,
        disabledBackgroundColor: tokens.accent.withValues(alpha: 0.65),
        disabledForegroundColor: onPrimary,
        padding: EdgeInsets.symmetric(
          horizontal: tokens.spaceLg,
          vertical: tokens.spaceMd,
        ),
        shape: const StadiumBorder(),
      ),
      icon: isStarting
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: onPrimary,
              ),
            )
          : const Icon(Icons.play_arrow_rounded, size: 19),
      label: Text(
        isStarting ? l10n.discoverRoamingStarting : l10n.discoverRoamingStart,
      ),
    );

    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          l10n.discoverRoamingTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: tokens.spaceXs),
        Text(
          l10n.discoverRoamingSubtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
          ),
        ),
        if (trimmedSeed != null && trimmedSeed.isNotEmpty) ...<Widget>[
          SizedBox(height: tokens.spaceSm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: tokens.accentSoft,
              borderRadius: BiliBeatsRadii.borderPill,
            ),
            child: Text(
              l10n.discoverRoamingSeedLabel(trimmedSeed),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ],
      ],
    );

    return Container(
      key: DiscoverPage.roamingBannerKey,
      padding: EdgeInsets.all(isCompact ? tokens.spaceLg : tokens.spaceXl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color.alphaBlend(
              tokens.accent.withValues(alpha: 0.08),
              tokens.bgElevated,
            ),
            Color.alphaBlend(
              tokens.accent.withValues(alpha: 0.02),
              tokens.bgSurface,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        border: Border.all(color: tokens.hairline),
      ),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _RoamingIconTile(tokens: tokens, size: 48),
                    SizedBox(width: tokens.spaceMd),
                    Expanded(child: textBlock),
                  ],
                ),
                SizedBox(height: tokens.spaceMd),
                button,
              ],
            )
          : Row(
              children: <Widget>[
                _RoamingIconTile(tokens: tokens, size: 56),
                SizedBox(width: tokens.spaceLg),
                Expanded(child: textBlock),
                SizedBox(width: tokens.spaceLg),
                button,
              ],
            ),
    );
  }
}

class _RoamingIconTile extends StatelessWidget {
  const _RoamingIconTile({required this.tokens, required this.size});

  final BiliBeatsTokens tokens;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tokens.accentSoft,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
      ),
      child: Icon(
        Icons.auto_awesome_rounded,
        size: size * 0.48,
        color: tokens.accent,
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    required this.tokens,
    required this.l10n,
    required this.playAllKey,
    required this.onPlayAll,
  });

  final String title;
  final int? count;
  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final Key playAllKey;
  final VoidCallback? onPlayAll;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: tokens.spaceMd,
      runSpacing: tokens.spaceSm,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (count != null) ...<Widget>[
              SizedBox(width: tokens.spaceSm),
              Text(
                l10n.libraryTrackCount(count!),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        FilledButton.icon(
          key: playAllKey,
          onPressed: onPlayAll,
          style: FilledButton.styleFrom(
            backgroundColor: tokens.accent,
            foregroundColor: onPrimary,
            disabledBackgroundColor: tokens.bgSurface,
            disabledForegroundColor: tokens.textTertiary,
            padding: EdgeInsets.symmetric(
              horizontal: tokens.spaceMd,
              vertical: tokens.spaceSm,
            ),
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.play_arrow_rounded, size: 17),
          label: Text(l10n.discoverPlayAll),
        ),
      ],
    );
  }
}

class _RegionTrackCard extends StatelessWidget {
  const _RegionTrackCard({
    super.key,
    required this.index,
    required this.track,
    required this.isPlaying,
    required this.isLiked,
    required this.isStartingRoaming,
    required this.tokens,
    required this.l10n,
    required this.onPlay,
    required this.onEnqueue,
    required this.onAddToPlaylist,
    required this.onToggleLike,
    required this.onRoam,
  });

  final int index;
  final Track track;
  final bool isPlaying;
  final bool isLiked;
  final bool isStartingRoaming;
  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final VoidCallback onPlay;
  final VoidCallback onEnqueue;
  final VoidCallback onAddToPlaylist;
  final VoidCallback onToggleLike;
  final VoidCallback onRoam;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(tokens.radiusMd);
    final song = describeTrack(track);
    final artist = song.artist;
    final duration = formatDurationSecs(track.durationSecs.toInt());
    final subtitle = artist.isNotEmpty ? '$artist · $duration' : duration;

    return Material(
      color: isPlaying ? tokens.accentSoft : tokens.bgSurface,
      borderRadius: radius,
      child: InkWell(
        onTap: onPlay,
        borderRadius: radius,
        hoverColor: isPlaying ? tokens.accentSoft : tokens.hoverOverlay,
        child: Container(
          padding: EdgeInsets.all(tokens.spaceMd),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: isPlaying ? tokens.accent : tokens.hairline,
            ),
          ),
          child: Row(
            children: <Widget>[
              ArtworkImage(
                url: track.coverUrl,
                size: 56,
                borderRadius: tokens.radiusSm,
              ),
              SizedBox(width: tokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        if (isPlaying) ...<Widget>[
                          Icon(
                            Icons.equalizer_rounded,
                            size: 14,
                            color: tokens.accent,
                          ),
                          SizedBox(width: tokens.spaceXs),
                        ],
                        Expanded(
                          child: SongTitleLine(
                            song: song,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isPlaying
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isPlaying
                                  ? tokens.accent
                                  : tokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    SizedBox(height: tokens.spaceXs),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          key: DiscoverPage.regionEnqueueKey(index),
                          tooltip: l10n.searchAddToQueue,
                          onPressed: onEnqueue,
                          iconSize: 16,
                          constraints: const BoxConstraints.tightFor(
                            width: 26,
                            height: 26,
                          ),
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            foregroundColor: tokens.textTertiary,
                          ),
                          icon: const Icon(Icons.playlist_add_rounded),
                        ),
                        IconButton(
                          key: DiscoverPage.regionAddToPlaylistKey(index),
                          tooltip: l10n.playlistAddAction,
                          onPressed: onAddToPlaylist,
                          iconSize: 15,
                          constraints: const BoxConstraints.tightFor(
                            width: 26,
                            height: 26,
                          ),
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            foregroundColor: tokens.textTertiary,
                          ),
                          icon: const Icon(Icons.library_add_rounded),
                        ),
                        IconButton(
                          key: DiscoverPage.regionLikeKey(index),
                          tooltip: isLiked
                              ? l10n.playerUnlike
                              : l10n.playerLike,
                          onPressed: onToggleLike,
                          iconSize: 15,
                          constraints: const BoxConstraints.tightFor(
                            width: 26,
                            height: 26,
                          ),
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            foregroundColor: isLiked
                                ? tokens.accent
                                : tokens.textTertiary,
                          ),
                          icon: Icon(
                            isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                          ),
                        ),
                        IconButton(
                          key: DiscoverPage.regionRoamKey(index),
                          tooltip: l10n.discoverRoamFromTrack,
                          onPressed: isStartingRoaming ? null : onRoam,
                          iconSize: 15,
                          constraints: const BoxConstraints.tightFor(
                            width: 26,
                            height: 26,
                          ),
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            foregroundColor: tokens.textTertiary,
                          ),
                          icon: const Icon(Icons.auto_awesome_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineLoadingCard extends StatelessWidget {
  const _InlineLoadingCard({required this.tokens, required this.l10n});

  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(tokens.spaceXl),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        border: Border.all(color: tokens.hairline),
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: tokens.accent,
              ),
            ),
            SizedBox(width: tokens.spaceMd),
            Text(
              l10n.loading,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineEmptyCard extends StatelessWidget {
  const _InlineEmptyCard({
    required this.tokens,
    required this.icon,
    required this.message,
  });

  final BiliBeatsTokens tokens;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(tokens.spaceXl),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        border: Border.all(color: tokens.hairline),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 32, color: tokens.textTertiary),
            SizedBox(height: tokens.spaceSm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineErrorCard extends StatelessWidget {
  const _InlineErrorCard({
    required this.tokens,
    required this.l10n,
    required this.message,
    required this.retryKey,
    required this.onRetry,
  });

  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final String message;
  final Key retryKey;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return Container(
      padding: EdgeInsets.all(tokens.spaceXl),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        border: Border.all(color: tokens.hairline),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.error_outline_rounded,
              size: 32,
              color: tokens.errorText,
            ),
            SizedBox(height: tokens.spaceSm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: tokens.errorText,
              ),
            ),
            SizedBox(height: tokens.spaceMd),
            FilledButton.icon(
              key: retryKey,
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: tokens.accent,
                foregroundColor: onPrimary,
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
