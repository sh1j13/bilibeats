import 'package:material_ui/material_ui.dart';

import '../../core/bridge/api.dart';
import '../../core/design_system/tokens.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../music/song_display.dart';
import '../utils/formatters.dart';
import 'artwork_image.dart';
import 'song_title_line.dart';

/// Reusable desktop track list row displaying optional 1-based index or active
/// equalizer indicator, artwork, title/artist metadata, version and multi-P badges,
/// enqueue/like actions, and tabular duration.
class TrackRow extends StatefulWidget {
  const TrackRow({
    super.key,
    required this.track,
    this.songDisplay,
    this.preferredCoverUrl,
    required this.isPlaying,
    required this.isLiked,
    required this.onPlay,
    required this.onToggleLike,
    this.onEnqueue,
    this.onAddToPlaylist,
    this.onMoveToPlaylist,
    this.onRemoveFromPlaylist,
    this.index,
  });

  static const likeButtonKey = ValueKey<String>('track_row_like');
  static const enqueueButtonKey = ValueKey<String>('track_row_enqueue');
  static const addToPlaylistButtonKey = ValueKey<String>(
    'track_row_add_to_playlist',
  );
  static const moveToPlaylistButtonKey = ValueKey<String>(
    'track_row_move_to_playlist',
  );
  static const removeFromPlaylistButtonKey = ValueKey<String>(
    'track_row_remove_from_playlist',
  );
  static const playingIndicatorKey = ValueKey<String>(
    'track_row_playing_indicator',
  );

  final Track track;
  final SongDisplay? songDisplay;
  final String? preferredCoverUrl;
  final bool isPlaying;
  final bool isLiked;
  final VoidCallback onPlay;
  final VoidCallback onToggleLike;
  final VoidCallback? onEnqueue;
  final VoidCallback? onAddToPlaylist;
  final VoidCallback? onMoveToPlaylist;
  final VoidCallback? onRemoveFromPlaylist;

  /// Optional 1-based display index shown when the row is not playing/hovered.
  final int? index;

  @override
  State<TrackRow> createState() => _TrackRowState();
}

class _TrackRowState extends State<TrackRow> {
  bool _hovered = false;

  String _subtitleText(String artist) {
    final part = widget.track.partTitle?.trim() ?? '';
    if (artist.isNotEmpty && part.isNotEmpty) {
      return '$artist · $part';
    }
    if (part.isNotEmpty) {
      return part;
    }
    return artist;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BiliBeatsTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final radius = BorderRadius.circular(tokens.radiusSm);
    final song = widget.songDisplay ?? describeTrack(widget.track);
    final subtitle = _subtitleText(song.artist);

    Widget leading;
    if (widget.isPlaying) {
      leading = Icon(
        Icons.equalizer_rounded,
        key: TrackRow.playingIndicatorKey,
        size: 17,
        color: tokens.accent,
      );
    } else if (_hovered) {
      leading = Icon(
        Icons.play_arrow_rounded,
        size: 18,
        color: tokens.textPrimary,
      );
    } else if (widget.index != null) {
      leading = Text(
        '${widget.index}',
        maxLines: 1,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          color: tokens.textTertiary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    } else {
      leading = const SizedBox.shrink();
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: widget.isPlaying ? tokens.accentSoft : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: widget.onPlay,
          borderRadius: radius,
          hoverColor: widget.isPlaying ? tokens.accentSoft : tokens.hoverOverlay,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: tokens.spaceMd,
              vertical: tokens.spaceSm,
            ),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 28,
                  child: Center(child: leading),
                ),
                SizedBox(width: tokens.spaceSm),
                ArtworkImage(
                  url: widget.preferredCoverUrl ?? widget.track.coverUrl,
                  fallbackUrl: widget.preferredCoverUrl == null ? null : widget.track.coverUrl,
                  size: 42,
                  borderRadius: 6,
                ),
                SizedBox(width: tokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      SongTitleLine(
                        song: song,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: widget.isPlaying
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: widget.isPlaying
                              ? tokens.accent
                              : tokens.textPrimary,
                        ),
                      ),
                      if (subtitle.isNotEmpty ||
                          widget.track.pageCount > 1) ...<Widget>[
                        const SizedBox(height: 2),
                        Row(
                          children: <Widget>[
                            if (subtitle.isNotEmpty)
                              Flexible(
                                child: Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ),
                            if (widget.track.pageCount > 1) ...<Widget>[
                              if (subtitle.isNotEmpty)
                                SizedBox(width: tokens.spaceSm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.bgSurface,
                                  borderRadius: BiliBeatsRadii.borderPill,
                                  border: Border.all(color: tokens.hairline),
                                ),
                                child: Text(
                                  l10n.searchPartCount(widget.track.pageCount),
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: tokens.spaceSm),
                if (widget.onEnqueue != null)
                  IconButton(
                    key: TrackRow.enqueueButtonKey,
                    tooltip: l10n.searchAddToQueue,
                    onPressed: widget.onEnqueue,
                    iconSize: 18,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      foregroundColor: _hovered
                          ? tokens.textPrimary
                          : tokens.textTertiary,
                    ),
                    icon: const Icon(Icons.playlist_add_rounded),
                  ),
                if (widget.onAddToPlaylist != null)
                  IconButton(
                    key: TrackRow.addToPlaylistButtonKey,
                    tooltip: l10n.playlistAddAction,
                    onPressed: widget.onAddToPlaylist,
                    iconSize: 17,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      foregroundColor: _hovered
                          ? tokens.textPrimary
                          : tokens.textTertiary,
                    ),
                    icon: const Icon(Icons.library_add_rounded),
                  ),
                if (widget.onMoveToPlaylist != null)
                  IconButton(
                    key: TrackRow.moveToPlaylistButtonKey,
                    tooltip: l10n.libraryPlaylistMoveTrack,
                    onPressed: widget.onMoveToPlaylist,
                    iconSize: 17,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      foregroundColor: _hovered
                          ? tokens.textPrimary
                          : tokens.textTertiary,
                    ),
                    icon: const Icon(Icons.drive_file_move_outlined),
                  ),
                if (widget.onRemoveFromPlaylist != null)
                  IconButton(
                    key: TrackRow.removeFromPlaylistButtonKey,
                    tooltip: l10n.libraryPlaylistRemoveTrack,
                    onPressed: widget.onRemoveFromPlaylist,
                    iconSize: 17,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    padding: EdgeInsets.zero,
                    style: IconButton.styleFrom(
                      foregroundColor: _hovered
                          ? tokens.errorText
                          : tokens.textTertiary,
                    ),
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                IconButton(
                  key: TrackRow.likeButtonKey,
                  tooltip: widget.isLiked ? l10n.playerUnlike : l10n.playerLike,
                  onPressed: widget.onToggleLike,
                  iconSize: 17,
                  constraints: const BoxConstraints.tightFor(
                    width: 30,
                    height: 30,
                  ),
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    foregroundColor: widget.isLiked
                        ? tokens.accent
                        : (_hovered
                              ? tokens.textPrimary
                              : tokens.textTertiary),
                  ),
                  icon: Icon(
                    widget.isLiked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                  ),
                ),
                SizedBox(width: tokens.spaceXs),
                SizedBox(
                  width: 48,
                  child: Text(
                    formatDurationSecs(widget.track.durationSecs.toInt()),
                    maxLines: 1,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 12,
                      color: tokens.textTertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
