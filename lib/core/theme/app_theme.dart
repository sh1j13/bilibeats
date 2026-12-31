import 'package:material_ui/material_ui.dart';

import '../design_system/tokens.dart';

/// Builds crisp Apple Music–inspired Light and Dark [ThemeData] presets
/// wired to [BiliBeatsTokens].
abstract final class BiliBeatsTheme {
  static ThemeData light() =>
      _build(brightness: Brightness.light, tokens: BiliBeatsTokens.light);

  static ThemeData dark() =>
      _build(brightness: Brightness.dark, tokens: BiliBeatsTokens.dark);

  static ThemeData _build({
    required Brightness brightness,
    required BiliBeatsTokens tokens,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: Colors.white,
      primaryContainer: tokens.accentSoft,
      onPrimaryContainer: tokens.accent,
      secondary: tokens.textPrimary,
      onSecondary: tokens.bgCanvas,
      secondaryContainer: tokens.bgSurface,
      onSecondaryContainer: tokens.textPrimary,
      error: tokens.errorText,
      onError: isDark ? const Color(0xFF1D1D1F) : Colors.white,
      surface: tokens.bgCanvas,
      onSurface: tokens.textPrimary,
      surfaceContainerLowest: tokens.bgCanvas,
      surfaceContainerLow: tokens.bgSidebar,
      surfaceContainer: tokens.bgSurface,
      surfaceContainerHigh: tokens.bgElevated,
      surfaceContainerHighest: tokens.bgElevated,
      onSurfaceVariant: tokens.textSecondary,
      outline: tokens.hairline,
      outlineVariant: tokens.hairline,
      shadow: tokens.shadowColor,
      scrim: Colors.black54,
      inverseSurface: isDark
          ? BiliBeatsTokens.light.bgElevated
          : BiliBeatsTokens.dark.bgElevated,
      onInverseSurface: isDark
          ? BiliBeatsTokens.light.textPrimary
          : BiliBeatsTokens.dark.textPrimary,
      inversePrimary: isDark
          ? BiliBeatsTokens.light.accent
          : BiliBeatsTokens.dark.accent,
    );

    final baseText = isDark
        ? Typography.material2021().white
        : Typography.material2021().black;
    final textTheme = baseText
        .apply(bodyColor: tokens.textPrimary, displayColor: tokens.textPrimary)
        .copyWith(
          headlineMedium: baseText.headlineMedium?.copyWith(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: tokens.textPrimary,
          ),
          titleLarge: baseText.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: tokens.textPrimary,
          ),
          titleMedium: baseText.titleMedium?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            color: tokens.textPrimary,
          ),
          titleSmall: baseText.titleSmall?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
            color: tokens.textPrimary,
          ),
          bodyMedium: baseText.bodyMedium?.copyWith(
            fontSize: 13,
            height: 1.35,
            color: tokens.textPrimary,
          ),
          bodySmall: baseText.bodySmall?.copyWith(
            fontSize: 12,
            height: 1.3,
            color: tokens.textSecondary,
          ),
          labelSmall: baseText.labelSmall?.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: tokens.textTertiary,
          ),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.bgCanvas,
      canvasColor: tokens.bgCanvas,
      dividerColor: tokens.hairline,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      dividerTheme: DividerThemeData(
        color: tokens.hairline,
        thickness: 1,
        space: 1,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: tokens.textSecondary,
          hoverColor: tokens.hoverOverlay,
          highlightColor: tokens.accentSoft,
          padding: EdgeInsets.all(tokens.spaceSm),
          minimumSize: const Size(34, 34),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusSm),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3,
        activeTrackColor: tokens.accent,
        inactiveTrackColor: isDark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.black.withValues(alpha: 0.12),
        thumbColor: tokens.textPrimary,
        overlayColor: tokens.accentSoft,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 5,
          elevation: 0,
          pressedElevation: 1,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
        padding: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.bgSurface,
        isDense: true,
        hintStyle: TextStyle(fontSize: 13, color: tokens.textTertiary),
        contentPadding: EdgeInsets.symmetric(
          horizontal: tokens.spaceMd,
          vertical: tokens.spaceSm,
        ),
        border: OutlineInputBorder(
          borderRadius: BiliBeatsRadii.borderPill,
          borderSide: BorderSide(color: tokens.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BiliBeatsRadii.borderPill,
          borderSide: BorderSide(color: tokens.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BiliBeatsRadii.borderPill,
          borderSide: BorderSide(color: tokens.accent, width: 1.2),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 450),
        decoration: BoxDecoration(
          color: tokens.toastInfo,
          borderRadius: BorderRadius.circular(tokens.radiusSm),
        ),
        textStyle: TextStyle(
          fontSize: 12,
          color: isDark ? tokens.textPrimary : Colors.white,
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll<double>(6),
        radius: const Radius.circular(BiliBeatsRadii.pill),
        thumbColor: WidgetStatePropertyAll<Color>(
          isDark
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.black.withValues(alpha: 0.16),
        ),
      ),
    );
  }
}
