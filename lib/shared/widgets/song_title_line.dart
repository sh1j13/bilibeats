import 'package:material_ui/material_ui.dart';

import '../../core/design_system/tokens.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../music/song_display.dart';
import '../utils/title_preview.dart';

/// Shows versions outside the title, so version metadata also fits narrow rows.
class SongTitleLine extends StatelessWidget {
  const SongTitleLine({
    super.key,
    required this.song,
    required this.style,
    this.textAlign = TextAlign.start,
  });

  final SongDisplay song;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final tokens = BiliBeatsTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final title = Tooltip(
      message: song.title,
      excludeFromSemantics: true,
      child: Text(
        titlePreview(song.title),
        semanticsLabel: song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: textAlign,
        style: style,
      ),
    );
    if (song.versions.isEmpty) return title;
    final centered = textAlign == TextAlign.center;
    return Row(
      mainAxisAlignment: centered
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        Flexible(child: title),
        SizedBox(width: tokens.spaceXs),
        Flexible(
          child: Wrap(
            spacing: tokens.spaceXs,
            runSpacing: 2,
            alignment: centered ? WrapAlignment.center : WrapAlignment.start,
            children: [
              for (final version in song.versions)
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
                    switch (version) {
                      SongVersion.original => l10n.searchVersionOriginal,
                      SongVersion.cover => l10n.searchVersionCover,
                      SongVersion.live => l10n.searchVersionLive,
                      SongVersion.instrumental =>
                        l10n.searchVersionInstrumental,
                      SongVersion.accompaniment =>
                        l10n.searchVersionAccompaniment,
                      SongVersion.piano => l10n.searchVersionPiano,
                      SongVersion.fingerstyle => l10n.searchVersionFingerstyle,
                      SongVersion.remix => l10n.searchVersionRemix,
                      SongVersion.unmarked => '',
                    },
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
