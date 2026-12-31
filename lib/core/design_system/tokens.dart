import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Centralized spacing scale (`4 / 8 / 12 / 16 / 24 / 32`).
abstract final class BiliBeatsSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Centralized corner-radius scale (`8 / 12 / 16 / 999`).
abstract final class BiliBeatsRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double pill = 999;

  static const BorderRadius borderSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius borderMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius borderLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius borderPill = BorderRadius.all(
    Radius.circular(pill),
  );
}

/// Centralized motion durations and curves.
abstract final class BiliBeatsMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration medium = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 360);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;
}

/// Shared desktop shell dimensions.
abstract final class BiliBeatsLayout {
  static const double sidebarWidth = 192;
  static const double sidebarCompactWidth = 168;
  static const double compactBreakpoint = 1080;
  static const double iconRailBreakpoint = 900;
  static const double iconRailWidth = 56;
  static const double splitQueueBreakpoint = 1080;
  static const double chromeControlHeight = 36;
  static const double topBarHeight = 56;
  static const double playerBarHeight = 76;
  static const double lyricsDockMaxWidth = 960;
  static const double queueDrawerWidth = 320;
  static const double queueDrawerMinWidth = 320;
  static const double queueDrawerMaxWidth = 360;
  static const double queuePlayerRatio = 0.34;

  /// Queue column width tracks the player bar so the right list stays in
  /// proportion with the dock below it.
  static double queueDrawerWidthFor({
    required double windowWidth,
    required double sidebarWidth,
  }) {
    final playerWidth =
        windowWidth -
        (sidebarWidth + islandMargin + sideGutter) -
        playerRightInset;
    return (playerWidth * queuePlayerRatio)
        .clamp(queueDrawerMinWidth, queueDrawerMaxWidth)
        .roundToDouble();
  }

  static const double islandMargin = 12;

  /// Blank space on both sides of the content column, player bar, and queue.
  static const double sideGutter = 32;

  /// Player and queue stop at the list edge, inside the page padding.
  static const double playerRightInset = sideGutter + BiliBeatsSpacing.xl;
  static const double accountDockInset = 14;
  static const double islandRadius = 20;
  static const double dockRadius = 38;
  static const double capsuleHeight = 44;
  static const double glassBlurSigma = 24;
  static const double glassBlurSigmaLight = 18;
}

/// Apple Music–inspired color, surface, border, spacing, radius, and motion
/// tokens exposed via [ThemeExtension].
@immutable
class BiliBeatsTokens extends ThemeExtension<BiliBeatsTokens> {
  const BiliBeatsTokens({
    required this.bgCanvas,
    required this.bgSidebar,
    required this.bgSurface,
    required this.bgElevated,
    required this.accent,
    required this.accentSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.hairline,
    required this.hoverOverlay,
    required this.playerBarFill,
    required this.drawerFill,
    required this.toastInfo,
    required this.toastInfoForeground,
    required this.toastWarning,
    required this.toastWarningForeground,
    required this.toastError,
    required this.toastErrorForeground,
    required this.errorText,
    required this.shadowColor,
    required this.glassFill,
    required this.glassFillDense,
    required this.glassFillSubtle,
    required this.glassSpecularTop,
    required this.glassSpecularBottom,
    required this.glassInnerGlow,
    required this.glassShadow,
    required this.modalBarrier,
    this.spaceXs = BiliBeatsSpacing.xs,
    this.spaceSm = BiliBeatsSpacing.sm,
    this.spaceMd = BiliBeatsSpacing.md,
    this.spaceLg = BiliBeatsSpacing.lg,
    this.spaceXl = BiliBeatsSpacing.xl,
    this.space2xl = BiliBeatsSpacing.xxl,
    this.radiusSm = BiliBeatsRadii.sm,
    this.radiusMd = BiliBeatsRadii.md,
    this.radiusLg = BiliBeatsRadii.lg,
    this.radiusPill = BiliBeatsRadii.pill,
    this.motionFast = BiliBeatsMotion.fast,
    this.motionMedium = BiliBeatsMotion.medium,
    this.motionSlow = BiliBeatsMotion.slow,
    this.curveStandard = BiliBeatsMotion.standard,
    this.curveEmphasized = BiliBeatsMotion.emphasized,
  });

  final Color bgCanvas;
  final Color bgSidebar;
  final Color bgSurface;
  final Color bgElevated;
  final Color accent;
  final Color accentSoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color hairline;
  final Color hoverOverlay;
  final Color playerBarFill;
  final Color drawerFill;
  final Color toastInfo;
  final Color toastInfoForeground;
  final Color toastWarning;
  final Color toastWarningForeground;
  final Color toastError;
  final Color toastErrorForeground;
  final Color errorText;
  final Color shadowColor;
  final Color glassFill;
  final Color glassFillDense;
  final Color glassFillSubtle;
  final Color glassSpecularTop;
  final Color glassSpecularBottom;
  final Color glassInnerGlow;
  final Color glassShadow;
  final Color modalBarrier;

  final double spaceXs;
  final double spaceSm;
  final double spaceMd;
  final double spaceLg;
  final double spaceXl;
  final double space2xl;

  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final double radiusPill;

  final Duration motionFast;
  final Duration motionMedium;
  final Duration motionSlow;
  final Curve curveStandard;
  final Curve curveEmphasized;

  static const BiliBeatsTokens light = BiliBeatsTokens(
    bgCanvas: Color(0xFFF5F5F7),
    bgSidebar: Color(0xFFEFEFF4),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFFFFFFF),
    accent: Color(0xFFE11D48),
    accentSoft: Color(0x29E11D48),
    textPrimary: Color(0xFF1D1D1F),
    textSecondary: Color(0xFF5C5C61),
    textTertiary: Color(0xFF6E6E73),
    hairline: Color(0x1A000000),
    hoverOverlay: Color(0x0A000000),
    playerBarFill: Color(0xF2FFFFFF),
    drawerFill: Color(0xF5FFFFFF),
    toastInfo: Color(0xFF1D1D1F),
    toastInfoForeground: Color(0xFFFFFFFF),
    toastWarning: Color(0xFFB45309),
    toastWarningForeground: Color(0xFFFFFFFF),
    toastError: Color(0xFFDC2626),
    toastErrorForeground: Color(0xFFFFFFFF),
    errorText: Color(0xFFB91C1C),
    shadowColor: Color(0x14000000),
    glassFill: Color(0xE6FFFFFF),
    glassFillDense: Color(0xF2FFFFFF),
    glassFillSubtle: Color(0xE6F7F7F8),
    glassSpecularTop: Color(0xCCFFFFFF),
    glassSpecularBottom: Color(0x33FFFFFF),
    glassInnerGlow: Color(0x33FFFFFF),
    glassShadow: Color(0x1A000000),
    modalBarrier: Color(0x38000000),
  );

  static const BiliBeatsTokens dark = BiliBeatsTokens(
    bgCanvas: Color(0xFF000000),
    bgSidebar: Color(0xFF1C1C1E),
    bgSurface: Color(0xFF1C1C1E),
    bgElevated: Color(0xFF2C2C2E),
    accent: Color(0xFFE11D48),
    accentSoft: Color(0x33E11D48),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFFAEAEB2),
    textTertiary: Color(0xFF8E8E93),
    hairline: Color.from(alpha: 0.12, red: 1.0, green: 1.0, blue: 1.0),
    hoverOverlay: Color(0x14FFFFFF),
    playerBarFill: Color(0xF21C1C1E),
    drawerFill: Color(0xF51C1C1E),
    toastInfo: Color(0xFF2C2C2E),
    toastInfoForeground: Color(0xFFFFFFFF),
    toastWarning: Color(0xFFF59E0B),
    toastWarningForeground: Color(0xFF1D1D1F),
    toastError: Color(0xFFDC2626),
    toastErrorForeground: Color(0xFFFFFFFF),
    errorText: Color(0xFFFF6B63),
    shadowColor: Color(0x66000000),
    glassFill: Color(0xF01C1C1E),
    glassFillDense: Color(0xF52C2C2E),
    glassFillSubtle: Color(0xEB1C1C1E),
    glassSpecularTop: Color(0x42FFFFFF),
    glassSpecularBottom: Color(0x14FFFFFF),
    glassInnerGlow: Color(0x0DFFFFFF),
    glassShadow: Color(0x66000000),
    modalBarrier: Color(0x66000000),
  );

  /// Retrieves [BiliBeatsTokens] from the current [Theme], falling back to the
  /// matching brightness preset if not explicitly attached.
  static BiliBeatsTokens of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<BiliBeatsTokens>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  BiliBeatsTokens copyWith({
    Color? bgCanvas,
    Color? bgSidebar,
    Color? bgSurface,
    Color? bgElevated,
    Color? accent,
    Color? accentSoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? hairline,
    Color? hoverOverlay,
    Color? playerBarFill,
    Color? drawerFill,
    Color? toastInfo,
    Color? toastInfoForeground,
    Color? toastWarning,
    Color? toastWarningForeground,
    Color? toastError,
    Color? toastErrorForeground,
    Color? errorText,
    Color? shadowColor,
    Color? glassFill,
    Color? glassFillDense,
    Color? glassFillSubtle,
    Color? glassSpecularTop,
    Color? glassSpecularBottom,
    Color? glassInnerGlow,
    Color? glassShadow,
    Color? modalBarrier,
    double? spaceXs,
    double? spaceSm,
    double? spaceMd,
    double? spaceLg,
    double? spaceXl,
    double? space2xl,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    double? radiusPill,
    Duration? motionFast,
    Duration? motionMedium,
    Duration? motionSlow,
    Curve? curveStandard,
    Curve? curveEmphasized,
  }) {
    return BiliBeatsTokens(
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSidebar: bgSidebar ?? this.bgSidebar,
      bgSurface: bgSurface ?? this.bgSurface,
      bgElevated: bgElevated ?? this.bgElevated,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      hairline: hairline ?? this.hairline,
      hoverOverlay: hoverOverlay ?? this.hoverOverlay,
      playerBarFill: playerBarFill ?? this.playerBarFill,
      drawerFill: drawerFill ?? this.drawerFill,
      toastInfo: toastInfo ?? this.toastInfo,
      toastInfoForeground: toastInfoForeground ?? this.toastInfoForeground,
      toastWarning: toastWarning ?? this.toastWarning,
      toastWarningForeground:
          toastWarningForeground ?? this.toastWarningForeground,
      toastError: toastError ?? this.toastError,
      toastErrorForeground: toastErrorForeground ?? this.toastErrorForeground,
      errorText: errorText ?? this.errorText,
      shadowColor: shadowColor ?? this.shadowColor,
      glassFill: glassFill ?? this.glassFill,
      glassFillDense: glassFillDense ?? this.glassFillDense,
      glassFillSubtle: glassFillSubtle ?? this.glassFillSubtle,
      glassSpecularTop: glassSpecularTop ?? this.glassSpecularTop,
      glassSpecularBottom: glassSpecularBottom ?? this.glassSpecularBottom,
      glassInnerGlow: glassInnerGlow ?? this.glassInnerGlow,
      glassShadow: glassShadow ?? this.glassShadow,
      modalBarrier: modalBarrier ?? this.modalBarrier,
      spaceXs: spaceXs ?? this.spaceXs,
      spaceSm: spaceSm ?? this.spaceSm,
      spaceMd: spaceMd ?? this.spaceMd,
      spaceLg: spaceLg ?? this.spaceLg,
      spaceXl: spaceXl ?? this.spaceXl,
      space2xl: space2xl ?? this.space2xl,
      radiusSm: radiusSm ?? this.radiusSm,
      radiusMd: radiusMd ?? this.radiusMd,
      radiusLg: radiusLg ?? this.radiusLg,
      radiusPill: radiusPill ?? this.radiusPill,
      motionFast: motionFast ?? this.motionFast,
      motionMedium: motionMedium ?? this.motionMedium,
      motionSlow: motionSlow ?? this.motionSlow,
      curveStandard: curveStandard ?? this.curveStandard,
      curveEmphasized: curveEmphasized ?? this.curveEmphasized,
    );
  }

  @override
  BiliBeatsTokens lerp(ThemeExtension<BiliBeatsTokens>? other, double t) {
    if (other is! BiliBeatsTokens) {
      return this;
    }
    return BiliBeatsTokens(
      bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t) ?? bgCanvas,
      bgSidebar: Color.lerp(bgSidebar, other.bgSidebar, t) ?? bgSidebar,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t) ?? bgSurface,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t) ?? bgElevated,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t) ?? accentSoft,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textTertiary:
          Color.lerp(textTertiary, other.textTertiary, t) ?? textTertiary,
      hairline: Color.lerp(hairline, other.hairline, t) ?? hairline,
      hoverOverlay:
          Color.lerp(hoverOverlay, other.hoverOverlay, t) ?? hoverOverlay,
      playerBarFill:
          Color.lerp(playerBarFill, other.playerBarFill, t) ?? playerBarFill,
      drawerFill: Color.lerp(drawerFill, other.drawerFill, t) ?? drawerFill,
      toastInfo: Color.lerp(toastInfo, other.toastInfo, t) ?? toastInfo,
      toastInfoForeground:
          Color.lerp(toastInfoForeground, other.toastInfoForeground, t) ??
          toastInfoForeground,
      toastWarning:
          Color.lerp(toastWarning, other.toastWarning, t) ?? toastWarning,
      toastWarningForeground:
          Color.lerp(toastWarningForeground, other.toastWarningForeground, t) ??
          toastWarningForeground,
      toastError: Color.lerp(toastError, other.toastError, t) ?? toastError,
      toastErrorForeground:
          Color.lerp(toastErrorForeground, other.toastErrorForeground, t) ??
          toastErrorForeground,
      errorText: Color.lerp(errorText, other.errorText, t) ?? errorText,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t) ?? shadowColor,
      glassFill: Color.lerp(glassFill, other.glassFill, t) ?? glassFill,
      glassFillDense:
          Color.lerp(glassFillDense, other.glassFillDense, t) ?? glassFillDense,
      glassFillSubtle:
          Color.lerp(glassFillSubtle, other.glassFillSubtle, t) ??
          glassFillSubtle,
      glassSpecularTop:
          Color.lerp(glassSpecularTop, other.glassSpecularTop, t) ??
          glassSpecularTop,
      glassSpecularBottom:
          Color.lerp(glassSpecularBottom, other.glassSpecularBottom, t) ??
          glassSpecularBottom,
      glassInnerGlow:
          Color.lerp(glassInnerGlow, other.glassInnerGlow, t) ?? glassInnerGlow,
      glassShadow: Color.lerp(glassShadow, other.glassShadow, t) ?? glassShadow,
      modalBarrier:
          Color.lerp(modalBarrier, other.modalBarrier, t) ?? modalBarrier,
      spaceXs: lerpDouble(spaceXs, other.spaceXs, t) ?? spaceXs,
      spaceSm: lerpDouble(spaceSm, other.spaceSm, t) ?? spaceSm,
      spaceMd: lerpDouble(spaceMd, other.spaceMd, t) ?? spaceMd,
      spaceLg: lerpDouble(spaceLg, other.spaceLg, t) ?? spaceLg,
      spaceXl: lerpDouble(spaceXl, other.spaceXl, t) ?? spaceXl,
      space2xl: lerpDouble(space2xl, other.space2xl, t) ?? space2xl,
      radiusSm: lerpDouble(radiusSm, other.radiusSm, t) ?? radiusSm,
      radiusMd: lerpDouble(radiusMd, other.radiusMd, t) ?? radiusMd,
      radiusLg: lerpDouble(radiusLg, other.radiusLg, t) ?? radiusLg,
      radiusPill: lerpDouble(radiusPill, other.radiusPill, t) ?? radiusPill,
      motionFast: t < 0.5 ? motionFast : other.motionFast,
      motionMedium: t < 0.5 ? motionMedium : other.motionMedium,
      motionSlow: t < 0.5 ? motionSlow : other.motionSlow,
      curveStandard: t < 0.5 ? curveStandard : other.curveStandard,
      curveEmphasized: t < 0.5 ? curveEmphasized : other.curveEmphasized,
    );
  }
}
