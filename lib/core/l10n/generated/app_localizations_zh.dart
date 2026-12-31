// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'BiliBeats';

  @override
  String get navDiscover => '发现';

  @override
  String get navSearch => '搜索';

  @override
  String get navLibrary => '资料库';

  @override
  String get navProfile => '个人中心';

  @override
  String get navSettings => '设置';

  @override
  String get searchPlaceholder => '搜索歌曲、歌手或粘贴 BV 号';

  @override
  String get clearSearch => '清除搜索';

  @override
  String get themeToggleTooltip => '切换浅色/深色外观';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get localeToggleTooltip => '切换界面语言';

  @override
  String get localeToggleLabel => 'EN';

  @override
  String get localeZh => '简体中文';

  @override
  String get localeEn => 'English';

  @override
  String get localeSystem => '跟随系统';

  @override
  String get loginButton => '登录哔哩哔哩';

  @override
  String get profileGuest => '未登录';

  @override
  String get profileLoggedIn => '已登录';

  @override
  String get profileDegraded => '登录状态受限';

  @override
  String get close => '关闭';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确认';

  @override
  String get retry => '重试';

  @override
  String get loading => '加载中…';

  @override
  String get emptyPlaceholder => '即将在此呈现';

  @override
  String get playerNoTrack => '未在播放';

  @override
  String get playerNoArtist => '从搜索或资料库选择曲目';

  @override
  String get playerPlay => '播放';

  @override
  String get playerPause => '暂停';

  @override
  String get playerPrevious => '上一首';

  @override
  String get playerNext => '下一首';

  @override
  String get playerLike => '喜欢';

  @override
  String get playerUnlike => '取消喜欢';

  @override
  String get playerVolume => '音量';

  @override
  String get playerMute => '静音';

  @override
  String get playerUnmute => '取消静音';

  @override
  String get playerSeek => '播放进度';

  @override
  String get playerLyrics => '歌词';

  @override
  String get playerQueue => '播放队列';

  @override
  String get playModeSequential => '顺序播放';

  @override
  String get playModeLoopAll => '列表循环';

  @override
  String get playModeLoopOne => '单曲循环';

  @override
  String get playModeShuffle => '随机播放';

  @override
  String get queueTitle => '播放队列';

  @override
  String queueCount(int count) {
    return '$count 首';
  }

  @override
  String get queueEmpty => '播放队列为空';

  @override
  String get queueEmptyHint => '播放歌曲或将其加入队列后在此管理';

  @override
  String get queueClear => '清空';

  @override
  String get queueClearTitle => '清空播放队列？';

  @override
  String get queueClearMessage => '队列中的曲目将全部移除，资料库和歌单不受影响。';

  @override
  String get queueRemoveItem => '移除';

  @override
  String get queueNowPlaying => '正在播放';

  @override
  String get searchTitle => '搜索';

  @override
  String get searchSubtitle => '发现哔哩哔哩音乐、翻唱与分 P 合集';

  @override
  String get searchSubmit => '搜索';

  @override
  String get searchEmpty => '输入关键词或 BV 号开始聆听';

  @override
  String get searchNoResults => '未找到相关曲目';

  @override
  String searchResultsCount(int count) {
    return '共 $count 条结果';
  }

  @override
  String get searchBvidDetected => '已识别 BV 号，正在查询分 P 信息';

  @override
  String get searchDirectLabel => '直达视频';

  @override
  String searchPartCount(int count) {
    return '$count 分 P';
  }

  @override
  String get searchLookupPages => '分 P 列表';

  @override
  String searchPageItem(int index, String title) {
    return 'P$index · $title';
  }

  @override
  String get searchLoadMore => '加载更多';

  @override
  String get searchPlayAll => '播放全部';

  @override
  String get searchPlayNext => '下一首播放';

  @override
  String get searchAddToQueue => '加入队列';

  @override
  String get searchError => '搜索失败，请稍后重试';

  @override
  String get searchTabVideos => '视频音乐';

  @override
  String get searchTabCollections => 'UP 合集/多 P';

  @override
  String get searchTabLocal => '本地曲库';

  @override
  String get searchCollectionsEmpty => '输入关键词搜索 UP 合集或多 P 视频';

  @override
  String get searchCollectionsNoResults => '未找到相关合集';

  @override
  String searchCollectionsCount(int count) {
    return '共 $count 个合集';
  }

  @override
  String get searchCollectionKindSeason => '合集';

  @override
  String get searchCollectionKindMultiP => '多 P';

  @override
  String searchCollectionTrackCount(int count) {
    return '$count 首';
  }

  @override
  String get searchCollectionSave => '收藏合集';

  @override
  String get searchCollectionSaved => '已收藏';

  @override
  String get searchCollectionExpand => '展开曲目';

  @override
  String get searchCollectionCollapse => '收起曲目';

  @override
  String get searchCollectionEmptyTracks => '该合集暂无可播放曲目';

  @override
  String get searchLocalHint => '即时筛选喜欢、最近播放与自定义歌单中的歌曲、UP 主或 BV 号';

  @override
  String get searchLocalEmpty => '输入关键词即时筛选本地曲库';

  @override
  String get searchLocalNoResults => '本地曲库中未找到匹配曲目';

  @override
  String searchLocalPartialError(String detail) {
    return '部分本地曲库加载失败：$detail';
  }

  @override
  String searchLocalCount(int count) {
    return '匹配 $count 首曲目';
  }

  @override
  String get searchLocalClear => '清除筛选';

  @override
  String get discoverTitle => '发现音乐';

  @override
  String get discoverSubtitle => '热门榜单、音乐区推荐与无限漫游';

  @override
  String get discoverRefresh => '刷新';

  @override
  String get discoverRoamingTitle => '无限漫游';

  @override
  String get discoverRoamingSubtitle => '基于当前曲目或精选种子，源源不断发现相似好歌';

  @override
  String discoverRoamingSeedLabel(String title) {
    return '当前种子：$title';
  }

  @override
  String get discoverRoamingStart => '开启漫游';

  @override
  String get discoverRoamingStarting => '正在开启…';

  @override
  String discoverRoamingStarted(int count) {
    return '已为你加入 $count 首漫游推荐';
  }

  @override
  String get discoverRoamingEmpty => '暂未找到新的漫游推荐';

  @override
  String get discoverRoamFromTrack => '以此曲开启漫游';

  @override
  String get discoverToplistTitle => '热歌榜';

  @override
  String get discoverToplistEmpty => '暂无榜单曲目';

  @override
  String get discoverRegionTitle => '音乐区推荐';

  @override
  String get discoverRegionEmpty => '暂无推荐曲目';

  @override
  String get discoverPlayAll => '播放全部';

  @override
  String get discoverLoadMore => '加载更多';

  @override
  String get libraryTitle => '资料库';

  @override
  String get libraryLikedTab => '我喜欢的音乐';

  @override
  String get libraryPlaylistsTab => '歌单';

  @override
  String get libraryCollectionsTab => '合集';

  @override
  String get libraryFavsTab => '收藏夹';

  @override
  String get libraryRecentTab => '最近播放';

  @override
  String get libraryLikedEmpty => '还没有喜欢的歌曲';

  @override
  String get libraryLikedEmptyHint => '点击播放器上的爱心图标收藏曲目';

  @override
  String get libraryRecentEmpty => '暂无播放记录';

  @override
  String get libraryRecentEmptyHint => '开始播放后将在此记录最近听过的歌曲';

  @override
  String get libraryPlayAll => '播放全部';

  @override
  String get libraryRefresh => '刷新';

  @override
  String libraryTrackCount(int count) {
    return '$count 首曲目';
  }

  @override
  String get libraryPlaylistNew => '新建歌单';

  @override
  String get libraryPlaylistNewTitle => '新建歌单';

  @override
  String get libraryPlaylistRename => '重命名';

  @override
  String get libraryPlaylistRenameTitle => '重命名歌单';

  @override
  String get libraryPlaylistDelete => '删除';

  @override
  String get libraryPlaylistDeleteTitle => '删除歌单';

  @override
  String libraryPlaylistDeleteConfirm(String name) {
    return '确定要删除歌单「$name」吗？其中的曲目记录将被移除，此操作无法撤销。';
  }

  @override
  String get libraryPlaylistNameLabel => '歌单名称';

  @override
  String get libraryPlaylistNameHint => '输入歌单名称';

  @override
  String get libraryPlaylistNameEmpty => '歌单名称不能为空';

  @override
  String get libraryPlaylistCreateButton => '创建';

  @override
  String get libraryPlaylistSaveButton => '保存';

  @override
  String get libraryPlaylistEmpty => '还没有自定义歌单';

  @override
  String get libraryPlaylistEmptyHint => '点击「新建歌单」创建你的第一个歌单';

  @override
  String get libraryPlaylistTracksEmpty => '歌单暂无曲目';

  @override
  String get libraryPlaylistTracksEmptyHint => '在搜索、发现或资料库中点击「加入歌单」添加歌曲';

  @override
  String get libraryPlaylistSelectHint => '选择一个歌单查看曲目';

  @override
  String get libraryPlaylistRemoveTrack => '移出歌单';

  @override
  String get libraryPlaylistMoveTrack => '移动到歌单';

  @override
  String libraryPlaylistCreated(String name) {
    return '已创建歌单「$name」';
  }

  @override
  String libraryPlaylistRenamed(String name) {
    return '已重命名为「$name」';
  }

  @override
  String libraryPlaylistDeleted(String name) {
    return '已删除歌单「$name」';
  }

  @override
  String get libraryPlaylistTrackRemoved => '已从歌单移除';

  @override
  String get playlistAddAction => '加入歌单';

  @override
  String get playlistAddDialogTitle => '添加到歌单';

  @override
  String get playlistMoveDialogTitle => '移动到其他歌单';

  @override
  String get playlistCreateAndAdd => '创建并添加';

  @override
  String get playlistCreateAndMove => '创建并移动';

  @override
  String playlistAddedToast(String name) {
    return '已添加到「$name」';
  }

  @override
  String playlistAlreadyInToast(String name) {
    return '曲目已在「$name」中';
  }

  @override
  String playlistMovedToast(String name) {
    return '已移动到「$name」';
  }

  @override
  String get playlistPickerNoTargets => '暂无其他可选歌单，请在下方新建';

  @override
  String get libraryCollectionsEmpty => '还没有收藏的合集';

  @override
  String get libraryCollectionsEmptyHint => '在搜索「UP 合集/多 P」中收藏你喜欢的合集';

  @override
  String get libraryCollectionUnsave => '取消收藏';

  @override
  String get libraryCollectionUnsavedToast => '已取消收藏合集';

  @override
  String libraryCollectionCount(int count) {
    return '共 $count 个合集';
  }

  @override
  String get libraryFavsLoginTitle => '登录以查看 B 站收藏夹';

  @override
  String get libraryFavsLoginHint => '使用哔哩哔哩账号扫码登录后，可同步浏览你的收藏夹与追更合集';

  @override
  String get libraryFavsEmpty => '暂无收藏夹';

  @override
  String get libraryFavsEmptyHint => '你的 B 站账号下暂未创建公开或可访问的收藏夹';

  @override
  String get libraryFavsItemsEmpty => '该收藏夹暂无内容';

  @override
  String get libraryFavsSeasonBadge => '合集';

  @override
  String get libraryFavsFolderBadge => '收藏夹';

  @override
  String libraryFavsFolderCount(int count) {
    return '共 $count 个收藏夹';
  }

  @override
  String get libraryFavsLoadMore => '加载更多';

  @override
  String get libraryFavsSelectHint => '选择一个收藏夹查看内容';

  @override
  String get authTitle => '扫码登录';

  @override
  String get authScanPrompt => '请使用哔哩哔哩手机客户端扫描二维码登录';

  @override
  String get authGeneratingQr => '正在生成二维码…';

  @override
  String get authQrLoadError => '无法获取二维码，请重试';

  @override
  String get authStatusWaiting => '等待扫码…';

  @override
  String get authStatusScanned => '已扫码，请在手机上确认登录';

  @override
  String get authStatusSuccess => '登录成功';

  @override
  String get authStatusExpired => '二维码已过期，请刷新重试';

  @override
  String get authStatusUnknown => '状态未知，请重试或刷新二维码';

  @override
  String get authRefreshQr => '刷新二维码';

  @override
  String get authLogout => '退出登录';

  @override
  String get authAccountSection => '账号';

  @override
  String authLoggedInAs(String name) {
    return '已登录：$name';
  }

  @override
  String authUidLabel(String uid) {
    return 'UID：$uid';
  }

  @override
  String get authNotLoggedIn => '未登录，登录可解锁更高音质与账号同步';

  @override
  String get authDegradedNotice => '凭据读取受限，当前处于降级模式';

  @override
  String get authTabQr => '二维码登录';

  @override
  String get authTabSms => '短信登录';

  @override
  String get authSmsPrompt => '使用绑定的手机号完成人机验证并接收短信验证码';

  @override
  String get authSmsCountryLabel => '区号';

  @override
  String get authSmsCountryHint => '86';

  @override
  String get authSmsPhoneLabel => '手机号';

  @override
  String get authSmsPhoneHint => '请输入手机号';

  @override
  String get authSmsSendButton => '验证并发送短信';

  @override
  String get authSmsSending => '正在发送…';

  @override
  String get authSmsVerifying => '请在浏览器完成验证…';

  @override
  String authSmsResendCountdown(int seconds) {
    return '$seconds 秒后重发';
  }

  @override
  String get authSmsCodeLabel => '短信验证码';

  @override
  String get authSmsCodeHint => '请输入验证码';

  @override
  String get authSmsSubmitButton => '登录';

  @override
  String get authSmsCodeSent => '验证码已发送，请查收短信';

  @override
  String get authSmsPhoneRequired => '请输入有效的区号和手机号';

  @override
  String get authSmsCodeRequired => '请输入短信验证码';

  @override
  String get authSmsNeedSendFirst => '请先点击「验证并发送短信」';

  @override
  String get authSmsSendError => '发送验证码失败，请重试';

  @override
  String get authSmsLoginError => '短信登录失败，请检查验证码后重试';

  @override
  String get profileTitle => '个人中心';

  @override
  String get profileSubtitle => '听歌统计、时段分布与我的榜单';

  @override
  String get profileRefresh => '刷新';

  @override
  String get profileTotalTime => '累计听歌时长';

  @override
  String get profileTotalPlays => '累计播放次数';

  @override
  String get profileUniqueTracks => '听过曲目';

  @override
  String profileDurationHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String profileDurationMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get profileDurationLessThanMinute => '不足 1 分钟';

  @override
  String get profileWeeklyActivityTitle => '近 7 天活跃度';

  @override
  String get profileWeekdayMon => '周一';

  @override
  String get profileWeekdayTue => '周二';

  @override
  String get profileWeekdayWed => '周三';

  @override
  String get profileWeekdayThu => '周四';

  @override
  String get profileWeekdayFri => '周五';

  @override
  String get profileWeekdaySat => '周六';

  @override
  String get profileWeekdaySun => '周日';

  @override
  String get profileTimeDistTitle => '听歌时段分布';

  @override
  String get profileTimeMorning => '清晨 (5–10)';

  @override
  String get profileTimeDay => '白天 (11–17)';

  @override
  String get profileTimeEvening => '傍晚 (18–21)';

  @override
  String get profileTimeNight => '夜晚 (22–4)';

  @override
  String get profileAnnualTagsTitle => '年度听歌标签';

  @override
  String get profileWeeklyTopTab => '本周 Top 10';

  @override
  String get profileAllTimeTopTab => '历史 Top 100';

  @override
  String get profilePlayAll => '播放全部';

  @override
  String profilePlayCount(int count) {
    return '$count 次';
  }

  @override
  String get profileTopEmpty => '暂无上榜曲目';

  @override
  String get profileEmptyTitle => '还没有听歌统计';

  @override
  String get profileEmptyHint => '播放几首歌曲后，你的专属听歌报告和榜单将在这里生成';

  @override
  String get profileLoadError => '无法加载听歌统计';

  @override
  String get profileTagLateNight => '深夜循环派';

  @override
  String get profileTagMorningVibe => '早安元气党';

  @override
  String get profileTagAfternoonChill => '午后摸鱼听众';

  @override
  String get profileTagEveningImmerse => '夜幕沉浸派';

  @override
  String get profileTagSingleLoop => '单曲循环死忠粉';

  @override
  String get profileTagExplorer => '宝藏音乐探索家';

  @override
  String get profileTagFocusedTaste => '品味专一听众';

  @override
  String get profileTagHeadphonePro => '年度耳机焊死达人';

  @override
  String get profileTagHeavyListener => '重度音乐依赖';

  @override
  String get profileTagRegularListener => '旋律常客';

  @override
  String get profileTagNewListener => '初入乐海';

  @override
  String profileTagTopFan(String artist) {
    return '$artist头号粉丝';
  }

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsAppearanceSection => '外观';

  @override
  String get settingsThemeLabel => '主题模式';

  @override
  String get settingsLocaleLabel => '界面语言';

  @override
  String get settingsMotionLabel => '动态背景';

  @override
  String get settingsMotionImmersive => '沉浸流光';

  @override
  String get settingsMotionStandard => '标准';

  @override
  String get settingsMotionReduced => '减弱动态';

  @override
  String get settingsAudioSection => '音频';

  @override
  String get settingsQualityLabel => '首选音质';

  @override
  String get settingsQualityStandard => '标准';

  @override
  String get settingsQualityHigh => '高品质';

  @override
  String get settingsQualityHiRes => 'Hi-Res 无损';

  @override
  String get settingsPlaybackSection => '播放';

  @override
  String get settingsDefaultPlayModeLabel => '默认播放模式';

  @override
  String get settingsAboutSection => '关于';

  @override
  String get settingsAboutDescription => '优雅的哔哩哔哩桌面音乐播放器';

  @override
  String get settingsVersionLabel => '版本';

  @override
  String get lyricsTitle => '歌词';

  @override
  String get lyricsCollapse => '收起歌词';

  @override
  String get lyricsEmpty => '暂无歌词';

  @override
  String get lyricsEmptyHint => '当前曲目尚未匹配到时间轴歌词';

  @override
  String get lyricsLoading => '正在获取歌词…';

  @override
  String lyricsSourceLabel(String source) {
    return '来源：$source';
  }

  @override
  String get lyricsOffsetLabel => '时间偏移';

  @override
  String lyricsOffsetValue(String value) {
    return '$value ms';
  }

  @override
  String get lyricsOffsetDecrease => '-200ms';

  @override
  String get lyricsOffsetIncrease => '+200ms';

  @override
  String get lyricsOffsetDecreaseTooltip => '延后 200 毫秒';

  @override
  String get lyricsOffsetIncreaseTooltip => '提前 200 毫秒';

  @override
  String get lyricsOffsetResetTooltip => '重置偏移为 0 毫秒';

  @override
  String get lyricsNoTrack => '播放一首歌曲以查看同步歌词';

  @override
  String get lyricsTranslationLabel => '译文';

  @override
  String get lyricsShowTranslation => '显示译文';

  @override
  String get lyricsHideTranslation => '隐藏译文';

  @override
  String get lyricsInstrumentalHint => '纯音乐或暂无同步歌词';

  @override
  String get toastDismiss => '关闭提示';

  @override
  String get toastQueueEnd => '已到队列末尾';

  @override
  String toastLoginProfileFetchFailed(String detail) {
    return '登录成功，但获取用户信息失败：$detail';
  }

  @override
  String toastCredentialStoreUnavailable(String detail) {
    return '凭据存储不可用：$detail';
  }

  @override
  String toastSessionRestoreFailed(String detail) {
    return '恢复登录状态失败：$detail';
  }

  @override
  String toastAutoAdvanceFailed(String detail) {
    return '自动切歌失败：$detail';
  }

  @override
  String toastConsecutiveErrorsStopped(int count, String detail) {
    return '连续 $count 首播放失败，已停止自动切歌：$detail';
  }

  @override
  String toastTrackSkippedOnError(String detail) {
    return '播放失败，已跳过：$detail';
  }

  @override
  String toastSkipFailed(String detail) {
    return '跳过失败：$detail';
  }

  @override
  String toastPlaybackFailed(String detail) {
    return '播放失败：$detail';
  }

  @override
  String get errorGeneric => '操作未能完成，请重试';

  @override
  String errorWithDetail(String message) {
    return '操作失败：$message';
  }
}
