// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'BiliBeats';

  @override
  String get navDiscover => 'Discover';

  @override
  String get navSearch => 'Search';

  @override
  String get navLibrary => 'Library';

  @override
  String get navProfile => 'Profile';

  @override
  String get navSettings => 'Settings';

  @override
  String get searchPlaceholder => 'Search tracks, artists, or paste a BV ID';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get themeToggleTooltip => 'Switch light/dark appearance';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get localeToggleTooltip => 'Switch interface language';

  @override
  String get localeToggleLabel => '中';

  @override
  String get localeZh => '简体中文';

  @override
  String get localeEn => 'English';

  @override
  String get localeSystem => 'System';

  @override
  String get loginButton => 'Sign in to Bilibili';

  @override
  String get profileGuest => 'Guest';

  @override
  String get profileLoggedIn => 'Signed in';

  @override
  String get profileDegraded => 'Session limited';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get retry => 'Retry';

  @override
  String get loading => 'Loading…';

  @override
  String get emptyPlaceholder => 'Coming soon';

  @override
  String get playerNoTrack => 'Not Playing';

  @override
  String get playerNoArtist => 'Choose a track from Search or Library';

  @override
  String get playerPlay => 'Play';

  @override
  String get playerPause => 'Pause';

  @override
  String get playerPrevious => 'Previous';

  @override
  String get playerNext => 'Next';

  @override
  String get playerLike => 'Like';

  @override
  String get playerUnlike => 'Remove from Liked';

  @override
  String get playerVolume => 'Volume';

  @override
  String get playerMute => 'Mute';

  @override
  String get playerUnmute => 'Unmute';

  @override
  String get playerSeek => 'Playback position';

  @override
  String get playerLyrics => 'Lyrics';

  @override
  String get playerQueue => 'Up Next';

  @override
  String get playModeSequential => 'Sequential';

  @override
  String get playModeLoopAll => 'Repeat All';

  @override
  String get playModeLoopOne => 'Repeat One';

  @override
  String get playModeShuffle => 'Shuffle';

  @override
  String get queueTitle => 'Up Next';

  @override
  String queueCount(int count) {
    return '$count tracks';
  }

  @override
  String get queueEmpty => 'Your queue is empty';

  @override
  String get queueEmptyHint =>
      'Play a track or add it to the queue to manage it here';

  @override
  String get queueClear => 'Clear';

  @override
  String get queueClearTitle => 'Clear the play queue?';

  @override
  String get queueClearMessage =>
      'All tracks will be removed from the queue. Your library and playlists won’t change.';

  @override
  String get queueRemoveItem => 'Remove';

  @override
  String get queueNowPlaying => 'Now Playing';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchSubtitle =>
      'Discover Bilibili music, covers, and multi-part videos';

  @override
  String get searchSubmit => 'Search';

  @override
  String get searchEmpty => 'Enter a keyword or BV ID to start listening';

  @override
  String get searchNoResults => 'No matching tracks found';

  @override
  String searchResultsCount(int count) {
    return '$count results';
  }

  @override
  String get searchBvidDetected => 'BV ID detected, fetching video parts';

  @override
  String get searchDirectLabel => 'Direct Video';

  @override
  String searchPartCount(int count) {
    return '$count parts';
  }

  @override
  String get searchLookupPages => 'Video Parts';

  @override
  String searchPageItem(int index, String title) {
    return 'P$index · $title';
  }

  @override
  String get searchLoadMore => 'Load more';

  @override
  String get searchPlayAll => 'Play All';

  @override
  String get searchPlayNext => 'Play Next';

  @override
  String get searchAddToQueue => 'Add to Queue';

  @override
  String get searchError => 'Search failed. Please try again';

  @override
  String get searchTabVideos => 'Videos';

  @override
  String get searchTabCollections => 'UP Collections';

  @override
  String get searchTabLocal => 'Local Library';

  @override
  String get searchCollectionsEmpty =>
      'Enter a keyword to search UP collections and multi-part videos';

  @override
  String get searchCollectionsNoResults => 'No matching collections found';

  @override
  String searchCollectionsCount(int count) {
    return '$count collections';
  }

  @override
  String get searchCollectionKindSeason => 'Season';

  @override
  String get searchCollectionKindMultiP => 'Multi-P';

  @override
  String searchCollectionTrackCount(int count) {
    return '$count tracks';
  }

  @override
  String get searchCollectionSave => 'Save';

  @override
  String get searchCollectionSaved => 'Saved';

  @override
  String get searchCollectionExpand => 'Show tracks';

  @override
  String get searchCollectionCollapse => 'Hide tracks';

  @override
  String get searchCollectionEmptyTracks => 'This collection has no tracks';

  @override
  String get searchLocalHint =>
      'Filter liked, recent, and playlist tracks by title, artist, part, or BV ID';

  @override
  String get searchLocalEmpty => 'Type a keyword to filter your local library';

  @override
  String get searchLocalNoResults => 'No matching tracks in your local library';

  @override
  String searchLocalPartialError(String detail) {
    return 'Some local library sources failed to load: $detail';
  }

  @override
  String searchLocalCount(int count) {
    return '$count matching tracks';
  }

  @override
  String get searchLocalClear => 'Clear filter';

  @override
  String get discoverTitle => 'Discover';

  @override
  String get discoverSubtitle =>
      'Top charts, music picks, and infinite roaming';

  @override
  String get discoverRefresh => 'Refresh';

  @override
  String get discoverRoamingTitle => 'Infinite Roaming';

  @override
  String get discoverRoamingSubtitle =>
      'Keep the music flowing with endless picks seeded from your track or curated charts';

  @override
  String discoverRoamingSeedLabel(String title) {
    return 'Seeded from: $title';
  }

  @override
  String get discoverRoamingStart => 'Start Roaming';

  @override
  String get discoverRoamingStarting => 'Starting…';

  @override
  String discoverRoamingStarted(int count) {
    return 'Added $count roaming tracks to your queue';
  }

  @override
  String get discoverRoamingEmpty => 'No new roaming tracks found';

  @override
  String get discoverRoamFromTrack => 'Roam from this track';

  @override
  String get discoverToplistTitle => 'Hot Charts';

  @override
  String get discoverToplistEmpty => 'No chart tracks available';

  @override
  String get discoverRegionTitle => 'Music Region';

  @override
  String get discoverRegionEmpty => 'No recommendations available';

  @override
  String get discoverPlayAll => 'Play All';

  @override
  String get discoverLoadMore => 'Load more';

  @override
  String get libraryTitle => 'Library';

  @override
  String get libraryLikedTab => 'Liked Songs';

  @override
  String get libraryPlaylistsTab => 'Playlists';

  @override
  String get libraryCollectionsTab => 'Collections';

  @override
  String get libraryFavsTab => 'Favorites';

  @override
  String get libraryRecentTab => 'Recently Played';

  @override
  String get libraryLikedEmpty => 'No liked songs yet';

  @override
  String get libraryLikedEmptyHint =>
      'Click the heart button in the player bar to save favorites';

  @override
  String get libraryRecentEmpty => 'No listening history yet';

  @override
  String get libraryRecentEmptyHint =>
      'Tracks you play will appear here automatically';

  @override
  String get libraryPlayAll => 'Play All';

  @override
  String get libraryRefresh => 'Refresh';

  @override
  String libraryTrackCount(int count) {
    return '$count tracks';
  }

  @override
  String get libraryPlaylistNew => 'New Playlist';

  @override
  String get libraryPlaylistNewTitle => 'Create Playlist';

  @override
  String get libraryPlaylistRename => 'Rename';

  @override
  String get libraryPlaylistRenameTitle => 'Rename Playlist';

  @override
  String get libraryPlaylistDelete => 'Delete';

  @override
  String get libraryPlaylistDeleteTitle => 'Delete Playlist';

  @override
  String libraryPlaylistDeleteConfirm(String name) {
    return 'Delete playlist \"$name\"? Its track entries will be removed and this action cannot be undone.';
  }

  @override
  String get libraryPlaylistNameLabel => 'Playlist name';

  @override
  String get libraryPlaylistNameHint => 'Enter playlist name';

  @override
  String get libraryPlaylistNameEmpty => 'Playlist name cannot be empty';

  @override
  String get libraryPlaylistCreateButton => 'Create';

  @override
  String get libraryPlaylistSaveButton => 'Save';

  @override
  String get libraryPlaylistEmpty => 'No custom playlists yet';

  @override
  String get libraryPlaylistEmptyHint =>
      'Click New Playlist to organize your favorite tracks';

  @override
  String get libraryPlaylistTracksEmpty => 'No tracks in this playlist';

  @override
  String get libraryPlaylistTracksEmptyHint =>
      'Use Add to Playlist from Search, Discover, or Library to add tracks';

  @override
  String get libraryPlaylistSelectHint =>
      'Select a playlist to view its tracks';

  @override
  String get libraryPlaylistRemoveTrack => 'Remove from Playlist';

  @override
  String get libraryPlaylistMoveTrack => 'Move to Playlist';

  @override
  String libraryPlaylistCreated(String name) {
    return 'Created playlist \"$name\"';
  }

  @override
  String libraryPlaylistRenamed(String name) {
    return 'Renamed to \"$name\"';
  }

  @override
  String libraryPlaylistDeleted(String name) {
    return 'Deleted playlist \"$name\"';
  }

  @override
  String get libraryPlaylistTrackRemoved => 'Removed from playlist';

  @override
  String get playlistAddAction => 'Add to Playlist';

  @override
  String get playlistAddDialogTitle => 'Add to Playlist';

  @override
  String get playlistMoveDialogTitle => 'Move to Playlist';

  @override
  String get playlistCreateAndAdd => 'Create & Add';

  @override
  String get playlistCreateAndMove => 'Create & Move';

  @override
  String playlistAddedToast(String name) {
    return 'Added to \"$name\"';
  }

  @override
  String playlistAlreadyInToast(String name) {
    return 'Already in \"$name\"';
  }

  @override
  String playlistMovedToast(String name) {
    return 'Moved to \"$name\"';
  }

  @override
  String get playlistPickerNoTargets =>
      'No other playlists available — create one below';

  @override
  String get libraryCollectionsEmpty => 'No saved collections yet';

  @override
  String get libraryCollectionsEmptyHint =>
      'Save collections from the UP Collections search tab';

  @override
  String get libraryCollectionUnsave => 'Unsave';

  @override
  String get libraryCollectionUnsavedToast => 'Removed from saved collections';

  @override
  String libraryCollectionCount(int count) {
    return '$count collections';
  }

  @override
  String get libraryFavsLoginTitle => 'Sign in to view Bilibili Favorites';

  @override
  String get libraryFavsLoginHint =>
      'Sign in with your Bilibili account to browse your favorite folders and seasons';

  @override
  String get libraryFavsEmpty => 'No favorite folders found';

  @override
  String get libraryFavsEmptyHint =>
      'No accessible favorite folders were found on your account';

  @override
  String get libraryFavsItemsEmpty => 'This folder is empty';

  @override
  String get libraryFavsSeasonBadge => 'Season';

  @override
  String get libraryFavsFolderBadge => 'Folder';

  @override
  String libraryFavsFolderCount(int count) {
    return '$count folders';
  }

  @override
  String get libraryFavsLoadMore => 'Load more';

  @override
  String get libraryFavsSelectHint => 'Select a folder to view its tracks';

  @override
  String get authTitle => 'Sign In with QR Code';

  @override
  String get authScanPrompt => 'Scan this QR code with the Bilibili mobile app';

  @override
  String get authGeneratingQr => 'Generating QR code…';

  @override
  String get authQrLoadError => 'Unable to load QR code. Please try again';

  @override
  String get authStatusWaiting => 'Waiting for scan…';

  @override
  String get authStatusScanned => 'Scanned — confirm sign-in on your phone';

  @override
  String get authStatusSuccess => 'Signed in successfully';

  @override
  String get authStatusExpired => 'QR code expired. Refresh to try again';

  @override
  String get authStatusUnknown =>
      'Status unknown. Please retry or refresh the QR code';

  @override
  String get authRefreshQr => 'Refresh QR';

  @override
  String get authLogout => 'Sign Out';

  @override
  String get authAccountSection => 'Account';

  @override
  String authLoggedInAs(String name) {
    return 'Signed in as $name';
  }

  @override
  String authUidLabel(String uid) {
    return 'UID: $uid';
  }

  @override
  String get authNotLoggedIn =>
      'Not signed in. Sign in to unlock higher audio quality';

  @override
  String get authDegradedNotice =>
      'Credential storage is restricted; running in degraded mode';

  @override
  String get authTabQr => 'QR Code';

  @override
  String get authTabSms => 'SMS Login';

  @override
  String get authSmsPrompt =>
      'Verify your phone number to receive a one-time SMS login code';

  @override
  String get authSmsCountryLabel => 'Country';

  @override
  String get authSmsCountryHint => '86';

  @override
  String get authSmsPhoneLabel => 'Phone number';

  @override
  String get authSmsPhoneHint => 'Enter phone number';

  @override
  String get authSmsSendButton => 'Verify & Send SMS';

  @override
  String get authSmsSending => 'Sending…';

  @override
  String get authSmsVerifying => 'Complete verification in browser…';

  @override
  String authSmsResendCountdown(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get authSmsCodeLabel => 'SMS Code';

  @override
  String get authSmsCodeHint => 'Enter SMS code';

  @override
  String get authSmsSubmitButton => 'Sign In';

  @override
  String get authSmsCodeSent => 'Verification code sent. Check your messages';

  @override
  String get authSmsPhoneRequired =>
      'Please enter a valid country code and phone number';

  @override
  String get authSmsCodeRequired => 'Please enter the SMS code';

  @override
  String get authSmsNeedSendFirst => 'Please verify and send an SMS code first';

  @override
  String get authSmsSendError => 'Failed to send SMS code. Please try again';

  @override
  String get authSmsLoginError =>
      'SMS sign-in failed. Check your code and try again';

  @override
  String get profileTitle => 'Personal Center';

  @override
  String get profileSubtitle =>
      'Listening stats, time-of-day trends, and top charts';

  @override
  String get profileRefresh => 'Refresh';

  @override
  String get profileTotalTime => 'Total Listening Time';

  @override
  String get profileTotalPlays => 'Total Plays';

  @override
  String get profileUniqueTracks => 'Unique Tracks';

  @override
  String profileDurationHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String profileDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get profileDurationLessThanMinute => '< 1 min';

  @override
  String get profileWeeklyActivityTitle => '7-Day Activity';

  @override
  String get profileWeekdayMon => 'Mon';

  @override
  String get profileWeekdayTue => 'Tue';

  @override
  String get profileWeekdayWed => 'Wed';

  @override
  String get profileWeekdayThu => 'Thu';

  @override
  String get profileWeekdayFri => 'Fri';

  @override
  String get profileWeekdaySat => 'Sat';

  @override
  String get profileWeekdaySun => 'Sun';

  @override
  String get profileTimeDistTitle => 'Time-of-Day Distribution';

  @override
  String get profileTimeMorning => 'Morning (5–10)';

  @override
  String get profileTimeDay => 'Day (11–17)';

  @override
  String get profileTimeEvening => 'Evening (18–21)';

  @override
  String get profileTimeNight => 'Night (22–4)';

  @override
  String get profileAnnualTagsTitle => 'Annual Listening Tags';

  @override
  String get profileWeeklyTopTab => 'Weekly Top 10';

  @override
  String get profileAllTimeTopTab => 'All-Time Top 100';

  @override
  String get profilePlayAll => 'Play All';

  @override
  String profilePlayCount(int count) {
    return '$count plays';
  }

  @override
  String get profileTopEmpty => 'No ranked tracks yet';

  @override
  String get profileEmptyTitle => 'No listening stats yet';

  @override
  String get profileEmptyHint =>
      'Play a few tracks to generate your personal listening report and top charts';

  @override
  String get profileLoadError => 'Unable to load listening stats';

  @override
  String get profileTagLateNight => 'Late-Night Looper';

  @override
  String get profileTagMorningVibe => 'Morning Energy';

  @override
  String get profileTagAfternoonChill => 'Afternoon Listener';

  @override
  String get profileTagEveningImmerse => 'Evening Immersive';

  @override
  String get profileTagSingleLoop => 'Single-Track Loyalist';

  @override
  String get profileTagExplorer => 'Music Explorer';

  @override
  String get profileTagFocusedTaste => 'Focused Taste';

  @override
  String get profileTagHeadphonePro => 'Headphones On All Year';

  @override
  String get profileTagHeavyListener => 'Heavy Listener';

  @override
  String get profileTagRegularListener => 'Melody Regular';

  @override
  String get profileTagNewListener => 'Just Getting Started';

  @override
  String profileTagTopFan(String artist) {
    return '#1 $artist Fan';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearanceSection => 'Appearance';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsLocaleLabel => 'Language';

  @override
  String get settingsMotionLabel => 'Background Motion';

  @override
  String get settingsMotionImmersive => 'Immersive Glow';

  @override
  String get settingsMotionStandard => 'Standard';

  @override
  String get settingsMotionReduced => 'Reduced Motion';

  @override
  String get settingsAudioSection => 'Audio';

  @override
  String get settingsQualityLabel => 'Preferred Quality';

  @override
  String get settingsQualityStandard => 'Standard';

  @override
  String get settingsQualityHigh => 'High';

  @override
  String get settingsQualityHiRes => 'Hi-Res Lossless';

  @override
  String get settingsPlaybackSection => 'Playback';

  @override
  String get settingsDefaultPlayModeLabel => 'Default Play Mode';

  @override
  String get settingsAboutSection => 'About';

  @override
  String get settingsAboutDescription =>
      'A refined desktop music player for Bilibili';

  @override
  String get settingsVersionLabel => 'Version';

  @override
  String get lyricsTitle => 'Lyrics';

  @override
  String get lyricsCollapse => 'Collapse Lyrics';

  @override
  String get lyricsEmpty => 'No lyrics available';

  @override
  String get lyricsEmptyHint => 'No synced lyrics were found for this track';

  @override
  String get lyricsLoading => 'Loading lyrics…';

  @override
  String lyricsSourceLabel(String source) {
    return 'Source: $source';
  }

  @override
  String get lyricsOffsetLabel => 'Timing Offset';

  @override
  String lyricsOffsetValue(String value) {
    return '$value ms';
  }

  @override
  String get lyricsOffsetDecrease => '-200ms';

  @override
  String get lyricsOffsetIncrease => '+200ms';

  @override
  String get lyricsOffsetDecreaseTooltip => 'Delay lyrics by 200ms';

  @override
  String get lyricsOffsetIncreaseTooltip => 'Advance lyrics by 200ms';

  @override
  String get lyricsOffsetResetTooltip => 'Reset offset to 0ms';

  @override
  String get lyricsNoTrack => 'Play a track to view synced lyrics';

  @override
  String get lyricsTranslationLabel => 'Translation';

  @override
  String get lyricsShowTranslation => 'Show translation';

  @override
  String get lyricsHideTranslation => 'Hide translation';

  @override
  String get lyricsInstrumentalHint =>
      'Instrumental or no synced lyrics available';

  @override
  String get toastDismiss => 'Dismiss notification';

  @override
  String get toastQueueEnd => 'Reached the end of the queue';

  @override
  String toastLoginProfileFetchFailed(String detail) {
    return 'Signed in, but failed to load profile: $detail';
  }

  @override
  String toastCredentialStoreUnavailable(String detail) {
    return 'Credential storage unavailable: $detail';
  }

  @override
  String toastSessionRestoreFailed(String detail) {
    return 'Failed to restore session: $detail';
  }

  @override
  String toastAutoAdvanceFailed(String detail) {
    return 'Failed to advance to next track: $detail';
  }

  @override
  String toastConsecutiveErrorsStopped(int count, String detail) {
    return 'Stopped auto-advance after $count consecutive failures: $detail';
  }

  @override
  String toastTrackSkippedOnError(String detail) {
    return 'Playback failed; skipped track: $detail';
  }

  @override
  String toastSkipFailed(String detail) {
    return 'Failed to skip track: $detail';
  }

  @override
  String toastPlaybackFailed(String detail) {
    return 'Playback failed: $detail';
  }

  @override
  String get errorGeneric => 'Action failed. Please try again';

  @override
  String errorWithDetail(String message) {
    return 'Action failed: $message';
  }
}
