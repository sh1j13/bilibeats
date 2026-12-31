import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/bridge/api.dart';
import '../core/bridge/app_providers.dart';
import '../core/bridge/bridge_session.dart';
import '../core/design_system/tokens.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/qr_login_dialog.dart';
import '../features/discover/discover_page.dart';
import '../features/library/library_page.dart';
import '../features/lyrics/lyrics_overlay.dart';
import '../features/profile/profile_page.dart';
import '../features/search/search_page.dart';
import '../features/settings/settings_page.dart';
import '../shared/utils/local_toast.dart';
import '../shared/widgets/ambient_glass_canvas.dart';
import '../shared/widgets/artwork_image.dart';
import '../shared/widgets/bili_glass.dart';
import '../shared/widgets/liquid_glass_surface.dart';
import '../shared/widgets/player_bar.dart';
import '../shared/widgets/queue_drawer.dart';
import '../shared/widgets/shell_insets.dart';

/// Primary desktop navigation destinations inside [BiliBeatsShell].
enum AppSection { discover, search, library, profile, settings }

/// Apple Music–inspired responsive desktop shell hosting the sidebar, top bar,
/// main content slot, persistent [PlayerBar], slide-over [QueueDrawer],
/// expandable lyrics overlay slot, and global toast notifications.
class BiliBeatsShell extends ConsumerStatefulWidget {
  const BiliBeatsShell({
    super.key,
    this.initialSection = AppSection.discover,
    this.discoverBuilder,
    this.searchBuilder,
    this.libraryBuilder,
    this.profileBuilder,
    this.settingsBuilder,
    this.lyricsOverlayBuilder,
    this.onAuthTap,
    this.onSearchSubmit,
  });

  static const searchFieldKey = ValueKey<String>('shell_search_field');
  static const searchClearKey = ValueKey<String>('shell_search_clear');
  static const themeToggleKey = ValueKey<String>('shell_theme_toggle');
  static const localeToggleKey = ValueKey<String>('shell_locale_toggle');
  static const authChipKey = ValueKey<String>('shell_auth_chip');
  static const accountLogoutKey = ValueKey<String>('shell_account_logout');
  static const accountCloseKey = ValueKey<String>('shell_account_close');
  static const toastCloseKey = ValueKey<String>('shell_toast_close');

  static Key navItemKey(AppSection section) =>
      ValueKey<String>('shell_nav_${section.name}');

  final AppSection initialSection;
  final WidgetBuilder? discoverBuilder;
  final Widget Function(BuildContext context, String query)? searchBuilder;
  final WidgetBuilder? libraryBuilder;
  final WidgetBuilder? profileBuilder;
  final WidgetBuilder? settingsBuilder;
  final Widget Function(BuildContext context, VoidCallback onClose)?
  lyricsOverlayBuilder;
  final VoidCallback? onAuthTap;
  final ValueChanged<String>? onSearchSubmit;

  @override
  ConsumerState<BiliBeatsShell> createState() => _BiliBeatsShellState();
}

class _BiliBeatsShellState extends ConsumerState<BiliBeatsShell> {
  static const _toastDuration = Duration(seconds: 4);

  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode(debugLabel: 'BiliBeatsSearchField');
  final _shellFocusScopeNode = FocusScopeNode(
    debugLabel: 'BiliBeatsShellScope',
  );
  late AppSection _section;
  late final Set<AppSection> _visitedSections;
  String _searchQuery = '';
  bool _queueOpen = false;
  bool _lyricsOpen = false;
  bool _lyricsBackdropActive = false;
  ToastEvent? _activeToast;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    _visitedSections = <AppSection>{_section};
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _searchFocusNode.dispose();
    _shellFocusScopeNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showToast(ToastEvent event) {
    _toastTimer?.cancel();
    setState(() => _activeToast = event);
    _toastTimer = Timer(_toastDuration, () {
      if (mounted) {
        setState(() => _activeToast = null);
      }
    });
  }

  void _dismissToast() {
    _toastTimer?.cancel();
    if (_activeToast != null) {
      setState(() => _activeToast = null);
    }
  }

  void _submitSearch(String raw) {
    final query = raw.trim();
    if (query.isEmpty && _section != AppSection.search) return;
    _searchFocusNode.unfocus();
    setState(() {
      _searchQuery = query;
      _section = AppSection.search;
      _visitedSections.add(AppSection.search);
    });
    widget.onSearchSubmit?.call(query);
  }

  void _clearSearch() {
    _searchController.clear();
    if (_section == AppSection.search && _searchQuery.isNotEmpty) {
      setState(() => _searchQuery = '');
      widget.onSearchSubmit?.call('');
    }
    _searchFocusNode.requestFocus();
  }

  bool get _isReducedMotion =>
      MediaQuery.disableAnimationsOf(context) ||
      ref.read(appPreferencesProvider).value?.motionMode.trim().toLowerCase() ==
          'reduced';

  void _setLyricsOpen(bool open) {
    if (_lyricsOpen == open && (!open || _lyricsBackdropActive)) {
      return;
    }
    setState(() {
      _lyricsOpen = open;
      if (open) {
        _lyricsBackdropActive = true;
      } else if (_isReducedMotion) {
        _lyricsBackdropActive = false;
      }
    });
  }

  void _openLyrics() {
    _setLyricsOpen(true);
  }

  void _closeLyrics() {
    _setLyricsOpen(false);
  }

  void _toggleLyrics() {
    _setLyricsOpen(!_lyricsOpen);
  }

  void _closeQueue() {
    if (_queueOpen) setState(() => _queueOpen = false);
  }

  void _toggleQueue() {
    // The queue must be visible when its dock button is active.
    if (_lyricsOpen) {
      _closeLyrics();
      setState(() => _queueOpen = true);
    } else {
      setState(() => _queueOpen = !_queueOpen);
    }
  }

  void _handleEscape() {
    if (_lyricsOpen) {
      _closeLyrics();
    } else if (_searchFocusNode.hasFocus) {
      _searchFocusNode.unfocus();
    } else {
      _closeQueue();
    }
  }

  void _selectAllSearchText() {
    final len = _searchController.text.length;
    if (len > 0) {
      _searchController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: len,
      );
    }
  }

  void _focusSearch() {
    if (MediaQuery.sizeOf(context).width <
        BiliBeatsLayout.splitQueueBreakpoint) {
      _closeQueue();
    }
    final wasLyricsOpen = _lyricsOpen;
    setState(() {
      _lyricsOpen = false;
      if (_isReducedMotion) {
        _lyricsBackdropActive = false;
      }
      _section = AppSection.search;
      _visitedSections.add(AppSection.search);
    });
    void applyFocus() {
      if (!mounted) {
        return;
      }
      _searchFocusNode.requestFocus();
      _selectAllSearchText();
    }

    if (wasLyricsOpen) {
      // Wait one frame so ExcludeFocus(excluding: _lyricsOpen) lifts before focusing.
      WidgetsBinding.instance.addPostFrameCallback((_) => applyFocus());
    } else {
      applyFocus();
    }
  }

  bool _isEditableTextFocused() {
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) {
      return false;
    }
    if (focusContext.widget is EditableText) {
      return true;
    }
    return focusContext.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool _isInteractiveWidgetFocused() {
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) {
      return false;
    }
    bool matches(Widget widget) =>
        widget is EditableText ||
        widget is ButtonStyleButton ||
        widget is IconButton ||
        widget is Slider ||
        widget is RangeSlider ||
        widget is Switch ||
        widget is Checkbox ||
        widget is Radio<dynamic> ||
        widget is InkResponse ||
        widget is PopupMenuButton<dynamic> ||
        widget is DropdownButton<dynamic> ||
        widget is SegmentedButton<dynamic>;
    if (matches(focusContext.widget)) {
      return true;
    }
    var interactive = false;
    focusContext.visitAncestorElements((element) {
      if (element.widget is BiliBeatsShell) {
        return false;
      }
      if (matches(element.widget)) {
        interactive = true;
        return false;
      }
      return true;
    });
    return interactive;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final hw = HardwareKeyboard.instance;
    final isCtrlOrMeta = hw.isControlPressed || hw.isMetaPressed;
    final isAlt = hw.isAltPressed;

    if (key == LogicalKeyboardKey.escape &&
        (_lyricsOpen || _queueOpen || _searchFocusNode.hasFocus)) {
      _handleEscape();
      return KeyEventResult.handled;
    }

    if (isCtrlOrMeta && !isAlt && key == LogicalKeyboardKey.keyF) {
      _focusSearch();
      return KeyEventResult.handled;
    }

    if (_isEditableTextFocused()) {
      return KeyEventResult.ignored;
    }

    if (isCtrlOrMeta && !isAlt) {
      if (key == LogicalKeyboardKey.arrowRight) {
        unawaited(
          ref
              .read(bridgeSessionProvider)
              .nextTrack()
              .then<void>((_) {}, onError: _reportError),
        );
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        unawaited(
          ref
              .read(bridgeSessionProvider)
              .prevTrack()
              .then<void>((_) {}, onError: _reportError),
        );
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (isAlt) {
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.keyL) {
      _toggleLyrics();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyQ) {
      _toggleQueue();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space && !_isInteractiveWidgetFocused()) {
      unawaited(
        ref
            .read(bridgeSessionProvider)
            .togglePause()
            .then<void>((_) {}, onError: _reportError),
      );
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _reportError(Object error) {
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    ref
        .read(localToastProvider.notifier)
        .showError(formatCommandError(l10n, error));
  }

  void _toggleThemeMode() {
    if (ref.read(appPreferencesProvider).value == null) {
      return;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nextMode = isDark ? 'light' : 'dark';
    unawaited(
      ref
          .read(appPreferencesProvider.notifier)
          .patchPreferences(themeMode: nextMode)
          .then<void>((_) {}, onError: _reportError),
    );
  }

  void _toggleLocale() {
    if (ref.read(appPreferencesProvider).value == null) {
      return;
    }
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final nextLocale = isZh ? 'en' : 'zh';
    unawaited(
      ref
          .read(appPreferencesProvider.notifier)
          .patchPreferences(locale: nextLocale)
          .then<void>((_) {}, onError: _reportError),
    );
  }

  void _handleAuthTap(AuthStatus? auth) {
    final override = widget.onAuthTap;
    if (override != null) {
      override();
      return;
    }
    if (auth?.loggedIn == true) {
      unawaited(
        showDialog<void>(
          context: context,
          barrierColor: BiliBeatsTokens.of(context).modalBarrier,
          builder: (_) => _AccountDialog(auth: auth!),
        ),
      );
    } else {
      unawaited(QrLoginDialog.show(context));
    }
  }

  Widget _buildSectionContent(AppSection section, BuildContext context) {
    if (!_visitedSections.contains(section)) {
      return const SizedBox.shrink();
    }
    return switch (section) {
      AppSection.discover =>
        widget.discoverBuilder?.call(context) ?? const DiscoverPage(),
      AppSection.search =>
        widget.searchBuilder?.call(context, _searchQuery) ??
            SearchPage(query: _searchQuery),
      AppSection.library =>
        widget.libraryBuilder?.call(context) ?? const LibraryPage(),
      AppSection.profile =>
        widget.profileBuilder?.call(context) ?? const ProfilePage(),
      AppSection.settings =>
        widget.settingsBuilder?.call(context) ?? const SettingsPage(),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<ToastEvent>>(toastStreamProvider, (_, next) {
      final event = next.value;
      if (event != null) {
        _showToast(event);
      }
    });
    ref.listen<LocalToastMessage?>(localToastProvider, (_, next) {
      if (next != null) {
        _showToast(next.event);
      }
    });
    // Keep the lyrics broadcast stream subscribed while the shell is mounted so
    // lyrics emitted before opening LyricsOverlay are available immediately.
    ref.listen<AsyncValue<LyricsDocument?>>(currentLyricsProvider, (_, _) {});

    final tokens = BiliBeatsTokens.of(context);
    final parentTheme = Theme.of(context);
    final rawDarkTheme = BiliBeatsTheme.dark();
    final darkDockTheme = rawDarkTheme.copyWith(
      textTheme: parentTheme.textTheme.apply(
        bodyColor: BiliBeatsTokens.dark.textPrimary,
        displayColor: BiliBeatsTokens.dark.textPrimary,
      ),
      primaryTextTheme: parentTheme.primaryTextTheme.apply(
        bodyColor: BiliBeatsTokens.dark.textPrimary,
        displayColor: BiliBeatsTokens.dark.textPrimary,
      ),
    );
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authStatusProvider).value;
    final prefsLoaded = ref.watch(appPreferencesProvider).value != null;
    final prefersReducedMotion = ref.watch(
      appPreferencesProvider.select(
        (async) => async.value?.motionMode.trim().toLowerCase() == 'reduced',
      ),
    );
    final isReducedMotion =
        prefersReducedMotion || MediaQuery.disableAnimationsOf(context);
    const margin = BiliBeatsLayout.islandMargin;
    const topInset = margin + BiliBeatsLayout.capsuleHeight + margin;
    const bottomInset = margin + BiliBeatsLayout.playerBarHeight + margin;
    const toastBottom = 108.0;

    return FocusScope(
      node: _shellFocusScopeNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        body: BackdropGroup(
          child: BiliGlassGroup(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact =
                    constraints.maxWidth < BiliBeatsLayout.compactBreakpoint;
                final useIconRail =
                    constraints.maxWidth < BiliBeatsLayout.iconRailBreakpoint;
                final sidebarWidth = useIconRail
                    ? BiliBeatsLayout.iconRailWidth
                    : isCompact
                    ? BiliBeatsLayout.sidebarCompactWidth
                    : BiliBeatsLayout.sidebarWidth;
                final dockQueue =
                    constraints.maxWidth >=
                    BiliBeatsLayout.splitQueueBreakpoint;
                final queueVisible = _queueOpen && !_lyricsOpen;
                final queueOverContent = queueVisible && !dockQueue;
                final contentLeft = sidebarWidth + margin;
                final chromeLeft =
                    sidebarWidth + margin + BiliBeatsLayout.sideGutter;
                const chromeRight = BiliBeatsLayout.sideGutter;
                const playerRight = BiliBeatsLayout.playerRightInset;
                final accountWidth = useIconRail
                    ? sidebarWidth
                    : sidebarWidth - BiliBeatsLayout.accountDockInset * 2;
                final queueWidth = BiliBeatsLayout.queueDrawerWidthFor(
                  windowWidth: constraints.maxWidth,
                  sidebarWidth: sidebarWidth,
                );
                final lyricsDockInset =
                    ((constraints.maxWidth -
                                BiliBeatsLayout.lyricsDockMaxWidth) /
                            2)
                        .clamp(BiliBeatsSpacing.xl, double.infinity)
                        .toDouble();
                final animMedium = isReducedMotion
                    ? Duration.zero
                    : tokens.motionMedium;
                final animSlow = isReducedMotion
                    ? Duration.zero
                    : tokens.motionSlow;

                return Stack(
                  children: <Widget>[
                    // Layer 0: Full-window Ambient Cover-Glow Canvas.
                    const Positioned.fill(child: AmbientGlassCanvas()),
                    // Layer 1: Full-bleed scroll-under content stage right of sidebar.
                    Positioned(
                      left: contentLeft,
                      right: dockQueue && _queueOpen
                          ? queueWidth + playerRight + margin
                          : chromeRight,
                      top: 0,
                      bottom: 0,
                      child: ExcludeFocus(
                        excluding: _lyricsOpen || queueOverContent,
                        child: ExcludeSemantics(
                          excluding: _lyricsOpen || queueOverContent,
                          child: BiliBeatsShellInsets(
                            insets: const EdgeInsets.only(
                              top: topInset,
                              bottom: bottomInset,
                            ),
                            child: ClipRect(
                              child: IndexedStack(
                                sizing: StackFit.expand,
                                index: _section.index,
                                children: <Widget>[
                                  for (final section in AppSection.values)
                                    KeyedSubtree(
                                      key: ValueKey<AppSection>(section),
                                      child: ExcludeFocus(
                                        excluding: _section != section,
                                        child: TickerMode(
                                          enabled: _section == section,
                                          child: Builder(
                                            builder: (sectionContext) =>
                                                _buildSectionContent(
                                                  section,
                                                  sectionContext,
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Layer 2: Floating left Sidebar island.
                    Positioned(
                      left: margin,
                      top: margin,
                      bottom: bottomInset,
                      width: sidebarWidth,
                      child: ExcludeFocus(
                        excluding: _lyricsOpen,
                        child: _Sidebar(
                          width: sidebarWidth,
                          iconOnly: useIconRail,
                          activeSection: _section,
                          tokens: tokens,
                          l10n: l10n,
                          onSelectSection: (section) {
                            if (queueOverContent) _closeQueue();
                            if (section == AppSection.search) {
                              _focusSearch();
                              return;
                            }
                            final primary = FocusManager.instance.primaryFocus;
                            if (primary != null &&
                                primary != _shellFocusScopeNode &&
                                _shellFocusScopeNode.descendants.contains(
                                  primary,
                                )) {
                              primary.unfocus(
                                disposition: UnfocusDisposition.scope,
                              );
                            }
                            _searchFocusNode.unfocus(
                              disposition: UnfocusDisposition.scope,
                            );
                            _shellFocusScopeNode.requestFocus();
                            setState(() {
                              _section = section;
                              _visitedSections.add(section);
                            });
                          },
                        ),
                      ),
                    ),
                    // Account island shares the player bar's height and bottom edge.
                    Positioned(
                      left: margin + (sidebarWidth - accountWidth) / 2,
                      bottom: margin,
                      width: accountWidth,
                      height: BiliBeatsLayout.playerBarHeight,
                      child: ExcludeFocus(
                        excluding: _lyricsOpen,
                        child: _AccountDock(
                          width: accountWidth,
                          iconOnly: useIconRail,
                          auth: auth,
                          tokens: tokens,
                          l10n: l10n,
                          onAuthTap: () => _handleAuthTap(auth),
                        ),
                      ),
                    ),
                    // Layer 3: Floating top Search + Utility capsules.
                    Positioned(
                      left: chromeLeft,
                      right: chromeRight,
                      top: margin,
                      height: BiliBeatsLayout.capsuleHeight,
                      child: ExcludeFocus(
                        excluding: _lyricsOpen,
                        child: _TopBar(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          tokens: tokens,
                          l10n: l10n,
                          onSearchSubmit: _submitSearch,
                          onClearSearch: _clearSearch,
                          hasSubmittedQuery:
                              _section == AppSection.search &&
                              _searchQuery.isNotEmpty,
                          onToggleTheme: prefsLoaded ? _toggleThemeMode : null,
                          onToggleLocale: prefsLoaded ? _toggleLocale : null,
                        ),
                      ),
                    ),
                    // A narrow window keeps the queue dismissible without dimming the page.
                    if (queueOverContent)
                      Positioned(
                        left: contentLeft,
                        right: chromeRight,
                        top: topInset,
                        bottom: bottomInset,
                        child: ModalBarrier(
                          color: Colors.transparent,
                          dismissible: true,
                          onDismiss: _closeQueue,
                          semanticsLabel: l10n.close,
                        ),
                      ),
                    // Layer 4: Floating right QueueDrawer island.
                    Positioned(
                      right: playerRight,
                      top: topInset,
                      bottom: bottomInset,
                      width: queueWidth,
                      child: ExcludeFocus(
                        excluding: !queueVisible,
                        child: IgnorePointer(
                          ignoring: !queueVisible,
                          child: AnimatedSwitcher(
                            duration: animMedium,
                            switchInCurve: tokens.curveStandard,
                            switchOutCurve: tokens.curveStandard,
                            transitionBuilder: (child, animation) {
                              return SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.18, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              );
                            },
                            child: _queueOpen
                                ? QueueDrawer(
                                    key: const ValueKey<String>(
                                      'shell_queue_drawer_open',
                                    ),
                                    width: queueWidth,
                                    onClose: _closeQueue,
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey<String>(
                                      'shell_queue_drawer_closed',
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    // Layer 5: Full-bleed LyricsOverlay behind the always-accessible PlayerBar dock.
                    Positioned.fill(
                      child: BlockSemantics(
                        blocking: _lyricsOpen,
                        child: ExcludeSemantics(
                          excluding: !_lyricsOpen,
                          child: ExcludeFocus(
                            excluding: !_lyricsOpen,
                            child: IgnorePointer(
                              ignoring: !_lyricsOpen,
                              child: AnimatedSwitcher(
                                duration: animSlow,
                                switchInCurve: tokens.curveEmphasized,
                                switchOutCurve: tokens.curveStandard,
                                transitionBuilder: (child, animation) {
                                  return SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.08),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    ),
                                  );
                                },
                                child: _lyricsOpen
                                    ? ColoredBox(
                                        key: const ValueKey<String>(
                                          'shell_lyrics_overlay_open',
                                        ),
                                        color: tokens.bgCanvas,
                                        child:
                                            widget.lyricsOverlayBuilder?.call(
                                              context,
                                              _closeLyrics,
                                            ) ??
                                            LyricsOverlay(
                                              onClose: _closeLyrics,
                                              bottomSafeInset: bottomInset,
                                            ),
                                      )
                                    : const SizedBox.shrink(
                                        key: ValueKey<String>(
                                          'shell_lyrics_overlay_closed',
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Layer 6: Floating bottom PlayerBar dock (morphs to centered dark glass over LyricsOverlay).
                    AnimatedPositioned(
                      duration: animSlow,
                      curve: tokens.curveEmphasized,
                      left: _lyricsOpen ? lyricsDockInset : chromeLeft,
                      right: _lyricsOpen ? lyricsDockInset : playerRight,
                      bottom: margin,
                      height: BiliBeatsLayout.playerBarHeight,
                      child: AnimatedTheme(
                        duration: animSlow,
                        curve: tokens.curveStandard,
                        data: _lyricsOpen ? darkDockTheme : parentTheme,
                        onEnd: () {
                          if (!_lyricsOpen &&
                              _lyricsBackdropActive &&
                              mounted) {
                            setState(() => _lyricsBackdropActive = false);
                          }
                        },
                        child: PlayerBar(
                          isQueueOpen: queueVisible,
                          isLyricsOpen: _lyricsOpen,
                          keepOverlayBackdrop: _lyricsBackdropActive,
                          onOpenLyrics: _lyricsOpen
                              ? _toggleLyrics
                              : _openLyrics,
                          onToggleQueue: _toggleQueue,
                        ),
                      ),
                    ),
                    // Layer 7: Global floating toast banner above floating PlayerBar.
                    Positioned(
                      bottom: toastBottom,
                      left: tokens.spaceLg,
                      right: tokens.spaceLg,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: AnimatedSwitcher(
                          duration: animMedium,
                          switchInCurve: tokens.curveStandard,
                          switchOutCurve: tokens.curveStandard,
                          transitionBuilder: (child, animation) {
                            return SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.25),
                                end: Offset.zero,
                              ).animate(animation),
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            );
                          },
                          child: _activeToast == null
                              ? const SizedBox.shrink(
                                  key: ValueKey<String>('toast_empty'),
                                )
                              : _ToastBanner(
                                  key: ValueKey<String>(
                                    'toast_${_activeToast!.level.name}_${_activeToast!.code.name}_${_activeToast!.count ?? ''}_${_activeToast!.detail ?? ''}_${_activeToast!.message}',
                                  ),
                                  event: _activeToast!,
                                  tokens: tokens,
                                  l10n: l10n,
                                  onDismiss: _dismissToast,
                                ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.width,
    required this.iconOnly,
    required this.activeSection,
    required this.tokens,
    required this.l10n,
    required this.onSelectSection,
  });

  final double width;
  final bool iconOnly;
  final AppSection activeSection;
  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final ValueChanged<AppSection> onSelectSection;

  @override
  Widget build(BuildContext context) {
    final navItems = <Widget>[
      for (final (section, icon, label) in [
        (AppSection.discover, Icons.explore_rounded, l10n.navDiscover),
        (AppSection.search, Icons.search_rounded, l10n.navSearch),
        (AppSection.library, Icons.library_music_rounded, l10n.navLibrary),
        (AppSection.profile, Icons.person_rounded, l10n.navProfile),
        (AppSection.settings, Icons.settings_rounded, l10n.navSettings),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: BiliBeatsSpacing.xs),
          child: _NavTile(
            key: BiliBeatsShell.navItemKey(section),
            icon: icon,
            label: label,
            iconOnly: iconOnly,
            selected: activeSection == section,
            tokens: tokens,
            onTap: () => onSelectSection(section),
          ),
        ),
    ];
    return BiliGlass(
      variant: LiquidGlassVariant.island,
      borderRadius: BorderRadius.circular(BiliBeatsLayout.islandRadius),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: BiliBeatsLayout.capsuleHeight,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: iconOnly ? 0 : tokens.spaceLg,
                ),
                child: Row(
                  mainAxisAlignment: iconOnly
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: tokens.accentSoft,
                        borderRadius: BorderRadius.circular(tokens.radiusSm),
                      ),
                      child: Icon(
                        Icons.graphic_eq_rounded,
                        size: 17,
                        color: tokens.accent,
                      ),
                    ),
                    if (!iconOnly) const SizedBox(width: 10),
                    if (!iconOnly)
                      Flexible(
                        child: Text(
                          l10n.appTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  tokens.spaceSm,
                  tokens.spaceSm,
                  tokens.spaceSm,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: navItems,
                ),
              ),
            ),
            SizedBox(height: tokens.spaceSm),
          ],
        ),
      ),
    );
  }
}

class _AccountDock extends StatelessWidget {
  const _AccountDock({
    required this.width,
    required this.iconOnly,
    required this.auth,
    required this.tokens,
    required this.l10n,
    required this.onAuthTap,
  });

  final double width;
  final bool iconOnly;
  final AuthStatus? auth;
  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final VoidCallback? onAuthTap;

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = auth?.loggedIn ?? false;
    final hasDegraded = auth?.degradedReason != null;
    final displayName = isLoggedIn
        ? (auth?.username?.trim().isNotEmpty == true
              ? auth!.username!
              : l10n.profileLoggedIn)
        : l10n.profileGuest;
    final subtitle = hasDegraded
        ? l10n.profileDegraded
        : (isLoggedIn
              ? (auth?.uid != null
                    ? l10n.authUidLabel(auth!.uid!)
                    : l10n.profileLoggedIn)
              : l10n.loginButton);
    final radius = BorderRadius.circular(BiliBeatsLayout.playerBarHeight / 2);

    return BiliGlass(
      variant: LiquidGlassVariant.island,
      frosted: true,
      borderRadius: radius,
      child: SizedBox(
        width: width,
        height: BiliBeatsLayout.playerBarHeight,
        child: Material(
          type: MaterialType.transparency,
          child: Tooltip(
            message: isLoggedIn ? displayName : l10n.loginButton,
            child: InkWell(
              key: BiliBeatsShell.authChipKey,
              onTap: onAuthTap,
              borderRadius: radius,
              hoverColor: tokens.hoverOverlay,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: iconOnly ? 0 : tokens.spaceMd,
                ),
                child: iconOnly
                    ? Center(
                        child: ArtworkImage(
                          url: isLoggedIn ? auth?.avatarUrl : null,
                          size: 40,
                          borderRadius: BiliBeatsRadii.pill,
                          placeholderIcon: Icons.person_rounded,
                        ),
                      )
                    : Row(
                        children: <Widget>[
                          ArtworkImage(
                            url: isLoggedIn ? auth?.avatarUrl : null,
                            size: 44,
                            borderRadius: BiliBeatsRadii.pill,
                            placeholderIcon: Icons.person_rounded,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: hasDegraded
                                        ? tokens.toastWarning
                                        : tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (hasDegraded)
                            Container(
                              width: 7,
                              height: 7,
                              margin: const EdgeInsets.only(left: 4),
                              decoration: BoxDecoration(
                                color: tokens.toastWarning,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    super.key,
    required this.icon,
    required this.label,
    required this.iconOnly,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool iconOnly;
  final bool selected;
  final BiliBeatsTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        BiliBeatsLayout.islandRadius - tokens.spaceSm,
      ),
    );
    final button = Semantics(
      selected: selected,
      child: TextButton(
        onPressed: onTap,
        style:
            TextButton.styleFrom(
              minimumSize: const Size(0, BiliBeatsLayout.chromeControlHeight),
              padding: EdgeInsets.symmetric(
                horizontal: iconOnly ? 0 : tokens.spaceMd,
                vertical: tokens.spaceSm,
              ),
              backgroundColor: selected
                  ? tokens.accentSoft
                  : Colors.transparent,
              foregroundColor: tokens.textPrimary,
              alignment: iconOnly ? Alignment.center : Alignment.centerLeft,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: shape,
            ).copyWith(
              side: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? BorderSide(color: tokens.accent, width: 2)
                    : BorderSide.none,
              ),
            ),
        child: iconOnly
            ? Icon(icon, size: 19, color: selected ? tokens.accent : null)
            : Row(
                children: <Widget>[
                  Icon(
                    icon,
                    size: 19,
                    color: selected ? tokens.accent : tokens.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: tokens.textPrimary,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
    return iconOnly ? Tooltip(message: label, child: button) : button;
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.controller,
    required this.focusNode,
    required this.tokens,
    required this.l10n,
    required this.onSearchSubmit,
    required this.onClearSearch,
    required this.hasSubmittedQuery,
    required this.onToggleTheme,
    required this.onToggleLocale,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final ValueChanged<String> onSearchSubmit;
  final VoidCallback onClearSearch;
  final bool hasSubmittedQuery;
  final VoidCallback? onToggleTheme;
  final VoidCallback? onToggleLocale;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: <Widget>[
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: BiliGlass(
                variant: LiquidGlassVariant.capsule,
                borderRadius: BiliBeatsRadii.borderPill,
                child: SizedBox(
                  height: BiliBeatsLayout.capsuleHeight,
                  child: TextField(
                    key: BiliBeatsShell.searchFieldKey,
                    controller: controller,
                    focusNode: focusNode,
                    textInputAction: TextInputAction.search,
                    textAlignVertical: TextAlignVertical.center,
                    onSubmitted: onSearchSubmit,
                    style: TextStyle(fontSize: 13, color: tokens.textPrimary),
                    decoration: InputDecoration(
                      filled: false,
                      isDense: true,
                      hintText: l10n.searchPlaceholder,
                      hintStyle: TextStyle(color: tokens.textSecondary),
                      contentPadding: const EdgeInsets.only(left: 4, right: 12),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BiliBeatsRadii.borderPill,
                        borderSide: BorderSide(color: tokens.accent, width: 2),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: tokens.textSecondary,
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 42,
                        minHeight: BiliBeatsLayout.capsuleHeight,
                      ),
                      suffixIcon: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: controller,
                        builder: (context, value, _) =>
                            value.text.isEmpty && !hasSubmittedQuery
                            ? const SizedBox.shrink()
                            : IconButton(
                                key: BiliBeatsShell.searchClearKey,
                                tooltip: l10n.clearSearch,
                                onPressed: onClearSearch,
                                iconSize: 16,
                                constraints: const BoxConstraints.tightFor(
                                  width: 36,
                                  height: 36,
                                ),
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.cancel_rounded),
                              ),
                      ),
                      suffixIconConstraints: const BoxConstraints(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: tokens.spaceMd),
        BiliGlass(
          variant: LiquidGlassVariant.capsule,
          borderRadius: BiliBeatsRadii.borderPill,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: SizedBox(
            height: BiliBeatsLayout.capsuleHeight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  key: BiliBeatsShell.themeToggleKey,
                  tooltip: l10n.themeToggleTooltip,
                  onPressed: onToggleTheme,
                  iconSize: 19,
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 34,
                  ),
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    foregroundColor: tokens.textPrimary,
                  ),
                  icon: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  ),
                ),
                Container(
                  width: 1,
                  height: 18,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: tokens.hairline,
                ),
                Tooltip(
                  message: l10n.localeToggleTooltip,
                  child: OutlinedButton(
                    key: BiliBeatsShell.localeToggleKey,
                    onPressed: onToggleLocale,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.textPrimary,
                      side: BorderSide.none,
                      backgroundColor: Colors.transparent,
                      minimumSize: const Size(40, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      l10n.localeToggleLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AccountDialog extends ConsumerStatefulWidget {
  const _AccountDialog({required this.auth});

  final AuthStatus auth;

  @override
  ConsumerState<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends ConsumerState<_AccountDialog> {
  bool _isLoggingOut = false;
  String? _errorMessage;

  Future<void> _logout() async {
    if (_isLoggingOut) {
      return;
    }
    setState(() {
      _isLoggingOut = true;
      _errorMessage = null;
    });
    try {
      await ref.read(bridgeSessionProvider).logout();
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      setState(() {
        _isLoggingOut = false;
        _errorMessage = formatCommandError(l10n, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BiliBeatsTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final username = widget.auth.username?.trim();
    final accountHeading = (username != null && username.isNotEmpty)
        ? l10n.authLoggedInAs(username)
        : l10n.profileLoggedIn;

    final radius = BorderRadius.circular(BiliBeatsLayout.islandRadius);
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: LiquidGlassSurface(
          variant: LiquidGlassVariant.modal,
          useBackdropGroup: false,
          borderRadius: radius,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(tokens.spaceXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ArtworkImage(
                  url: widget.auth.avatarUrl,
                  size: 56,
                  borderRadius: BiliBeatsRadii.pill,
                  placeholderIcon: Icons.person_rounded,
                ),
                SizedBox(height: tokens.spaceMd),
                Text(
                  accountHeading,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (widget.auth.uid != null) ...<Widget>[
                  SizedBox(height: tokens.spaceXs),
                  Text(
                    l10n.authUidLabel(widget.auth.uid!),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                if (widget.auth.degradedReason != null) ...<Widget>[
                  SizedBox(height: tokens.spaceSm),
                  Text(
                    l10n.authDegradedNotice,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: tokens.toastWarning),
                  ),
                ],
                if (_errorMessage != null) ...<Widget>[
                  SizedBox(height: tokens.spaceSm),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: tokens.errorText),
                  ),
                ],
                SizedBox(height: tokens.spaceLg),
                Wrap(
                  spacing: tokens.spaceSm,
                  runSpacing: tokens.spaceSm,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    OutlinedButton(
                      key: BiliBeatsShell.accountCloseKey,
                      onPressed: _isLoggingOut
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.textPrimary,
                        side: BorderSide(color: tokens.hairline),
                        backgroundColor: tokens.bgSurface,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(l10n.close),
                    ),
                    FilledButton(
                      key: BiliBeatsShell.accountLogoutKey,
                      onPressed: _isLoggingOut
                          ? null
                          : () => unawaited(_logout()),
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.toastError,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(l10n.authLogout),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastBanner extends StatelessWidget {
  const _ToastBanner({
    super.key,
    required this.event,
    required this.tokens,
    required this.l10n,
    required this.onDismiss,
  });

  final ToastEvent event;
  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (event.level) {
      ToastLevel.info => (
        tokens.toastInfo,
        tokens.toastInfoForeground,
        Icons.info_outline_rounded,
      ),
      ToastLevel.warning => (
        tokens.toastWarning,
        tokens.toastWarningForeground,
        Icons.warning_amber_rounded,
      ),
      ToastLevel.error => (
        tokens.toastError,
        tokens.toastErrorForeground,
        Icons.error_outline_rounded,
      ),
    };
    final displayMessage = formatToastMessage(l10n, event);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.24),
            width: 1,
          ),
        ),
        elevation: 6,
        shadowColor: tokens.shadowColor,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            tokens.spaceMd,
            tokens.spaceSm,
            tokens.spaceXs,
            tokens.spaceSm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 18, color: fg),
              SizedBox(width: tokens.spaceSm),
              Flexible(
                child: Text(
                  displayMessage,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: fg,
                  ),
                ),
              ),
              SizedBox(width: tokens.spaceXs),
              IconButton(
                key: BiliBeatsShell.toastCloseKey,
                tooltip: l10n.toastDismiss,
                onPressed: onDismiss,
                iconSize: 16,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(foregroundColor: fg),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
