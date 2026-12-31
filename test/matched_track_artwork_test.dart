import 'package:bilibeats/core/bridge/api.dart';
import 'package:bilibeats/shared/music/matched_track_artwork.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('matched artwork is shared by exact playback ID without crossing parts', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    const video = TrackId(bvid: 'BV1example00', cid: '42');
    const otherPart = TrackId(bvid: 'BV1example00', cid: '43');
    const cover =
        'https://y.gtimg.cn/music/photo_new/T002R300x300M000003DFRzD192KKD.jpg';

    container.read(matchedTrackArtworkProvider.notifier).remember({
      video: cover,
    });
    final covers = container.read(matchedTrackArtworkProvider);
    expect(covers[const TrackId(bvid: 'BV1example00', cid: '42')], cover);
    expect(covers[otherPart], isNull);
  });
}
