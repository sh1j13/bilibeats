import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bridge/api.dart';
import '../../core/bridge/app_providers.dart';
import '../../core/bridge/bridge_session.dart';
import '../../core/design_system/tokens.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../shared/utils/local_toast.dart';
import '../../shared/widgets/artwork_image.dart';
import '../../shared/widgets/shell_insets.dart';
import '../auth/qr_login_dialog.dart';

/// Desktop Settings destination managing Account sign-in/out, Appearance
/// (Theme / Language / Background Motion), Audio Quality (Standard / High /
/// Hi-Res Lossless — no Dolby), and About metadata.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  static const appVersion = '1.0.1+2';

  static const loginButtonKey = ValueKey<String>('settings_login_button');
  static const logoutButtonKey = ValueKey<String>('settings_logout_button');

  static Key themeOptionKey(String mode) =>
      ValueKey<String>('settings_theme_$mode');

  static Key localeOptionKey(String locale) =>
      ValueKey<String>('settings_locale_$locale');

  static Key motionOptionKey(String mode) =>
      ValueKey<String>('settings_motion_$mode');

  static Key qualityOptionKey(AudioQuality quality) =>
      ValueKey<String>('settings_quality_${quality.name}');

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _PrefsPatch {
  const _PrefsPatch({
    this.themeMode,
    this.locale,
    this.motionMode,
    this.audioQuality,
  });

  final String? themeMode;
  final String? locale;
  final String? motionMode;
  final AudioQuality? audioQuality;

  AppPreferences applyTo(AppPreferences base) {
    return AppPreferences(
      themeMode: themeMode ?? base.themeMode,
      locale: locale ?? base.locale,
      motionMode: motionMode ?? base.motionMode,
      audioQuality: audioQuality ?? base.audioQuality,
      volume: base.volume,
      playMode: base.playMode,
    );
  }
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _isLoggingOut = false;
  AppPreferences? _optimisticPrefs;
  int _inFlightUpdates = 0;

  void _reportError(Object error) {
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    ref
        .read(localToastProvider.notifier)
        .showError(formatCommandError(l10n, error));
  }

  void _enqueuePrefsPatch(_PrefsPatch patch) {
    final base = _optimisticPrefs ?? ref.read(appPreferencesProvider).value;
    if (base == null) {
      return;
    }
    _inFlightUpdates++;
    setState(() {
      _optimisticPrefs = patch.applyTo(base);
    });
    unawaited(_commitPrefsPatch(patch));
  }

  Future<void> _commitPrefsPatch(_PrefsPatch patch) async {
    try {
      await ref
          .read(appPreferencesProvider.notifier)
          .patchPreferences(
            themeMode: patch.themeMode,
            locale: patch.locale,
            motionMode: patch.motionMode,
            audioQuality: patch.audioQuality,
          );
    } on Object catch (error) {
      _reportError(error);
    } finally {
      _inFlightUpdates--;
      if (mounted && _inFlightUpdates == 0) {
        setState(() {
          _optimisticPrefs = null;
        });
      }
    }
  }

  Future<void> _logout() async {
    if (_isLoggingOut) {
      return;
    }
    setState(() => _isLoggingOut = true);
    try {
      await ref.read(bridgeSessionProvider).logout();
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BiliBeatsTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final shellInsets = BiliBeatsShellInsets.of(context);
    final prefsAsync = ref.watch(appPreferencesProvider);
    final loadedPrefs = prefsAsync.value;
    final effectivePrefs = _optimisticPrefs ?? loadedPrefs;
    final prefsEnabled = loadedPrefs != null;
    final auth = ref.watch(authStatusProvider).value;

    final themeMode = effectivePrefs?.themeMode.trim().toLowerCase();
    final locale = effectivePrefs?.locale.trim().toLowerCase();
    final motionMode = effectivePrefs?.motionMode.trim().toLowerCase();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 760;
        final horizontalPadding = isCompact ? tokens.spaceLg : tokens.spaceXl;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            tokens.spaceLg + shellInsets.top,
            horizontalPadding,
            tokens.spaceXl + shellInsets.bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.settingsTitle,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  SizedBox(height: tokens.spaceLg),
                  _SettingsSectionCard(
                    title: l10n.authAccountSection,
                    tokens: tokens,
                    children: <Widget>[
                      _AccountRow(
                        auth: auth,
                        isLoggingOut: _isLoggingOut,
                        tokens: tokens,
                        l10n: l10n,
                        onLogin: () => unawaited(QrLoginDialog.show(context)),
                        onLogout: () => unawaited(_logout()),
                      ),
                    ],
                  ),
                  if (prefsAsync.hasError && loadedPrefs == null) ...<Widget>[
                    SizedBox(height: tokens.spaceMd),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.spaceLg,
                        vertical: tokens.spaceMd,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        border: Border.all(color: tokens.hairline),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: tokens.errorText,
                          ),
                          SizedBox(width: tokens.spaceSm),
                          Expanded(
                            child: Text(
                              formatCommandError(l10n, prefsAsync.error!),
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: tokens.errorText),
                            ),
                          ),
                          SizedBox(width: tokens.spaceSm),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(appPreferencesProvider),
                            child: Text(l10n.retry),
                          ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(height: tokens.spaceLg),
                  _SettingsSectionCard(
                    title: l10n.settingsAppearanceSection,
                    tokens: tokens,
                    children: <Widget>[
                      _PreferenceRow<String>(
                        label: l10n.settingsThemeLabel,
                        selectedValue: themeMode,
                        enabled: prefsEnabled,
                        tokens: tokens,
                        options: <_SegmentOption<String>>[
                          _SegmentOption(
                            key: SettingsPage.themeOptionKey('system'),
                            value: 'system',
                            label: l10n.themeSystem,
                          ),
                          _SegmentOption(
                            key: SettingsPage.themeOptionKey('light'),
                            value: 'light',
                            label: l10n.themeLight,
                          ),
                          _SegmentOption(
                            key: SettingsPage.themeOptionKey('dark'),
                            value: 'dark',
                            label: l10n.themeDark,
                          ),
                        ],
                        onSelected: (value) =>
                            _enqueuePrefsPatch(_PrefsPatch(themeMode: value)),
                      ),
                      Divider(height: 1, color: tokens.hairline),
                      _PreferenceRow<String>(
                        label: l10n.settingsLocaleLabel,
                        selectedValue: locale,
                        enabled: prefsEnabled,
                        tokens: tokens,
                        options: <_SegmentOption<String>>[
                          _SegmentOption(
                            key: SettingsPage.localeOptionKey('system'),
                            value: 'system',
                            label: l10n.localeSystem,
                          ),
                          _SegmentOption(
                            key: SettingsPage.localeOptionKey('zh'),
                            value: 'zh',
                            label: l10n.localeZh,
                          ),
                          _SegmentOption(
                            key: SettingsPage.localeOptionKey('en'),
                            value: 'en',
                            label: l10n.localeEn,
                          ),
                        ],
                        onSelected: (value) =>
                            _enqueuePrefsPatch(_PrefsPatch(locale: value)),
                      ),
                      Divider(height: 1, color: tokens.hairline),
                      _PreferenceRow<String>(
                        label: l10n.settingsMotionLabel,
                        selectedValue: motionMode,
                        enabled: prefsEnabled,
                        tokens: tokens,
                        options: <_SegmentOption<String>>[
                          _SegmentOption(
                            key: SettingsPage.motionOptionKey('immersive'),
                            value: 'immersive',
                            label: l10n.settingsMotionImmersive,
                          ),
                          _SegmentOption(
                            key: SettingsPage.motionOptionKey('standard'),
                            value: 'standard',
                            label: l10n.settingsMotionStandard,
                          ),
                          _SegmentOption(
                            key: SettingsPage.motionOptionKey('reduced'),
                            value: 'reduced',
                            label: l10n.settingsMotionReduced,
                          ),
                        ],
                        onSelected: (value) =>
                            _enqueuePrefsPatch(_PrefsPatch(motionMode: value)),
                      ),
                    ],
                  ),
                  SizedBox(height: tokens.spaceLg),
                  _SettingsSectionCard(
                    title: l10n.settingsAudioSection,
                    tokens: tokens,
                    children: <Widget>[
                      _PreferenceRow<AudioQuality>(
                        label: l10n.settingsQualityLabel,
                        selectedValue: effectivePrefs?.audioQuality,
                        enabled: prefsEnabled,
                        tokens: tokens,
                        options: <_SegmentOption<AudioQuality>>[
                          _SegmentOption(
                            key: SettingsPage.qualityOptionKey(
                              AudioQuality.standard,
                            ),
                            value: AudioQuality.standard,
                            label: l10n.settingsQualityStandard,
                          ),
                          _SegmentOption(
                            key: SettingsPage.qualityOptionKey(
                              AudioQuality.high,
                            ),
                            value: AudioQuality.high,
                            label: l10n.settingsQualityHigh,
                          ),
                          _SegmentOption(
                            key: SettingsPage.qualityOptionKey(
                              AudioQuality.hiRes,
                            ),
                            value: AudioQuality.hiRes,
                            label: l10n.settingsQualityHiRes,
                          ),
                        ],
                        onSelected: (value) => _enqueuePrefsPatch(
                          _PrefsPatch(audioQuality: value),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: tokens.spaceLg),
                  _SettingsSectionCard(
                    title: l10n.settingsAboutSection,
                    tokens: tokens,
                    children: <Widget>[
                      _AboutRow(tokens: tokens, l10n: l10n),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  const _SettingsSectionCard({
    required this.title,
    required this.tokens,
    required this.children,
  });

  final String title;
  final BiliBeatsTokens tokens;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.only(left: tokens.spaceXs, bottom: tokens.spaceSm),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(tokens.radiusLg),
            border: Border.all(color: tokens.hairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.auth,
    required this.isLoggingOut,
    required this.tokens,
    required this.l10n,
    required this.onLogin,
    required this.onLogout,
  });

  final AuthStatus? auth;
  final bool isLoggingOut;
  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;
  final VoidCallback onLogin;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final isLoggedIn = auth?.loggedIn ?? false;
    final hasDegraded = auth?.degradedReason != null;
    final username = auth?.username?.trim();
    final accountHeading = isLoggedIn
        ? (username != null && username.isNotEmpty
              ? l10n.authLoggedInAs(username)
              : l10n.profileLoggedIn)
        : l10n.profileGuest;

    return Padding(
      padding: EdgeInsets.all(tokens.spaceLg),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackVertically = constraints.maxWidth < 480;
          final profileContent = Row(
            children: <Widget>[
              ArtworkImage(
                url: isLoggedIn ? auth?.avatarUrl : null,
                size: 44,
                borderRadius: BiliBeatsRadii.pill,
                placeholderIcon: Icons.person_rounded,
              ),
              SizedBox(width: tokens.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      accountHeading,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SizedBox(height: 2),
                    Text(
                      isLoggedIn
                          ? (auth?.uid != null
                                ? l10n.authUidLabel(auth!.uid!)
                                : l10n.profileLoggedIn)
                          : l10n.authNotLoggedIn,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (hasDegraded) ...<Widget>[
                      SizedBox(height: tokens.spaceXs),
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 14,
                            color: tokens.toastWarning,
                          ),
                          SizedBox(width: tokens.spaceXs),
                          Expanded(
                            child: Text(
                              l10n.authDegradedNotice,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: tokens.toastWarning),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );

          final actionButton = isLoggedIn
              ? OutlinedButton(
                  key: SettingsPage.logoutButtonKey,
                  onPressed: isLoggingOut ? null : onLogout,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.errorText,
                    side: BorderSide(color: tokens.hairline),
                    backgroundColor: tokens.bgElevated,
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.spaceLg,
                      vertical: tokens.spaceSm,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(l10n.authLogout),
                )
              : FilledButton(
                  key: SettingsPage.loginButtonKey,
                  onPressed: onLogin,
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: onPrimary,
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.spaceLg,
                      vertical: tokens.spaceSm,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(l10n.loginButton),
                );

          if (stackVertically) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                profileContent,
                SizedBox(height: tokens.spaceMd),
                Align(alignment: Alignment.centerLeft, child: actionButton),
              ],
            );
          }

          return Row(
            children: <Widget>[
              Expanded(child: profileContent),
              SizedBox(width: tokens.spaceMd),
              actionButton,
            ],
          );
        },
      ),
    );
  }
}

class _SegmentOption<T> {
  const _SegmentOption({
    required this.key,
    required this.value,
    required this.label,
  });

  final Key key;
  final T value;
  final String label;
}

class _PreferenceRow<T> extends StatelessWidget {
  const _PreferenceRow({
    required this.label,
    required this.selectedValue,
    required this.enabled,
    required this.options,
    required this.tokens,
    required this.onSelected,
  });

  final String label;
  final T? selectedValue;
  final bool enabled;
  final List<_SegmentOption<T>> options;
  final BiliBeatsTokens tokens;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final segments = _SegmentedOptionBar<T>(
      selectedValue: selectedValue,
      enabled: enabled,
      options: options,
      tokens: tokens,
      onSelected: onSelected,
    );

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spaceLg,
        vertical: tokens.spaceMd,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 540) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: tokens.spaceSm),
                segments,
              ],
            );
          }
          return Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(width: tokens.spaceMd),
              Flexible(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: segments,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SegmentedOptionBar<T> extends StatelessWidget {
  const _SegmentedOptionBar({
    required this.selectedValue,
    required this.enabled,
    required this.options,
    required this.tokens,
    required this.onSelected,
  });

  final T? selectedValue;
  final bool enabled;
  final List<_SegmentOption<T>> options;
  final BiliBeatsTokens tokens;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.bgCanvas,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(color: tokens.hairline),
      ),
      child: Wrap(
        spacing: 2,
        runSpacing: 2,
        children: <Widget>[
          for (final option in options)
            _SegmentPill(
              key: option.key,
              label: option.label,
              selected: option.value == selectedValue,
              tokens: tokens,
              onTap: enabled ? () => onSelected(option.value) : null,
            ),
        ],
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    super.key,
    required this.label,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final BiliBeatsTokens tokens;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onTap != null;
    final foreground = !isEnabled
        ? tokens.textTertiary
        : (selected ? tokens.accent : tokens.textPrimary);
    return Material(
      color: (selected && isEnabled) ? tokens.accentSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(tokens.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.radiusSm),
        hoverColor: selected ? tokens.accentSoft : tokens.hoverOverlay,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: tokens.spaceMd,
            vertical: 6,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({
    required this.tokens,
    required this.l10n,
  });

  final BiliBeatsTokens tokens;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(tokens.spaceLg),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tokens.accent,
              borderRadius: BorderRadius.circular(tokens.radiusSm),
            ),
            child: const Icon(
              Icons.graphic_eq_rounded,
              size: 22,
              color: Colors.white,
            ),
          ),
          SizedBox(width: tokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l10n.appTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                SizedBox(height: 2),
                Text(
                  l10n.settingsAboutDescription,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          SizedBox(width: tokens.spaceMd),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.settingsVersionLabel,
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 2),
              Text(
                SettingsPage.appVersion,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: tokens.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
