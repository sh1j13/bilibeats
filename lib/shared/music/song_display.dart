import '../../core/bridge/api.dart';

enum SongVersion {
  original,
  unmarked,
  live,
  instrumental,
  accompaniment,
  piano,
  fingerstyle,
  remix,
  cover;

  bool get isInstrumental => switch (this) {
    instrumental || accompaniment || piano || fingerstyle => true,
    _ => false,
  };
}

/// Presentation only. The original title, uploader and video IDs stay on Track.
class SongDisplay {
  const SongDisplay(this.title, this.performer, this.uploader, this.versions);

  final String title;
  final String? performer;
  final String uploader;
  final Set<SongVersion> versions;

  String get artist => performer ?? uploader;
}

final _spaces = RegExp(r'[\s\u3000]+');
final _book = RegExp(r'《([^《》]+)》|〈([^〈〉]+)〉');
final _edge = RegExp(r'^[\s|｜丨:：·–—-]+|[\s|｜丨:：·–—-]+$');
final _split = RegExp(
  r'\s*\|\s*|\s*[｜丨—–]\s*|\s+-\s+|(?<=[\u3400-\u9fff])-(?=[\u3400-\u9fff])',
);
final _collab = RegExp(
  r'\s*[&＆×、]\s*|\s+(?:x|feat\.?|ft\.?)\s+',
  caseSensitive: false,
);
final _credit = RegExp(
  r'^(?:演唱|歌手|翻唱|vocal|performed by)\s*[:：]\s*',
  caseSensitive: false,
);
final _concert = RegExp(
  r'^(?:(?:19|20)\d{2}\s*)?.{0,24}(?:演唱[会會]|巡演|演出[现現][场場])(?:版|实录|實錄)?$',
);
final _bracketedArtist = RegExp(
  r'^(?:【([^【】]+)】|〖([^〖〗]+)〗|\[([^\[\]]+)\])\s*(.+)$',
);
final _trailingCredit = RegExp(
  r'\s*(?:原唱|词曲|作词|作曲|制作)\s*[:：].*$',
  caseSensitive: false,
);
final _soundtrack = RegExp(
  r'主题[曲歌]|插曲|片头曲|片尾曲|原声带|\bOST\b',
  caseSensitive: false,
);
const _instrumentalVersion =
    r'[纯純]音[乐樂](?:版)?|[无無]人[声聲](?:版)?|[无無]主唱(?:版)?|消音版|instrumental(?: version)?';
const _accompanimentVersion = r'(?:[纯純])?伴奏(?:版|[带帶])?';
const _pianoVersion = r'[钢鋼]琴(?:[独獨]奏|演奏|版)';
const _fingerstyleVersion = r'(?:吉他)?指[弹彈](?:吉他|版)?';

final _explicitNoVocals = RegExp(
  r'[纯純]音[乐樂]|[纯純]伴奏|[无無]人[声聲]|[无無]主唱|消音版|人[声聲](?:移除|去除)|'
  r'(?<![a-zA-Z])instrumental(?![a-zA-Z])',
  caseSensitive: false,
);
final _instrumentOnly = RegExp(
  r'(?:吉他|古[筝箏]|竖琴|小提琴|二胡|琵琶|洞[箫簫]|口琴)\s*(?:[独獨]奏|演奏)|'
  r'[独獨]奏版|器[乐樂]版|[【\[（]\s*(?:洞[箫簫]|口琴|[独獨]奏)\s*[】\]）]',
);
final _accompanimentHint = RegExp(r'(?:[纯純]伴奏|伴奏(?:版|[带帶]|[\s】\]）)]|$))');
final _pianoHint = RegExp(_pianoVersion);
final _fingerstyleHint = RegExp(_fingerstyleVersion);
final _explicitSinging = RegExp(r'[弹彈]唱|[带帶]人[声聲]|人[声聲]版|含人[声聲]|真唱');
final _lyricsClue = RegExp(
  r'(?:[滚滾][动動]|[动動][态態]|逐字|同步|完整)歌[词詞]|'
  r'歌[词詞]版|[带帶]歌[词詞]|[内內]嵌歌[词詞]|'
  r'[带帶]人[声聲]|人[声聲]版|真唱|官方\s*(?:MV|音乐视频)|official\s+(?:music video|audio)',
  caseSensitive: false,
);

Set<SongVersion> _instrumentalKinds(String title) {
  final details = title.replaceAll(_book, ' ');
  final noVocals = _explicitNoVocals.hasMatch(details);
  if (!noVocals && _explicitSinging.hasMatch(details)) return {};
  final kinds = <SongVersion>{
    if (_accompanimentHint.hasMatch(details)) SongVersion.accompaniment,
    if (_pianoHint.hasMatch(details)) SongVersion.piano,
    if (_fingerstyleHint.hasMatch(details)) SongVersion.fingerstyle,
  };
  if (kinds.isEmpty && (noVocals || _instrumentOnly.hasMatch(details))) {
    kinds.add(SongVersion.instrumental);
  }
  return kinds;
}

/// A visible metadata signal, not confirmation that the recording has vocals.
bool hasVocalTitleHint(String title) =>
    _instrumentalKinds(title).isEmpty &&
    _lyricsClue.hasMatch(title.replaceAll(_book, ' '));

/// Explicit publisher metadata, not audio analysis. An ordinary CC track or
/// a credit naming the original singer does not establish audible vocals.
class SongEvidence {
  const SongEvidence({
    this.arrangements = const {},
    this.vocal = false,
    this.lyrics = false,
  });

  factory SongEvidence.fromMetadata({
    required String description,
    required Iterable<String> tags,
    required Iterable<String> subtitleLabels,
  }) {
    final kinds = <SongVersion>{};
    final desc = description.replaceAll(_book, ' ');
    final prefix = desc.length > 300 ? desc.substring(0, 300) : desc;
    for (final sentence in prefix.split(RegExp(r'[\n。！!；;]'))) {
      final field = sentence.trim();
      if (_descriptionArrangement.hasMatch(field)) {
        kinds.addAll(_instrumentalKinds(field));
      }
    }

    var explicitVocal = _metadataVocal.hasMatch(prefix);
    var lyricHint = _lyricsClue.hasMatch(prefix);
    for (final raw in tags) {
      final tag = raw.trim();
      if (_metadataVocal.hasMatch(tag)) explicitVocal = true;
      if (_lyricsClue.hasMatch(tag)) lyricHint = true;
      for (final entry in _fullVersion.entries) {
        if (entry.key.isInstrumental && entry.value.hasMatch(tag)) {
          kinds.add(entry.key);
        }
      }
    }
    if (kinds.length > 1) kinds.remove(SongVersion.instrumental);
    lyricHint |= subtitleLabels.any(_lyricSubtitle.hasMatch);
    return SongEvidence(
      arrangements: Set.unmodifiable(kinds),
      vocal: kinds.isEmpty && explicitVocal,
      lyrics: kinds.isEmpty && lyricHint,
    );
  }

  final Set<SongVersion> arrangements;
  final bool vocal;
  final bool lyrics;

  SongDisplay applyTo(SongDisplay song) {
    if (arrangements.isEmpty) return song;
    final versions = <SongVersion>{...song.versions, ...arrangements};
    if (versions.any(
      (version) =>
          version.isInstrumental && version != SongVersion.instrumental,
    )) {
      versions.remove(SongVersion.instrumental);
    }
    _resolveVersionConflicts(versions);
    return SongDisplay(song.title, song.performer, song.uploader, versions);
  }
}

final _descriptionArrangement = RegExp(
  r'^(?:(?:本(?:视频|片|期|版|音频)|这是|這是|本次)(?:是|为|為|用的是)?\s*)?'
  r'(?:[纯純]音[乐樂]|[纯純]伴奏|伴奏版|[无無](?:人[声聲]|主唱)|'
  r'[钢鋼]琴(?:[独獨]奏|演奏|版)|(?:吉他)?指[弹彈]|消音版)|'
  r'(?:[纯純]音[乐樂]版|[无無]人[声聲]|仅(?:伴奏|[钢鋼]琴)|只(?:有)?伴奏)',
);
final _metadataVocal = RegExp(
  r'(?:^|[\n。！!；;，,（(【\s])(?:'
  r'(?:本(?:视频|片|版|音频)(?:是|为|含))?(?:[带帶]人[声聲]|含人[声聲]|原版人[声聲]|人[声聲]版|真唱)|'
  r'原唱演唱|原唱人[声聲]|vocal version|with vocals)'
  r'(?=[\s。！!，,：:；;）)】]|$)',
  caseSensitive: false,
);
final _lyricSubtitle = RegExp(r'歌[词詞]|lyrics?', caseSensitive: false);

final _extraVersions = <SongVersion, String>{
  SongVersion.original: r'原唱(?:版)?|原版录音|original(?: (?:version|recording))?',
  SongVersion.cover: r'(?:(?:ai|AI)\s*)?翻唱(?:版)?|cover(?: version)?',
  SongVersion.live:
      r'[现現][场場](?:版|实录|實錄)?|live(?:\s*(?:版|ver\.?|version|at\s+.+|in\s+.+))?',
  SongVersion.instrumental: _instrumentalVersion,
  SongVersion.accompaniment: _accompanimentVersion,
  SongVersion.piano: _pianoVersion,
  SongVersion.fingerstyle: _fingerstyleVersion,
  SongVersion.remix: r'混音(?:版)?|remix(?: version)?',
};
final _fullVersion = {
  for (final entry in _extraVersions.entries)
    entry.key: RegExp('^(?:${entry.value})\$', caseSensitive: false),
};
final _versionTail = RegExp(
  '(?:\\s*[-–—|｜:：]\\s*|\\s+)(${_extraVersions.values.join('|')})\$',
  caseSensitive: false,
);
final _leadingVersion = RegExp(
  '^(?:${_extraVersions.values.join('|')})\\s*[:：]',
  caseSensitive: false,
);
final _promo = RegExp(
  r'^(?:(?:官方\s*)?(?:mv|pv|m/v|music video|音乐录影带|音樂錄影帶)(?:\s*(?:版|完整版))?|'
  r'(?:official\s+)?(?:music video|audio|lyric(?:s)? video)|'
  r'官方[发發]布|首[发發]|完整版|正片|字幕版|高[清畫画][质質]?|中字|双语字幕|雙語字幕|'
  r'(?:(?:(?:4k|8k)(?:修[复復]|珍藏|高清)?|hi[ -]?res|flac|hifi|杜比|无损(?:音质)?|無損(?:音質)?|超清|高音[质質]|60fps|120fps)\s*[/+&｜| -]?\s*)+)$',
  caseSensitive: false,
);
final _suffixPromo = RegExp(
  r'\s*(?:[-–—|｜:：]\s*|\s+)(?:official\s+(?:music video|video|audio)|官方\s*MV|hi[ -]?res|flac|无损(?:音质)?|無損(?:音質)?)$',
  caseSensitive: false,
);
final _brackets = [
  RegExp(r'【([^【】]*)】'),
  RegExp(r'〖([^〖〗]*)〗'),
  RegExp(r'\[([^\[\]]*)\]'),
  RegExp(r'（([^（）]*)）'),
  RegExp(r'\(([^()]*)\)'),
  RegExp(r'「([^「」]*)」'),
  RegExp(r'〔([^〔〕]*)〕'),
];

// Keep the aliases small and explicit rather than guessing that a Latin word
// or a short Chinese phrase must be a performer's name.
const _performers = <String, List<String>>{
  '周杰伦': ['周杰倫', 'Jay Chou'],
  '林俊杰': ['林俊傑', 'JJ Lin'],
  '刘德华': ['劉德華', 'Andy Lau'],
  '陈奕迅': ['陳奕迅', 'Eason Chan'],
  '张学友': ['張學友', 'Jacky Cheung'],
  '张惠妹': ['張惠妹', 'A-Mei'],
  '邓紫棋': ['鄧紫棋', 'G.E.M.'],
  '蔡依林': ['Jolin Tsai'],
  '萧敬腾': ['蕭敬騰', 'Jam Hsiao'],
  '李荣浩': ['李榮浩'],
  '薛之谦': ['薛之謙'],
  '梁静茹': ['梁靜茹'],
  '孙燕姿': ['孫燕姿'],
  '王菲': ['Faye Wong'],
  '周深': ['Charlie Zhou'],
  '汪苏泷': ['汪蘇瀧'],
  '毛不易': [],
  '黄子弘凡': ['黃子弘凡'],
  '鹿晗': [],
  '郁可唯': [],
  '宝石Gem': ['寶石Gem', '宝石老舅'],
  '南征北战NZBZ': ['南征北戰NZBZ'],
  '五月天': ['Mayday'],
  '苏打绿': ['蘇打綠', 'Sodagreen'],
  '告五人': [],
  'Beyond': [],
  'BY2': [],
  'Tank': [],
  'A-Lin': ['黄丽玲', '黃麗玲'],
  '动力火车': ['動力火車'],
  '逃跑计划': ['逃跑計劃'],
  'Taylor Swift': ['霉霉', '泰勒斯威夫特'],
  'Adele': ['阿黛尔', '阿黛兒'],
  'The Weeknd': ['威肯'],
  'Ed Sheeran': ['黄老板', '黃老闆'],
  'Billie Eilish': ['碧梨'],
  'Coldplay': ['酷玩乐队', '酷玩樂團', '酷玩'],
  'Eminem': ['姆爷', '姆爺'],
  'Lady Gaga': [],
  'Linkin Park': ['林肯公园', '林肯公園'],
  'Bruno Mars': ['火星哥'],
  'Michael Jackson': ['迈克尔杰克逊', '麥可傑克森'],
};

String songTextKey(String value) =>
    value.trim().toLowerCase().replaceAll(_spaces, ' ');

final _performerByKey = {
  for (final entry in _performers.entries)
    for (final name in [entry.key, ...entry.value])
      songTextKey(name): entry.key,
};
final _queryAliases = _performerByKey.keys.toList()
  ..sort((a, b) => b.length.compareTo(a.length));

String performerKey(String name) =>
    songTextKey(_performerByKey[songTextKey(name)] ?? name);

final _hanName = RegExp(r'^[\u3400-\u9fff]{2,4}$');
const _surnames =
    '赵錢钱孫孙李周吳吴鄭郑王馮冯陳陈蔣蒋沈韓韩楊杨朱秦許许何呂吕張张孔曹嚴严華华魏陶姜戚謝谢鄒邹喻柏竇窦蘇苏潘葛彭郎魯鲁韋韦馬马苗方俞任袁柳鮑鲍史唐費费薛雷賀贺倪湯汤殷羅罗畢毕郝鄔邬安樂乐于傅皮卞齊齐康伍余顧顾孟黃黄蕭萧肖尹姚邵汪祁毛狄戴宋祝龐庞范董梁杜阮藍蓝閔闵席季麻賈贾路婁娄江童顏颜郭盛林鍾钟徐邱駱骆高夏蔡田胡凌霍虞萬万柯盧卢莫房解應应宗丁宣鄧邓單单洪包左石崔吉龔龚程邢裴陸陆劉刘白廖譚谭熊金曾葉叶龐鹿郁羽容';
final _notNames = RegExp(
  r'歌|曲|合[集輯]|演唱|翻唱|现场|現場|音[质質樂乐]|乐器|樂器|吉他|钢琴|鋼琴|原声|原聲|官方|[视频視頻]',
  caseSensitive: false,
);

String? _artistCandidate(
  String input,
  String uploader, {
  bool allowHan = false,
}) {
  var name = input.replaceAll(_edge, '').trim();
  for (final pattern in _brackets) {
    final match = pattern.firstMatch(name);
    if (match != null && match.start == 0 && match.end == name.length) {
      name = match[1]!.trim();
      break;
    }
  }
  name = name.replaceFirst(_credit, '').replaceAll(_edge, '').trim();
  if (name.isEmpty || name.length > 60) return null;
  final parts = name.split(_collab);
  final names = <String>[];
  for (final part in parts) {
    final spelling = part.trim();
    final key = songTextKey(spelling);
    if (_performerByKey.containsKey(key) ||
        (key.isNotEmpty && key == songTextKey(uploader)) ||
        (allowHan &&
            _hanName.hasMatch(spelling) &&
            spelling.length <= 3 &&
            !_notNames.hasMatch(spelling) &&
            _surnames.contains(spelling[0]))) {
      if (!names.any(
        (value) => performerKey(value) == performerKey(spelling),
      )) {
        names.add(spelling);
      }
    } else {
      return null;
    }
  }
  return names.isEmpty ? null : names.join(' & ');
}

final _descriptionSeparator = RegExp(r'\s*[|｜丨—–！!；;。]\s*|\s+-\s+');
final _creditBoundary = RegExp(r'[\s:：|｜丨—–!！,，。；;（(【]');
final _knownCreditTail = RegExp(
  r'^(?:官方\s*mv|原版\s*mv|\d{4}年?|现场版?|現場版?|演唱[会會](?:现场|現場)?|巡演|'
  r'完整(?:版|视频)|经典(?:歌曲|金曲)|经典之作)(?:[\s:：,，。！!|｜丨—–（(【]|$)',
  caseSensitive: false,
);
final _namedContext = RegExp(
  r'(?:收[录錄]于|出自|[来來]自|[专專][辑輯]|原[声聲][带帶]|影[视視]剧|[电電]影|电视剧|電視劇)'
  r'\s*[:：]?\s*$',
);
final _playlistWord = RegExp(r'歌[单單]');
final _playlistTag = RegExp(r'[【\[（]\s*歌[单單]\s*[】\]）]');

List<RegExpMatch> _songBooks(String title) {
  final books = _book.allMatches(title).toList();
  if (books.length < 2) return books;
  return [
    for (var i = 0; i < books.length; i++)
      if (!_namedContext.hasMatch(
        title.substring(i == 0 ? 0 : books[i - 1].end, books[i].start),
      ))
        books[i],
  ];
}

String? _creditNearSong(String input, String uploader, {required bool before}) {
  final exact = _artistCandidate(input, uploader, allowHan: true);
  if (exact != null) return exact;

  final fields = input
      .split(_descriptionSeparator)
      .map((part) => part.replaceAll(_edge, '').trim())
      .where((part) => part.isNotEmpty);
  if (fields.isEmpty) return null;
  final adjacent = before ? fields.last : fields.first;
  // Outside a clean credit field, require a known name or the uploader's
  // actual name. A short phrase with a surname is not enough evidence here.
  final adjacentCredit = _artistCandidate(adjacent, uploader);
  if (adjacentCredit != null) return adjacentCredit;

  final key = songTextKey(adjacent);
  for (final alias in _queryAliases) {
    if (before && key.endsWith(alias)) {
      final boundary = key.length - alias.length;
      if (boundary > 0 && _creditBoundary.hasMatch(key[boundary - 1])) {
        final prefix = key.substring(0, boundary).trimRight();
        if (prefix.isEmpty || _credit.hasMatch(prefix)) {
          return adjacent.substring(adjacent.length - alias.length);
        }
      }
    }
    if (key.startsWith(alias) && key.length > alias.length) {
      final tail = key.substring(alias.length).trimLeft();
      if (_knownCreditTail.hasMatch(tail)) {
        return adjacent.substring(0, alias.length);
      }
    }
  }
  return null;
}

(String, String)? _songFromLongFields(List<String> fields, String uploader) {
  if (fields.length < 3) return null;
  final possible = <(String, String)>{};
  for (var i = 0; i + 1 < fields.length; i++) {
    final left = _artistCandidate(fields[i], uploader);
    final right = _artistCandidate(fields[i + 1], uploader);
    // Prefer the conventional artist–song pair. Only try the reverse form
    // when the artist is at the end of the meaningful fields.
    if (left != null && right == null && !_isDescription(fields[i + 1])) {
      possible.add((fields[i + 1], left));
    } else if (right != null &&
        left == null &&
        (i + 2 == fields.length || _isDescription(fields[i + 2])) &&
        !_isDescription(fields[i])) {
      possible.add((fields[i], right));
    }
  }
  return possible.length == 1 ? possible.single : null;
}

final _descriptionField = RegExp(
  r'(?:[0-9]{4}年?|演唱[会會]|巡演|音乐节|音樂節|舞台|回顾|回顧|'
  r'珍藏|高清|字幕|修[复復]|[强強]烈推荐|[经經]典回味|音[质質]|[现現][场場]版)',
  caseSensitive: false,
);

bool _isDescription(String field) =>
    _promo.hasMatch(field) ||
    _concert.hasMatch(field) ||
    _fullVersion.values.any((pattern) => pattern.hasMatch(field)) ||
    _descriptionField.hasMatch(field);

final _attachedVersion = RegExp(
  r'^(?:[\s:：|｜丨—–,，.。!！-]*)([现現][场場](?:版|实录|實錄)|翻唱版|伴奏版|混音版|原唱版)'
  r'(?=$|[\s:：|｜丨—–,，.。!！【（(])',
);

SongDisplay describeTrack(Track track) {
  if (track.pageCount > 1 || track.partTitle?.trim().isNotEmpty == true) {
    return SongDisplay(track.title, null, track.artist.name.trim(), const {});
  }
  return parseSongDisplay(track.title, uploader: track.artist.name);
}

SongDisplay parseSongDisplay(String raw, {String uploader = ''}) {
  final versions = _instrumentalKinds(raw);
  final name = uploader.trim();
  var working = raw.trim().replaceAll(_spaces, ' ');
  for (final pattern in _brackets) {
    working = working.replaceAllMapped(pattern, (match) {
      final tag = match.group(1)!.trim();
      if (_promo.hasMatch(tag)) return ' ';
      if (_concert.hasMatch(tag)) {
        versions.add(SongVersion.live);
        return ' ';
      }
      for (final entry in _fullVersion.entries) {
        if (entry.value.hasMatch(tag)) {
          versions.add(entry.key);
          return ' ';
        }
      }
      // In cover titles, this credits the source rather than the performer.
      if (_trailingCredit.hasMatch(tag) && tag.contains(RegExp(r'[:：]'))) {
        return ' ';
      }
      return match[0]!;
    }).trim();
  }
  final leading = _leadingVersion.firstMatch(working);
  if (leading != null) {
    _rememberVersion(
      leading[0]!.replaceFirst(RegExp(r'\s*[:：]$'), ''),
      versions,
    );
    working = working.substring(leading.end).trim();
  }
  while (working.isNotEmpty) {
    final trimmed = working.replaceFirst(_suffixPromo, '').trim();
    if (trimmed != working) {
      working = trimmed;
      continue;
    }
    final trailing = _versionTail.firstMatch(working);
    if (trailing == null) break;
    final tag = trailing[1]!;
    final candidateTitle = working.substring(0, trailing.start).trim();
    final isExplicitLive =
        tag.toLowerCase() == 'live' &&
        (_book.hasMatch(candidateTitle) ||
            RegExp(r'[\u3400-\u9fff]$').hasMatch(candidateTitle));
    // Plain words such as "Under Cover" and "To Live" can be song names.
    if (RegExp(
          r'^(?:cover|original|live|instrumental|remix)$',
          caseSensitive: false,
        ).hasMatch(tag) &&
        !isExplicitLive &&
        !RegExp(r'[-–—|｜:：]').hasMatch(
          working.substring(trailing.start, trailing.end - tag.length),
        )) {
      break;
    }
    _rememberVersion(tag, versions);
    working = working.substring(0, trailing.start).trim();
  }

  _resolveVersionConflicts(versions);
  working = working.replaceAll(_edge, '').replaceAll(_spaces, ' ').trim();
  final books = _songBooks(working);
  if (books.length == 1 ||
      (books.length == 2 && _soundtrack.hasMatch(working))) {
    final book = books.last;
    final title = (book[1] ?? book[2]!).trim();
    final before = working.substring(0, book.start);
    var after = working.substring(book.end);
    final attached = _attachedVersion.firstMatch(after);
    if (attached != null) {
      _rememberVersion(attached[1]!, versions);
      after = after.substring(attached.end);
    }
    final singer =
        _creditNearSong(before, name, before: true) ??
        _creditNearSong(after, name, before: false);
    _resolveVersionConflicts(versions);
    if (title.isNotEmpty) {
      return SongDisplay(title, singer, name, versions);
    }
  }

  final fields = working
      .split(_split)
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  if (fields.length == 2) {
    final left = _artistCandidate(fields.first, name, allowHan: true);
    final right = _artistCandidate(fields.last, name, allowHan: true);
    if ((left == null) != (right == null)) {
      _resolveVersionConflicts(versions);
      return SongDisplay(
        left != null ? fields.last : fields.first,
        left ?? right,
        name,
        versions,
      );
    }
  }
  if (_songFromLongFields(fields, name) case (final title, final artist)) {
    for (final field in fields) {
      if (field != title && field != artist) {
        _rememberVersion(field, versions);
        if (_concert.hasMatch(field)) versions.add(SongVersion.live);
      }
    }
    _resolveVersionConflicts(versions);
    return SongDisplay(title, artist, name, versions);
  }
  final bracketed = _bracketedArtist.firstMatch(working);
  if (bracketed != null) {
    final artist = _artistCandidate(
      (bracketed[1] ?? bracketed[2] ?? bracketed[3])!,
      name,
    );
    if (artist != null) {
      return SongDisplay(bracketed[4]!.trim(), artist, name, versions);
    }
  }

  final key = songTextKey(working);
  for (final alias in _queryAliases) {
    if (key.startsWith('$alias ')) {
      return SongDisplay(
        working.substring(alias.length).trim(),
        working.substring(0, alias.length),
        name,
        versions,
      );
    }
    if (key.endsWith(' $alias')) {
      final cut = working.length - alias.length;
      return SongDisplay(
        working.substring(0, cut).trim(),
        working.substring(cut),
        name,
        versions,
      );
    }
  }
  return SongDisplay(working.isEmpty ? raw : working, null, name, versions);
}

void _resolveVersionConflicts(Set<SongVersion> versions) {
  if (versions.contains(SongVersion.cover) ||
      versions.contains(SongVersion.remix) ||
      versions.any((version) => version.isInstrumental)) {
    versions.remove(SongVersion.original);
  }
}

void _rememberVersion(String tag, Set<SongVersion> versions) {
  for (final entry in _fullVersion.entries) {
    if (entry.value.hasMatch(tag.trim())) versions.add(entry.key);
  }
}

final _compilationDuration = BigInt.from(12 * 60);
final _noise = RegExp(
  r'(?:[歌曲音樂乐]合[集輯]|[【\[（]合[集輯][】\]）]|金曲串[烧燒]|串[烧燒]|'
  r'多首连播|多首連播|\d+\s*首(?:歌|金曲|[连連]播|合集)|全程回放|全[场場](?:高清|实录|實錄|回放)|'
  r'乐评盘点|樂評盤點|歌曲[赏賞]析|音[乐樂]教程|吉他教学|吉他教學|[钢鋼]琴教学|鋼琴教學|'
  r'ai\s*(?:翻唱|cover)|演唱[会會]\s*(?:talk|[闲閒]聊)|(?:片段|试听|試聽)[】\]）)]?$)',
  caseSensitive: false,
);

/// Applies only to recommendations and keyword results, never saved tracks,
/// BV lookup or collection contents.
bool isSingleSongCandidate(Track track) {
  if (track.pageCount > 1 || track.durationSecs >= _compilationDuration) {
    return false;
  }
  final raw = track.title.trim();
  if (raw.isEmpty) return false;
  // Ignore genre/format words inside the actual song name, e.g. 《歌单》.
  final outside = raw.replaceAll(_book, '');
  if (_noise.hasMatch(outside) || _playlistTag.hasMatch(outside)) return false;
  final books = _songBooks(raw);
  if (books.isEmpty && _playlistWord.hasMatch(outside)) return false;
  return books.length < 2 ||
      (books.length == 2 && _soundtrack.hasMatch(outside));
}

final _chartCreditJoiners = RegExp(r'[\s\u3000|｜丨:：·–—（）()【】\[\]-]+');

/// With both names known, a glued title such as 周杰伦晴天 can be split
/// without inferring a performer from unrelated words elsewhere in a title.
SongDisplay recoverChartCredit(
  SongDisplay song, {
  required String expectedTitle,
  required String performer,
}) {
  if (song.performer case final credit?) {
    final expected = songTextKey(expectedTitle);
    final actual = songTextKey(song.title);
    final correctArtist = credit
        .split(_collab)
        .any((name) => performerKey(name) == performerKey(performer));
    if (correctArtist &&
        !song.versions.any((version) => version.isInstrumental) &&
        expected.isNotEmpty &&
        actual.startsWith(expected) &&
        actual.length > expected.length) {
      final suffix = actual.substring(expected.length).trim();
      if (RegExp(r'^[「『“【（(]').hasMatch(suffix) &&
          _lyricsClue.hasMatch(suffix)) {
        return SongDisplay(expectedTitle, credit, song.uploader, song.versions);
      }
    }
    return song;
  }
  if (song.versions.contains(SongVersion.cover) ||
      song.versions.contains(SongVersion.remix)) {
    return song;
  }
  String compact(String value) =>
      songTextKey(value).replaceAll(_chartCreditJoiners, '');
  final full = compact(song.title);
  final title = compact(expectedTitle);
  if (title.isEmpty) return song;
  final performerIdentity = performerKey(performer);
  for (final alias in [performer, ...?_performers[performer]]) {
    final credit = compact(alias);
    if (credit.isNotEmpty &&
        credit != title &&
        performerKey(alias) == performerIdentity &&
        (full == '$credit$title' || full == '$title$credit')) {
      return SongDisplay(
        expectedTitle,
        performer,
        song.uploader,
        song.versions,
      );
    }
  }
  return song;
}

/// Only constrain a query when it contains a recognized performer or a quoted
/// song title; ordinary keywords keep Bilibili's relevance ranking.
class SongQuery {
  SongQuery(String input) : this._parse(input.trim());

  SongQuery._parse(String input) : this._(input, _queryParts(input));

  SongQuery._(String input, (String?, String?) parts)
    : performer = parts.$1,
      title = parts.$2,
      request = parts.$1 == null
          ? input
          : [parts.$1, if (parts.$2?.isNotEmpty == true) parts.$2].join(' ');

  final String? performer;
  final String? title;
  final String request;

  bool matches(SongDisplay display) {
    if (performer != null) {
      if (display.performer == null &&
          display.versions.contains(SongVersion.cover)) {
        return false;
      }
      final credited = display.artist.split(_collab);
      if (!credited.any(
        (name) => performerKey(name) == performerKey(performer!),
      )) {
        return false;
      }
    }
    return title == null || songTextKey(display.title) == songTextKey(title!);
  }
}

(String?, String?) _queryParts(String input) {
  final book = _book.firstMatch(input);
  final title = (book?[1] ?? book?[2])?.trim();
  final other =
      (book == null ? input : input.replaceRange(book.start, book.end, ''))
          .trim();
  final normalized = other.replaceAll(_spaces, ' ');
  final key = songTextKey(normalized);
  for (final alias in _queryAliases) {
    if (key == alias) return (_performerByKey[alias], title);
    if (book == null && key.startsWith('$alias ')) {
      return (
        _performerByKey[alias],
        normalized.substring(alias.length).trim(),
      );
    }
    if (book == null && key.endsWith(' $alias')) {
      return (
        _performerByKey[alias],
        normalized.substring(0, normalized.length - alias.length).trim(),
      );
    }
  }
  return (null, title);
}
