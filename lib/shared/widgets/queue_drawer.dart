import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bridge/api.dart';
import '../../core/bridge/app_providers.dart';
import '../../core/bridge/bridge_session.dart';
import '../../core/design_system/tokens.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../music/matched_track_artwork.dart';
import '../music/song_display.dart';
import '../utils/formatters.dart';
import '../utils/local_toast.dart';
import 'artwork_image.dart';
import 'bili_glass.dart';
import 'liquid_glass_surface.dart';
import 'song_title_line.dart';

/// Slide-over playback queue panel with active highlight, click-to-jump,
/// per-item removal, and clear-all action.
class QueueDrawer extends ConsumerWidget {
  const QueueDrawer({super.key, required this.onClose, this.width});

  static const clearButtonKey = ValueKey<String>('queue_drawer_clear');
  static const confirmClearButtonKey = ValueKey<String>('queue_confirm_clear');
  static const closeButtonKey = ValueKey<String>('queue_drawer_close');

  static Key itemKey(int index) => ValueKey<String>('queue_drawer_item_$index');

  static Key removeItemKey(int index) =>
      ValueKey<String>('queue_drawer_remove_$index');

  final VoidCallback onClose;
  final double? width;

  Future<void> _invoke(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function(BridgeSession s) action,
  ) async {
    final session = ref.read(bridgeSessionProvider);
    final toastNotifier = ref.read(localToastProvider.notifier);
    final l10n = AppLocalizations.of(context);
    try {
      await action(session);
    } on Object catch (error) {
      toastNotifier.showError(formatCommandError(l10n, error));
    }
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final tokens = BiliBeatsTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: tokens.modalBarrier,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.queueClearTitle),
        content: Text(l10n.queueClearMessage),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: confirmClearButtonKey,
            style: TextButton.styleFrom(foregroundColor: tokens.errorText),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.queueClear),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _invoke(context, ref, (session) => session.clearQueue());
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = BiliBeatsTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final queue = ref.watch(queueSnapshotProvider).value;
    final items = queue?.items ?? const <Track>[];
    final currentIndex = queue?.currentIndex?.toInt();

    return SizedBox(
      width: width ?? BiliBeatsLayout.queueDrawerWidth,
      child: BiliGlass(
        variant: LiquidGlassVariant.island,
        dense: true,
        borderRadius: BorderRadius.circular(BiliBeatsLayout.islandRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.spaceLg,
                tokens.spaceMd,
                tokens.spaceSm,
                tokens.spaceMd,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            l10n.queueTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        SizedBox(width: tokens.spaceSm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: BiliBeatsRadii.borderPill,
                            border: Border.all(color: tokens.hairline),
                          ),
                          child: Text(
                            l10n.queueCount(items.length),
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
                  ),
                  TextButton(
                    key: clearButtonKey,
                    onPressed: items.isEmpty
                        ? null
                        : () => unawaited(_confirmClear(context, ref)),
                    style: TextButton.styleFrom(
                      foregroundColor: tokens.textSecondary,
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.spaceSm,
                        vertical: tokens.spaceXs,
                      ),
                      minimumSize: const Size(0, 30),
                    ),
                    child: Text(
                      l10n.queueClear,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    key: closeButtonKey,
                    tooltip: l10n.close,
                    onPressed: onClose,
                    iconSize: 18,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: tokens.hairline),
            Expanded(
              child: items.isEmpty
                  ? _EmptyQueueState(l10n: l10n, tokens: tokens)
                  : ListView.builder(
                      padding: EdgeInsets.symmetric(
                        vertical: tokens.spaceSm,
                        horizontal: tokens.spaceSm,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final track = items[index];
                        final isActive = index == currentIndex;
                        return _QueueItemRow(
                          key: itemKey(index),
                          index: index,
                          track: track,
                          isActive: isActive,
                          tokens: tokens,
                          l10n: l10n,
                          onTap: () => unawaited(
                            _invoke(
                              context,
                              ref,
                              (s) => s.playQueueIndex(index),
                            ),
                          ),
                          onRemove: () => unawaited(
                            _invoke(
                              context,
                              ref,
                              (s) => s.removeQueueIndex(index),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyQueueState extends StatelessWidget {
  const _EmptyQueueState({required this.l10n, required this.tokens});

  final AppLocalizations l10n;
  final BiliBeatsTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(tokens.spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.queue_music_rounded,
              size: 40,
              color: tokens.textTertiary,
            ),
            SizedBox(height: tokens.spaceMd),
            Text(
              l10n.queueEmpty,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            SizedBox(height: tokens.spaceXs),
            Text(
              l10n.queueEmptyHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueItemRow extends ConsumerWidget {
  const _QueueItemRow({
    super.key,
    required this.index,
    required this.track,
    required this.isActive,
    required this.tokens,
    required this.l10n,
    required this.onTap,
    required this.onRemove,
  });

  final int index;
  final Track track;
  final bool isActive;
  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferredCoverUrl = ref.watch(
      matchedTrackArtworkProvider.select((artwork) => artwork[track.id]),
    );
    final song =
        ref.watch(
          matchedTrackDisplayProvider.select((songs) => songs[track.id]),
        ) ??
        describeTrack(track);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: isActive ? tokens.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(tokens.radiusSm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(tokens.radiusSm),
          hoverColor: tokens.hoverOverlay,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: <Widget>[
                Container(
                  width: 3,
                  height: 32,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: isActive ? tokens.accent : Colors.transparent,
                    borderRadius: BiliBeatsRadii.borderPill,
                  ),
                ),
                ArtworkImage(
                  url: preferredCoverUrl ?? track.coverUrl,
                  fallbackUrl: preferredCoverUrl == null
                      ? null
                      : track.coverUrl,
                  size: 48,
                  borderRadius: tokens.radiusMd,
                ),
                SizedBox(width: tokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          if (isActive) ...<Widget>[
                            Icon(
                              Icons.equalizer_rounded,
                              size: 13,
                              color: tokens.accent,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: SongTitleLine(
                              song: song,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isActive
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isActive
                                    ? tokens.accent
                                    : tokens.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        song.artist,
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
                const SizedBox(width: 8),
                SizedBox(
                  width: 36,
                  child: Text(
                    formatDurationSecs(track.durationSecs.toInt()),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11,
                      color: tokens.textTertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                IconButton(
                  key: QueueDrawer.removeItemKey(index),
                  tooltip: l10n.queueRemoveItem,
                  onPressed: onRemove,
                  iconSize: 16,
                  constraints: const BoxConstraints.tightFor(
                    width: 28,
                    height: 28,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
