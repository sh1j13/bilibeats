import 'package:characters/characters.dart';

const _titleWidthLimit = 32;

int _displayUnits(String grapheme) => grapheme.runes.first <= 0x024f ? 1 : 2;

/// The ellipsis is included in the 16 full-width character budget.
String titlePreview(String title) {
  final graphemes = title.characters;
  var remaining = _titleWidthLimit;
  for (final grapheme in graphemes) {
    remaining -= _displayUnits(grapheme);
    if (remaining < 0) break;
  }
  if (remaining >= 0) return title;
  final result = StringBuffer();
  remaining = _titleWidthLimit - 2;
  for (final grapheme in graphemes) {
    remaining -= _displayUnits(grapheme);
    if (remaining < 0) break;
    result.write(grapheme);
  }
  return '${result.toString().trimRight()}…';
}
