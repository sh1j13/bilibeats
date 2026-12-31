import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bridge/api.dart';
import 'song_display.dart';

/// Presentation matches survive navigation from search to playback, without
/// rewriting the original Bilibili track or the stored queue.
final matchedTrackArtworkProvider =
    NotifierProvider<MatchedTrackArtwork, Map<TrackId, String>>(
      MatchedTrackArtwork.new,
    );

final matchedTrackDisplayProvider =
    NotifierProvider<MatchedTrackDisplay, Map<TrackId, SongDisplay>>(
      MatchedTrackDisplay.new,
    );

class MatchedTrackArtwork extends _MatchedTrackCache<String> {}

class MatchedTrackDisplay extends _MatchedTrackCache<SongDisplay> {}

abstract class _MatchedTrackCache<T> extends Notifier<Map<TrackId, T>> {
  static const _capacity = 512;

  @override
  Map<TrackId, T> build() => const {};

  void remember(
    Map<TrackId, T> matches, {
    Iterable<TrackId> forget = const [],
  }) {
    if (!forget.any(state.containsKey) &&
        matches.entries.every((match) => state[match.key] == match.value)) {
      return;
    }
    final updated = <TrackId, T>{...state};
    for (final id in forget) {
      updated.remove(id);
    }
    for (final entry in matches.entries) {
      updated.remove(entry.key);
      updated[entry.key] = entry.value;
    }
    while (updated.length > _capacity) {
      updated.remove(updated.keys.first);
    }
    state = Map.unmodifiable(updated);
  }
}
