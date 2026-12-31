import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'BiliBeats'**
  String get appTitle;

  /// No description provided for @navDiscover.
  ///
  /// In zh, this message translates to:
  /// **'发现'**
  String get navDiscover;

  /// No description provided for @navSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get navSearch;

  /// No description provided for @navLibrary.
  ///
  /// In zh, this message translates to:
  /// **'资料库'**
  String get navLibrary;

  /// No description provided for @navProfile.
  ///
  /// In zh, this message translates to:
  /// **'个人中心'**
  String get navProfile;

  /// No description provided for @navSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get navSettings;

  /// No description provided for @searchPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'搜索歌曲、歌手或粘贴 BV 号'**
  String get searchPlaceholder;

  /// No description provided for @clearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清除搜索'**
  String get clearSearch;

  /// No description provided for @themeToggleTooltip.
  ///
  /// In zh, this message translates to:
  /// **'切换浅色/深色外观'**
  String get themeToggleTooltip;

  /// No description provided for @themeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get themeSystem;

  /// No description provided for @localeToggleTooltip.
  ///
  /// In zh, this message translates to:
  /// **'切换界面语言'**
  String get localeToggleTooltip;

  /// No description provided for @localeToggleLabel.
  ///
  /// In zh, this message translates to:
  /// **'EN'**
  String get localeToggleLabel;

  /// No description provided for @localeZh.
  ///
  /// In zh, this message translates to:
  /// **'简体中文'**
  String get localeZh;

  /// No description provided for @localeEn.
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get localeEn;

  /// No description provided for @localeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get localeSystem;

  /// No description provided for @loginButton.
  ///
  /// In zh, this message translates to:
  /// **'登录哔哩哔哩'**
  String get loginButton;

  /// No description provided for @profileGuest.
  ///
  /// In zh, this message translates to:
  /// **'未登录'**
  String get profileGuest;

  /// No description provided for @profileLoggedIn.
  ///
  /// In zh, this message translates to:
  /// **'已登录'**
  String get profileLoggedIn;

  /// No description provided for @profileDegraded.
  ///
  /// In zh, this message translates to:
  /// **'登录状态受限'**
  String get profileDegraded;

  /// No description provided for @close.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get confirm;

  /// No description provided for @retry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In zh, this message translates to:
  /// **'加载中…'**
  String get loading;

  /// No description provided for @emptyPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'即将在此呈现'**
  String get emptyPlaceholder;

  /// No description provided for @playerNoTrack.
  ///
  /// In zh, this message translates to:
  /// **'未在播放'**
  String get playerNoTrack;

  /// No description provided for @playerNoArtist.
  ///
  /// In zh, this message translates to:
  /// **'从搜索或资料库选择曲目'**
  String get playerNoArtist;

  /// No description provided for @playerPlay.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get playerPlay;

  /// No description provided for @playerPause.
  ///
  /// In zh, this message translates to:
  /// **'暂停'**
  String get playerPause;

  /// No description provided for @playerPrevious.
  ///
  /// In zh, this message translates to:
  /// **'上一首'**
  String get playerPrevious;

  /// No description provided for @playerNext.
  ///
  /// In zh, this message translates to:
  /// **'下一首'**
  String get playerNext;

  /// No description provided for @playerLike.
  ///
  /// In zh, this message translates to:
  /// **'喜欢'**
  String get playerLike;

  /// No description provided for @playerUnlike.
  ///
  /// In zh, this message translates to:
  /// **'取消喜欢'**
  String get playerUnlike;

  /// No description provided for @playerVolume.
  ///
  /// In zh, this message translates to:
  /// **'音量'**
  String get playerVolume;

  /// No description provided for @playerMute.
  ///
  /// In zh, this message translates to:
  /// **'静音'**
  String get playerMute;

  /// No description provided for @playerUnmute.
  ///
  /// In zh, this message translates to:
  /// **'取消静音'**
  String get playerUnmute;

  /// No description provided for @playerSeek.
  ///
  /// In zh, this message translates to:
  /// **'播放进度'**
  String get playerSeek;

  /// No description provided for @playerLyrics.
  ///
  /// In zh, this message translates to:
  /// **'歌词'**
  String get playerLyrics;

  /// No description provided for @playerQueue.
  ///
  /// In zh, this message translates to:
  /// **'播放队列'**
  String get playerQueue;

  /// No description provided for @playModeSequential.
  ///
  /// In zh, this message translates to:
  /// **'顺序播放'**
  String get playModeSequential;

  /// No description provided for @playModeLoopAll.
  ///
  /// In zh, this message translates to:
  /// **'列表循环'**
  String get playModeLoopAll;

  /// No description provided for @playModeLoopOne.
  ///
  /// In zh, this message translates to:
  /// **'单曲循环'**
  String get playModeLoopOne;

  /// No description provided for @playModeShuffle.
  ///
  /// In zh, this message translates to:
  /// **'随机播放'**
  String get playModeShuffle;

  /// No description provided for @queueTitle.
  ///
  /// In zh, this message translates to:
  /// **'播放队列'**
  String get queueTitle;

  /// No description provided for @queueCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 首'**
  String queueCount(int count);

  /// No description provided for @queueEmpty.
  ///
  /// In zh, this message translates to:
  /// **'播放队列为空'**
  String get queueEmpty;

  /// No description provided for @queueEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'播放歌曲或将其加入队列后在此管理'**
  String get queueEmptyHint;

  /// No description provided for @queueClear.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get queueClear;

  /// No description provided for @queueClearTitle.
  ///
  /// In zh, this message translates to:
  /// **'清空播放队列？'**
  String get queueClearTitle;

  /// No description provided for @queueClearMessage.
  ///
  /// In zh, this message translates to:
  /// **'队列中的曲目将全部移除，资料库和歌单不受影响。'**
  String get queueClearMessage;

  /// No description provided for @queueRemoveItem.
  ///
  /// In zh, this message translates to:
  /// **'移除'**
  String get queueRemoveItem;

  /// No description provided for @queueNowPlaying.
  ///
  /// In zh, this message translates to:
  /// **'正在播放'**
  String get queueNowPlaying;

  /// No description provided for @searchTitle.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get searchTitle;

  /// No description provided for @searchSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'发现哔哩哔哩音乐、翻唱与分 P 合集'**
  String get searchSubtitle;

  /// No description provided for @searchSubmit.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get searchSubmit;

  /// No description provided for @searchEmpty.
  ///
  /// In zh, this message translates to:
  /// **'输入关键词或 BV 号开始聆听'**
  String get searchEmpty;

  /// No description provided for @searchNoResults.
  ///
  /// In zh, this message translates to:
  /// **'未找到相关曲目'**
  String get searchNoResults;

  /// No description provided for @searchResultsCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 条结果'**
  String searchResultsCount(int count);

  /// No description provided for @searchBvidDetected.
  ///
  /// In zh, this message translates to:
  /// **'已识别 BV 号，正在查询分 P 信息'**
  String get searchBvidDetected;

  /// No description provided for @searchDirectLabel.
  ///
  /// In zh, this message translates to:
  /// **'直达视频'**
  String get searchDirectLabel;

  /// No description provided for @searchVersionOriginal.
  ///
  /// In zh, this message translates to:
  /// **'原唱'**
  String get searchVersionOriginal;

  /// No description provided for @searchVersionCover.
  ///
  /// In zh, this message translates to:
  /// **'翻唱'**
  String get searchVersionCover;

  /// No description provided for @searchVersionLive.
  ///
  /// In zh, this message translates to:
  /// **'现场版'**
  String get searchVersionLive;

  /// No description provided for @searchVersionInstrumental.
  ///
  /// In zh, this message translates to:
  /// **'纯音乐'**
  String get searchVersionInstrumental;

  /// No description provided for @searchVersionAccompaniment.
  ///
  /// In zh, this message translates to:
  /// **'伴奏'**
  String get searchVersionAccompaniment;

  /// No description provided for @searchVersionPiano.
  ///
  /// In zh, this message translates to:
  /// **'钢琴'**
  String get searchVersionPiano;

  /// No description provided for @searchVersionFingerstyle.
  ///
  /// In zh, this message translates to:
  /// **'指弹'**
  String get searchVersionFingerstyle;

  /// No description provided for @searchVersionRemix.
  ///
  /// In zh, this message translates to:
  /// **'混音'**
  String get searchVersionRemix;

  /// No description provided for @searchPartCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 分 P'**
  String searchPartCount(int count);

  /// No description provided for @searchLookupPages.
  ///
  /// In zh, this message translates to:
  /// **'分 P 列表'**
  String get searchLookupPages;

  /// No description provided for @searchPageItem.
  ///
  /// In zh, this message translates to:
  /// **'P{index} · {title}'**
  String searchPageItem(int index, String title);

  /// No description provided for @searchLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get searchLoadMore;

  /// No description provided for @searchPlayAll.
  ///
  /// In zh, this message translates to:
  /// **'播放全部'**
  String get searchPlayAll;

  /// No description provided for @searchPlayNext.
  ///
  /// In zh, this message translates to:
  /// **'下一首播放'**
  String get searchPlayNext;

  /// No description provided for @searchAddToQueue.
  ///
  /// In zh, this message translates to:
  /// **'加入队列'**
  String get searchAddToQueue;

  /// No description provided for @searchError.
  ///
  /// In zh, this message translates to:
  /// **'搜索失败，请稍后重试'**
  String get searchError;

  /// No description provided for @searchTabVideos.
  ///
  /// In zh, this message translates to:
  /// **'视频音乐'**
  String get searchTabVideos;

  /// No description provided for @searchTabCollections.
  ///
  /// In zh, this message translates to:
  /// **'UP 合集/多 P'**
  String get searchTabCollections;

  /// No description provided for @searchTabLocal.
  ///
  /// In zh, this message translates to:
  /// **'本地曲库'**
  String get searchTabLocal;

  /// No description provided for @searchCollectionsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'输入关键词搜索 UP 合集或多 P 视频'**
  String get searchCollectionsEmpty;

  /// No description provided for @searchCollectionsNoResults.
  ///
  /// In zh, this message translates to:
  /// **'未找到相关合集'**
  String get searchCollectionsNoResults;

  /// No description provided for @searchCollectionsCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 个合集'**
  String searchCollectionsCount(int count);

  /// No description provided for @searchCollectionKindSeason.
  ///
  /// In zh, this message translates to:
  /// **'合集'**
  String get searchCollectionKindSeason;

  /// No description provided for @searchCollectionKindMultiP.
  ///
  /// In zh, this message translates to:
  /// **'多 P'**
  String get searchCollectionKindMultiP;

  /// No description provided for @searchCollectionTrackCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 首'**
  String searchCollectionTrackCount(int count);

  /// No description provided for @searchCollectionSave.
  ///
  /// In zh, this message translates to:
  /// **'收藏合集'**
  String get searchCollectionSave;

  /// No description provided for @searchCollectionSaved.
  ///
  /// In zh, this message translates to:
  /// **'已收藏'**
  String get searchCollectionSaved;

  /// No description provided for @searchCollectionExpand.
  ///
  /// In zh, this message translates to:
  /// **'展开曲目'**
  String get searchCollectionExpand;

  /// No description provided for @searchCollectionCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起曲目'**
  String get searchCollectionCollapse;

  /// No description provided for @searchCollectionEmptyTracks.
  ///
  /// In zh, this message translates to:
  /// **'该合集暂无可播放曲目'**
  String get searchCollectionEmptyTracks;

  /// No description provided for @searchLocalHint.
  ///
  /// In zh, this message translates to:
  /// **'即时筛选喜欢、最近播放与自定义歌单中的歌曲、UP 主或 BV 号'**
  String get searchLocalHint;

  /// No description provided for @searchLocalEmpty.
  ///
  /// In zh, this message translates to:
  /// **'输入关键词即时筛选本地曲库'**
  String get searchLocalEmpty;

  /// No description provided for @searchLocalNoResults.
  ///
  /// In zh, this message translates to:
  /// **'本地曲库中未找到匹配曲目'**
  String get searchLocalNoResults;

  /// No description provided for @searchLocalPartialError.
  ///
  /// In zh, this message translates to:
  /// **'部分本地曲库加载失败：{detail}'**
  String searchLocalPartialError(String detail);

  /// No description provided for @searchLocalCount.
  ///
  /// In zh, this message translates to:
  /// **'匹配 {count} 首曲目'**
  String searchLocalCount(int count);

  /// No description provided for @searchLocalClear.
  ///
  /// In zh, this message translates to:
  /// **'清除筛选'**
  String get searchLocalClear;

  /// No description provided for @discoverTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现音乐'**
  String get discoverTitle;

  /// No description provided for @discoverSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'热门榜单、音乐区推荐与无限漫游'**
  String get discoverSubtitle;

  /// No description provided for @discoverRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get discoverRefresh;

  /// No description provided for @discoverRoamingTitle.
  ///
  /// In zh, this message translates to:
  /// **'无限漫游'**
  String get discoverRoamingTitle;

  /// No description provided for @discoverRoamingSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'基于当前曲目或精选种子，源源不断发现相似好歌'**
  String get discoverRoamingSubtitle;

  /// No description provided for @discoverRoamingSeedLabel.
  ///
  /// In zh, this message translates to:
  /// **'当前种子：{title}'**
  String discoverRoamingSeedLabel(String title);

  /// No description provided for @discoverRoamingStart.
  ///
  /// In zh, this message translates to:
  /// **'开启漫游'**
  String get discoverRoamingStart;

  /// No description provided for @discoverRoamingStarting.
  ///
  /// In zh, this message translates to:
  /// **'正在开启…'**
  String get discoverRoamingStarting;

  /// No description provided for @discoverRoamingStarted.
  ///
  /// In zh, this message translates to:
  /// **'已为你加入 {count} 首漫游推荐'**
  String discoverRoamingStarted(int count);

  /// No description provided for @discoverRoamingEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂未找到新的漫游推荐'**
  String get discoverRoamingEmpty;

  /// No description provided for @discoverRoamFromTrack.
  ///
  /// In zh, this message translates to:
  /// **'以此曲开启漫游'**
  String get discoverRoamFromTrack;

  /// No description provided for @discoverToplistTitle.
  ///
  /// In zh, this message translates to:
  /// **'热歌榜'**
  String get discoverToplistTitle;

  /// No description provided for @discoverToplistEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无榜单曲目'**
  String get discoverToplistEmpty;

  /// No description provided for @discoverRegionTitle.
  ///
  /// In zh, this message translates to:
  /// **'音乐区推荐'**
  String get discoverRegionTitle;

  /// No description provided for @discoverRegionEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无推荐曲目'**
  String get discoverRegionEmpty;

  /// No description provided for @discoverPlayAll.
  ///
  /// In zh, this message translates to:
  /// **'播放全部'**
  String get discoverPlayAll;

  /// No description provided for @discoverLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get discoverLoadMore;

  /// No description provided for @libraryTitle.
  ///
  /// In zh, this message translates to:
  /// **'资料库'**
  String get libraryTitle;

  /// No description provided for @libraryLikedTab.
  ///
  /// In zh, this message translates to:
  /// **'我喜欢的音乐'**
  String get libraryLikedTab;

  /// No description provided for @libraryPlaylistsTab.
  ///
  /// In zh, this message translates to:
  /// **'歌单'**
  String get libraryPlaylistsTab;

  /// No description provided for @libraryCollectionsTab.
  ///
  /// In zh, this message translates to:
  /// **'合集'**
  String get libraryCollectionsTab;

  /// No description provided for @libraryFavsTab.
  ///
  /// In zh, this message translates to:
  /// **'收藏夹'**
  String get libraryFavsTab;

  /// No description provided for @libraryRecentTab.
  ///
  /// In zh, this message translates to:
  /// **'最近播放'**
  String get libraryRecentTab;

  /// No description provided for @libraryLikedEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有喜欢的歌曲'**
  String get libraryLikedEmpty;

  /// No description provided for @libraryLikedEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'点击播放器上的爱心图标收藏曲目'**
  String get libraryLikedEmptyHint;

  /// No description provided for @libraryRecentEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无播放记录'**
  String get libraryRecentEmpty;

  /// No description provided for @libraryRecentEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'开始播放后将在此记录最近听过的歌曲'**
  String get libraryRecentEmptyHint;

  /// No description provided for @libraryPlayAll.
  ///
  /// In zh, this message translates to:
  /// **'播放全部'**
  String get libraryPlayAll;

  /// No description provided for @libraryRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get libraryRefresh;

  /// No description provided for @libraryTrackCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 首曲目'**
  String libraryTrackCount(int count);

  /// No description provided for @libraryPlaylistNew.
  ///
  /// In zh, this message translates to:
  /// **'新建歌单'**
  String get libraryPlaylistNew;

  /// No description provided for @libraryPlaylistNewTitle.
  ///
  /// In zh, this message translates to:
  /// **'新建歌单'**
  String get libraryPlaylistNewTitle;

  /// No description provided for @libraryPlaylistRename.
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get libraryPlaylistRename;

  /// No description provided for @libraryPlaylistRenameTitle.
  ///
  /// In zh, this message translates to:
  /// **'重命名歌单'**
  String get libraryPlaylistRenameTitle;

  /// No description provided for @libraryPlaylistDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get libraryPlaylistDelete;

  /// No description provided for @libraryPlaylistDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除歌单'**
  String get libraryPlaylistDeleteTitle;

  /// No description provided for @libraryPlaylistDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定要删除歌单「{name}」吗？其中的曲目记录将被移除，此操作无法撤销。'**
  String libraryPlaylistDeleteConfirm(String name);

  /// No description provided for @libraryPlaylistNameLabel.
  ///
  /// In zh, this message translates to:
  /// **'歌单名称'**
  String get libraryPlaylistNameLabel;

  /// No description provided for @libraryPlaylistNameHint.
  ///
  /// In zh, this message translates to:
  /// **'输入歌单名称'**
  String get libraryPlaylistNameHint;

  /// No description provided for @libraryPlaylistNameEmpty.
  ///
  /// In zh, this message translates to:
  /// **'歌单名称不能为空'**
  String get libraryPlaylistNameEmpty;

  /// No description provided for @libraryPlaylistCreateButton.
  ///
  /// In zh, this message translates to:
  /// **'创建'**
  String get libraryPlaylistCreateButton;

  /// No description provided for @libraryPlaylistSaveButton.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get libraryPlaylistSaveButton;

  /// No description provided for @libraryPlaylistEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有自定义歌单'**
  String get libraryPlaylistEmpty;

  /// No description provided for @libraryPlaylistEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'点击「新建歌单」创建你的第一个歌单'**
  String get libraryPlaylistEmptyHint;

  /// No description provided for @libraryPlaylistTracksEmpty.
  ///
  /// In zh, this message translates to:
  /// **'歌单暂无曲目'**
  String get libraryPlaylistTracksEmpty;

  /// No description provided for @libraryPlaylistTracksEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'在搜索、发现或资料库中点击「加入歌单」添加歌曲'**
  String get libraryPlaylistTracksEmptyHint;

  /// No description provided for @libraryPlaylistSelectHint.
  ///
  /// In zh, this message translates to:
  /// **'选择一个歌单查看曲目'**
  String get libraryPlaylistSelectHint;

  /// No description provided for @libraryPlaylistRemoveTrack.
  ///
  /// In zh, this message translates to:
  /// **'移出歌单'**
  String get libraryPlaylistRemoveTrack;

  /// No description provided for @libraryPlaylistMoveTrack.
  ///
  /// In zh, this message translates to:
  /// **'移动到歌单'**
  String get libraryPlaylistMoveTrack;

  /// No description provided for @libraryPlaylistCreated.
  ///
  /// In zh, this message translates to:
  /// **'已创建歌单「{name}」'**
  String libraryPlaylistCreated(String name);

  /// No description provided for @libraryPlaylistRenamed.
  ///
  /// In zh, this message translates to:
  /// **'已重命名为「{name}」'**
  String libraryPlaylistRenamed(String name);

  /// No description provided for @libraryPlaylistDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已删除歌单「{name}」'**
  String libraryPlaylistDeleted(String name);

  /// No description provided for @libraryPlaylistTrackRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已从歌单移除'**
  String get libraryPlaylistTrackRemoved;

  /// No description provided for @playlistAddAction.
  ///
  /// In zh, this message translates to:
  /// **'加入歌单'**
  String get playlistAddAction;

  /// No description provided for @playlistAddDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加到歌单'**
  String get playlistAddDialogTitle;

  /// No description provided for @playlistMoveDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'移动到其他歌单'**
  String get playlistMoveDialogTitle;

  /// No description provided for @playlistCreateAndAdd.
  ///
  /// In zh, this message translates to:
  /// **'创建并添加'**
  String get playlistCreateAndAdd;

  /// No description provided for @playlistCreateAndMove.
  ///
  /// In zh, this message translates to:
  /// **'创建并移动'**
  String get playlistCreateAndMove;

  /// No description provided for @playlistAddedToast.
  ///
  /// In zh, this message translates to:
  /// **'已添加到「{name}」'**
  String playlistAddedToast(String name);

  /// No description provided for @playlistAlreadyInToast.
  ///
  /// In zh, this message translates to:
  /// **'曲目已在「{name}」中'**
  String playlistAlreadyInToast(String name);

  /// No description provided for @playlistMovedToast.
  ///
  /// In zh, this message translates to:
  /// **'已移动到「{name}」'**
  String playlistMovedToast(String name);

  /// No description provided for @playlistPickerNoTargets.
  ///
  /// In zh, this message translates to:
  /// **'暂无其他可选歌单，请在下方新建'**
  String get playlistPickerNoTargets;

  /// No description provided for @libraryCollectionsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有收藏的合集'**
  String get libraryCollectionsEmpty;

  /// No description provided for @libraryCollectionsEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'在搜索「UP 合集/多 P」中收藏你喜欢的合集'**
  String get libraryCollectionsEmptyHint;

  /// No description provided for @libraryCollectionUnsave.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get libraryCollectionUnsave;

  /// No description provided for @libraryCollectionUnsavedToast.
  ///
  /// In zh, this message translates to:
  /// **'已取消收藏合集'**
  String get libraryCollectionUnsavedToast;

  /// No description provided for @libraryCollectionCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 个合集'**
  String libraryCollectionCount(int count);

  /// No description provided for @libraryFavsLoginTitle.
  ///
  /// In zh, this message translates to:
  /// **'登录以查看 B 站收藏夹'**
  String get libraryFavsLoginTitle;

  /// No description provided for @libraryFavsLoginHint.
  ///
  /// In zh, this message translates to:
  /// **'使用哔哩哔哩账号扫码登录后，可同步浏览你的收藏夹与追更合集'**
  String get libraryFavsLoginHint;

  /// No description provided for @libraryFavsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无收藏夹'**
  String get libraryFavsEmpty;

  /// No description provided for @libraryFavsEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'你的 B 站账号下暂未创建公开或可访问的收藏夹'**
  String get libraryFavsEmptyHint;

  /// No description provided for @libraryFavsItemsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'该收藏夹暂无内容'**
  String get libraryFavsItemsEmpty;

  /// No description provided for @libraryFavsSeasonBadge.
  ///
  /// In zh, this message translates to:
  /// **'合集'**
  String get libraryFavsSeasonBadge;

  /// No description provided for @libraryFavsFolderBadge.
  ///
  /// In zh, this message translates to:
  /// **'收藏夹'**
  String get libraryFavsFolderBadge;

  /// No description provided for @libraryFavsFolderCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 个收藏夹'**
  String libraryFavsFolderCount(int count);

  /// No description provided for @libraryFavsLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'加载更多'**
  String get libraryFavsLoadMore;

  /// No description provided for @libraryFavsSelectHint.
  ///
  /// In zh, this message translates to:
  /// **'选择一个收藏夹查看内容'**
  String get libraryFavsSelectHint;

  /// No description provided for @authTitle.
  ///
  /// In zh, this message translates to:
  /// **'扫码登录'**
  String get authTitle;

  /// No description provided for @authScanPrompt.
  ///
  /// In zh, this message translates to:
  /// **'请使用哔哩哔哩手机客户端扫描二维码登录'**
  String get authScanPrompt;

  /// No description provided for @authGeneratingQr.
  ///
  /// In zh, this message translates to:
  /// **'正在生成二维码…'**
  String get authGeneratingQr;

  /// No description provided for @authQrLoadError.
  ///
  /// In zh, this message translates to:
  /// **'无法获取二维码，请重试'**
  String get authQrLoadError;

  /// No description provided for @authStatusWaiting.
  ///
  /// In zh, this message translates to:
  /// **'等待扫码…'**
  String get authStatusWaiting;

  /// No description provided for @authStatusScanned.
  ///
  /// In zh, this message translates to:
  /// **'已扫码，请在手机上确认登录'**
  String get authStatusScanned;

  /// No description provided for @authStatusSuccess.
  ///
  /// In zh, this message translates to:
  /// **'登录成功'**
  String get authStatusSuccess;

  /// No description provided for @authStatusExpired.
  ///
  /// In zh, this message translates to:
  /// **'二维码已过期，请刷新重试'**
  String get authStatusExpired;

  /// No description provided for @authStatusUnknown.
  ///
  /// In zh, this message translates to:
  /// **'状态未知，请重试或刷新二维码'**
  String get authStatusUnknown;

  /// No description provided for @authRefreshQr.
  ///
  /// In zh, this message translates to:
  /// **'刷新二维码'**
  String get authRefreshQr;

  /// No description provided for @authLogout.
  ///
  /// In zh, this message translates to:
  /// **'退出登录'**
  String get authLogout;

  /// No description provided for @authAccountSection.
  ///
  /// In zh, this message translates to:
  /// **'账号'**
  String get authAccountSection;

  /// No description provided for @authLoggedInAs.
  ///
  /// In zh, this message translates to:
  /// **'已登录：{name}'**
  String authLoggedInAs(String name);

  /// No description provided for @authUidLabel.
  ///
  /// In zh, this message translates to:
  /// **'UID：{uid}'**
  String authUidLabel(String uid);

  /// No description provided for @authNotLoggedIn.
  ///
  /// In zh, this message translates to:
  /// **'未登录，登录可解锁更高音质与账号同步'**
  String get authNotLoggedIn;

  /// No description provided for @authDegradedNotice.
  ///
  /// In zh, this message translates to:
  /// **'凭据读取受限，当前处于降级模式'**
  String get authDegradedNotice;

  /// No description provided for @authTabQr.
  ///
  /// In zh, this message translates to:
  /// **'二维码登录'**
  String get authTabQr;

  /// No description provided for @authTabSms.
  ///
  /// In zh, this message translates to:
  /// **'短信登录'**
  String get authTabSms;

  /// No description provided for @authSmsPrompt.
  ///
  /// In zh, this message translates to:
  /// **'使用绑定的手机号完成人机验证并接收短信验证码'**
  String get authSmsPrompt;

  /// No description provided for @authSmsCountryLabel.
  ///
  /// In zh, this message translates to:
  /// **'区号'**
  String get authSmsCountryLabel;

  /// No description provided for @authSmsCountryHint.
  ///
  /// In zh, this message translates to:
  /// **'86'**
  String get authSmsCountryHint;

  /// No description provided for @authSmsPhoneLabel.
  ///
  /// In zh, this message translates to:
  /// **'手机号'**
  String get authSmsPhoneLabel;

  /// No description provided for @authSmsPhoneHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入手机号'**
  String get authSmsPhoneHint;

  /// No description provided for @authSmsSendButton.
  ///
  /// In zh, this message translates to:
  /// **'验证并发送短信'**
  String get authSmsSendButton;

  /// No description provided for @authSmsSending.
  ///
  /// In zh, this message translates to:
  /// **'正在发送…'**
  String get authSmsSending;

  /// No description provided for @authSmsVerifying.
  ///
  /// In zh, this message translates to:
  /// **'请在浏览器完成验证…'**
  String get authSmsVerifying;

  /// No description provided for @authSmsResendCountdown.
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒后重发'**
  String authSmsResendCountdown(int seconds);

  /// No description provided for @authSmsCodeLabel.
  ///
  /// In zh, this message translates to:
  /// **'短信验证码'**
  String get authSmsCodeLabel;

  /// No description provided for @authSmsCodeHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入验证码'**
  String get authSmsCodeHint;

  /// No description provided for @authSmsSubmitButton.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get authSmsSubmitButton;

  /// No description provided for @authSmsCodeSent.
  ///
  /// In zh, this message translates to:
  /// **'验证码已发送，请查收短信'**
  String get authSmsCodeSent;

  /// No description provided for @authSmsPhoneRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的区号和手机号'**
  String get authSmsPhoneRequired;

  /// No description provided for @authSmsCodeRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入短信验证码'**
  String get authSmsCodeRequired;

  /// No description provided for @authSmsNeedSendFirst.
  ///
  /// In zh, this message translates to:
  /// **'请先点击「验证并发送短信」'**
  String get authSmsNeedSendFirst;

  /// No description provided for @authSmsSendError.
  ///
  /// In zh, this message translates to:
  /// **'发送验证码失败，请重试'**
  String get authSmsSendError;

  /// No description provided for @authSmsLoginError.
  ///
  /// In zh, this message translates to:
  /// **'短信登录失败，请检查验证码后重试'**
  String get authSmsLoginError;

  /// No description provided for @profileTitle.
  ///
  /// In zh, this message translates to:
  /// **'个人中心'**
  String get profileTitle;

  /// No description provided for @profileSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'听歌统计、时段分布与我的榜单'**
  String get profileSubtitle;

  /// No description provided for @profileRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get profileRefresh;

  /// No description provided for @profileTotalTime.
  ///
  /// In zh, this message translates to:
  /// **'累计听歌时长'**
  String get profileTotalTime;

  /// No description provided for @profileTotalPlays.
  ///
  /// In zh, this message translates to:
  /// **'累计播放次数'**
  String get profileTotalPlays;

  /// No description provided for @profileUniqueTracks.
  ///
  /// In zh, this message translates to:
  /// **'听过曲目'**
  String get profileUniqueTracks;

  /// No description provided for @profileDurationHoursMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{hours} 小时 {minutes} 分钟'**
  String profileDurationHoursMinutes(int hours, int minutes);

  /// No description provided for @profileDurationMinutes.
  ///
  /// In zh, this message translates to:
  /// **'{minutes} 分钟'**
  String profileDurationMinutes(int minutes);

  /// No description provided for @profileDurationLessThanMinute.
  ///
  /// In zh, this message translates to:
  /// **'不足 1 分钟'**
  String get profileDurationLessThanMinute;

  /// No description provided for @profileWeeklyActivityTitle.
  ///
  /// In zh, this message translates to:
  /// **'近 7 天活跃度'**
  String get profileWeeklyActivityTitle;

  /// No description provided for @profileWeekdayMon.
  ///
  /// In zh, this message translates to:
  /// **'周一'**
  String get profileWeekdayMon;

  /// No description provided for @profileWeekdayTue.
  ///
  /// In zh, this message translates to:
  /// **'周二'**
  String get profileWeekdayTue;

  /// No description provided for @profileWeekdayWed.
  ///
  /// In zh, this message translates to:
  /// **'周三'**
  String get profileWeekdayWed;

  /// No description provided for @profileWeekdayThu.
  ///
  /// In zh, this message translates to:
  /// **'周四'**
  String get profileWeekdayThu;

  /// No description provided for @profileWeekdayFri.
  ///
  /// In zh, this message translates to:
  /// **'周五'**
  String get profileWeekdayFri;

  /// No description provided for @profileWeekdaySat.
  ///
  /// In zh, this message translates to:
  /// **'周六'**
  String get profileWeekdaySat;

  /// No description provided for @profileWeekdaySun.
  ///
  /// In zh, this message translates to:
  /// **'周日'**
  String get profileWeekdaySun;

  /// No description provided for @profileTimeDistTitle.
  ///
  /// In zh, this message translates to:
  /// **'听歌时段分布'**
  String get profileTimeDistTitle;

  /// No description provided for @profileTimeMorning.
  ///
  /// In zh, this message translates to:
  /// **'清晨 (5–10)'**
  String get profileTimeMorning;

  /// No description provided for @profileTimeDay.
  ///
  /// In zh, this message translates to:
  /// **'白天 (11–17)'**
  String get profileTimeDay;

  /// No description provided for @profileTimeEvening.
  ///
  /// In zh, this message translates to:
  /// **'傍晚 (18–21)'**
  String get profileTimeEvening;

  /// No description provided for @profileTimeNight.
  ///
  /// In zh, this message translates to:
  /// **'夜晚 (22–4)'**
  String get profileTimeNight;

  /// No description provided for @profileAnnualTagsTitle.
  ///
  /// In zh, this message translates to:
  /// **'年度听歌标签'**
  String get profileAnnualTagsTitle;

  /// No description provided for @profileWeeklyTopTab.
  ///
  /// In zh, this message translates to:
  /// **'本周 Top 10'**
  String get profileWeeklyTopTab;

  /// No description provided for @profileAllTimeTopTab.
  ///
  /// In zh, this message translates to:
  /// **'历史 Top 100'**
  String get profileAllTimeTopTab;

  /// No description provided for @profilePlayAll.
  ///
  /// In zh, this message translates to:
  /// **'播放全部'**
  String get profilePlayAll;

  /// No description provided for @profilePlayCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 次'**
  String profilePlayCount(int count);

  /// No description provided for @profileTopEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无上榜曲目'**
  String get profileTopEmpty;

  /// No description provided for @profileEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有听歌统计'**
  String get profileEmptyTitle;

  /// No description provided for @profileEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'播放几首歌曲后，你的专属听歌报告和榜单将在这里生成'**
  String get profileEmptyHint;

  /// No description provided for @profileLoadError.
  ///
  /// In zh, this message translates to:
  /// **'无法加载听歌统计'**
  String get profileLoadError;

  /// No description provided for @profileTagLateNight.
  ///
  /// In zh, this message translates to:
  /// **'深夜循环派'**
  String get profileTagLateNight;

  /// No description provided for @profileTagMorningVibe.
  ///
  /// In zh, this message translates to:
  /// **'早安元气党'**
  String get profileTagMorningVibe;

  /// No description provided for @profileTagAfternoonChill.
  ///
  /// In zh, this message translates to:
  /// **'午后摸鱼听众'**
  String get profileTagAfternoonChill;

  /// No description provided for @profileTagEveningImmerse.
  ///
  /// In zh, this message translates to:
  /// **'夜幕沉浸派'**
  String get profileTagEveningImmerse;

  /// No description provided for @profileTagSingleLoop.
  ///
  /// In zh, this message translates to:
  /// **'单曲循环死忠粉'**
  String get profileTagSingleLoop;

  /// No description provided for @profileTagExplorer.
  ///
  /// In zh, this message translates to:
  /// **'宝藏音乐探索家'**
  String get profileTagExplorer;

  /// No description provided for @profileTagFocusedTaste.
  ///
  /// In zh, this message translates to:
  /// **'品味专一听众'**
  String get profileTagFocusedTaste;

  /// No description provided for @profileTagHeadphonePro.
  ///
  /// In zh, this message translates to:
  /// **'年度耳机焊死达人'**
  String get profileTagHeadphonePro;

  /// No description provided for @profileTagHeavyListener.
  ///
  /// In zh, this message translates to:
  /// **'重度音乐依赖'**
  String get profileTagHeavyListener;

  /// No description provided for @profileTagRegularListener.
  ///
  /// In zh, this message translates to:
  /// **'旋律常客'**
  String get profileTagRegularListener;

  /// No description provided for @profileTagNewListener.
  ///
  /// In zh, this message translates to:
  /// **'初入乐海'**
  String get profileTagNewListener;

  /// No description provided for @profileTagTopFan.
  ///
  /// In zh, this message translates to:
  /// **'{artist}头号粉丝'**
  String profileTagTopFan(String artist);

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settingsTitle;

  /// No description provided for @settingsAppearanceSection.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get settingsAppearanceSection;

  /// No description provided for @settingsThemeLabel.
  ///
  /// In zh, this message translates to:
  /// **'主题模式'**
  String get settingsThemeLabel;

  /// No description provided for @settingsLocaleLabel.
  ///
  /// In zh, this message translates to:
  /// **'界面语言'**
  String get settingsLocaleLabel;

  /// No description provided for @settingsMotionLabel.
  ///
  /// In zh, this message translates to:
  /// **'动态背景'**
  String get settingsMotionLabel;

  /// No description provided for @settingsMotionImmersive.
  ///
  /// In zh, this message translates to:
  /// **'沉浸流光'**
  String get settingsMotionImmersive;

  /// No description provided for @settingsMotionStandard.
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get settingsMotionStandard;

  /// No description provided for @settingsMotionReduced.
  ///
  /// In zh, this message translates to:
  /// **'减弱动态'**
  String get settingsMotionReduced;

  /// No description provided for @settingsAudioSection.
  ///
  /// In zh, this message translates to:
  /// **'音频'**
  String get settingsAudioSection;

  /// No description provided for @settingsQualityLabel.
  ///
  /// In zh, this message translates to:
  /// **'首选音质'**
  String get settingsQualityLabel;

  /// No description provided for @settingsQualityStandard.
  ///
  /// In zh, this message translates to:
  /// **'标准'**
  String get settingsQualityStandard;

  /// No description provided for @settingsQualityHigh.
  ///
  /// In zh, this message translates to:
  /// **'高品质'**
  String get settingsQualityHigh;

  /// No description provided for @settingsQualityHiRes.
  ///
  /// In zh, this message translates to:
  /// **'Hi-Res 无损'**
  String get settingsQualityHiRes;

  /// No description provided for @settingsPlaybackSection.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get settingsPlaybackSection;

  /// No description provided for @settingsDefaultPlayModeLabel.
  ///
  /// In zh, this message translates to:
  /// **'默认播放模式'**
  String get settingsDefaultPlayModeLabel;

  /// No description provided for @settingsAboutSection.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get settingsAboutSection;

  /// No description provided for @settingsAboutDescription.
  ///
  /// In zh, this message translates to:
  /// **'优雅的哔哩哔哩桌面音乐播放器'**
  String get settingsAboutDescription;

  /// No description provided for @settingsVersionLabel.
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get settingsVersionLabel;

  /// No description provided for @lyricsTitle.
  ///
  /// In zh, this message translates to:
  /// **'歌词'**
  String get lyricsTitle;

  /// No description provided for @lyricsCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起歌词'**
  String get lyricsCollapse;

  /// No description provided for @lyricsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无歌词'**
  String get lyricsEmpty;

  /// No description provided for @lyricsEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'当前曲目尚未匹配到时间轴歌词'**
  String get lyricsEmptyHint;

  /// No description provided for @lyricsLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在获取歌词…'**
  String get lyricsLoading;

  /// No description provided for @lyricsSourceLabel.
  ///
  /// In zh, this message translates to:
  /// **'来源：{source}'**
  String lyricsSourceLabel(String source);

  /// No description provided for @lyricsNoTrack.
  ///
  /// In zh, this message translates to:
  /// **'播放一首歌曲以查看同步歌词'**
  String get lyricsNoTrack;

  /// No description provided for @lyricsTranslationLabel.
  ///
  /// In zh, this message translates to:
  /// **'译文'**
  String get lyricsTranslationLabel;

  /// No description provided for @lyricsShowTranslation.
  ///
  /// In zh, this message translates to:
  /// **'显示译文'**
  String get lyricsShowTranslation;

  /// No description provided for @lyricsHideTranslation.
  ///
  /// In zh, this message translates to:
  /// **'隐藏译文'**
  String get lyricsHideTranslation;

  /// No description provided for @lyricsInstrumentalHint.
  ///
  /// In zh, this message translates to:
  /// **'纯音乐或暂无同步歌词'**
  String get lyricsInstrumentalHint;

  /// No description provided for @toastDismiss.
  ///
  /// In zh, this message translates to:
  /// **'关闭提示'**
  String get toastDismiss;

  /// No description provided for @toastQueueEnd.
  ///
  /// In zh, this message translates to:
  /// **'已到队列末尾'**
  String get toastQueueEnd;

  /// No description provided for @toastLoginProfileFetchFailed.
  ///
  /// In zh, this message translates to:
  /// **'登录成功，但获取用户信息失败：{detail}'**
  String toastLoginProfileFetchFailed(String detail);

  /// No description provided for @toastCredentialStoreUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'凭据存储不可用：{detail}'**
  String toastCredentialStoreUnavailable(String detail);

  /// No description provided for @toastSessionRestoreFailed.
  ///
  /// In zh, this message translates to:
  /// **'恢复登录状态失败：{detail}'**
  String toastSessionRestoreFailed(String detail);

  /// No description provided for @toastAutoAdvanceFailed.
  ///
  /// In zh, this message translates to:
  /// **'自动切歌失败：{detail}'**
  String toastAutoAdvanceFailed(String detail);

  /// No description provided for @toastConsecutiveErrorsStopped.
  ///
  /// In zh, this message translates to:
  /// **'连续 {count} 首播放失败，已停止自动切歌：{detail}'**
  String toastConsecutiveErrorsStopped(int count, String detail);

  /// No description provided for @toastTrackSkippedOnError.
  ///
  /// In zh, this message translates to:
  /// **'播放失败，已跳过：{detail}'**
  String toastTrackSkippedOnError(String detail);

  /// No description provided for @toastSkipFailed.
  ///
  /// In zh, this message translates to:
  /// **'跳过失败：{detail}'**
  String toastSkipFailed(String detail);

  /// No description provided for @toastPlaybackFailed.
  ///
  /// In zh, this message translates to:
  /// **'播放失败：{detail}'**
  String toastPlaybackFailed(String detail);

  /// No description provided for @errorGeneric.
  ///
  /// In zh, this message translates to:
  /// **'操作未能完成，请重试'**
  String get errorGeneric;

  /// No description provided for @errorWithDetail.
  ///
  /// In zh, this message translates to:
  /// **'操作失败：{message}'**
  String errorWithDetail(String message);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
