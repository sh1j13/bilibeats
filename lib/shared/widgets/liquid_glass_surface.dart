import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/bridge/app_providers.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/window_accessibility.dart';

/// Material presets for [LiquidGlassSurface].
enum LiquidGlassVariant {
  /// Primary floating islands (sidebar, bottom dock, queue drawer).
  island,

  /// Lightweight pill/capsule controls (top search bar, utility toggles, pills).
  capsule,

  /// Denser glass backing for modal dialogs requiring crisp readability.
  modal,

  /// Smoked dark glass resolving [BiliBeatsTokens.dark] regardless of app theme,
  /// for controls floating over the dark `LyricsOverlay` canvas.
  darkOverlay,
}

/// Reusable Liquid Glass surface primitive combining optional shared
/// [BackdropFilter.grouped] blur, multi-stop translucent tint, inner top sheen,
/// directional Fresnel highlight border, and floating drop shadow.
///
/// When `reducedMotion` is `true` (or `appPreferencesProvider` reports
/// `motionMode == 'reduced'` while `reducedMotion == null`), zero
/// [BackdropFilter] widgets are mounted and the surface fills with
/// [BiliBeatsTokens.glassFillDense] while preserving geometry, rim, and shadow.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.variant = LiquidGlassVariant.island,
    this.borderRadius,
    this.padding,
    this.useBackdropGroup = true,
    this.reducedMotion,
    this.showShadow = true,
    this.fillOverride,
  });

  /// Key attached to the Fresnel specular border [CustomPaint].
  static const borderPaintKey = ValueKey<String>('liquid_glass_border_paint');

  /// Key attached to the exterior-clipped floating drop shadow [CustomPaint].
  static const shadowPaintKey = ValueKey<String>('liquid_glass_shadow_paint');

  final Widget child;
  final LiquidGlassVariant variant;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool useBackdropGroup;
  final bool? reducedMotion;
  final bool showShadow;
  final Color? fillOverride;

  static const double _modalBlurSigma = 28.0;
  static const double _borderStrokeWidth = 1.1;

  BorderRadius _resolveBorderRadius() {
    if (borderRadius != null) {
      return borderRadius!;
    }
    return switch (variant) {
      LiquidGlassVariant.island => BorderRadius.circular(
        BiliBeatsLayout.islandRadius,
      ),
      LiquidGlassVariant.capsule => BiliBeatsRadii.borderPill,
      LiquidGlassVariant.modal => BorderRadius.circular(
        BiliBeatsLayout.islandRadius,
      ),
      LiquidGlassVariant.darkOverlay => BiliBeatsRadii.borderPill,
    };
  }

  double _resolveBlurSigma() {
    return switch (variant) {
      LiquidGlassVariant.island => BiliBeatsLayout.glassBlurSigma,
      LiquidGlassVariant.capsule => BiliBeatsLayout.glassBlurSigmaLight,
      LiquidGlassVariant.modal => _modalBlurSigma,
      LiquidGlassVariant.darkOverlay => BiliBeatsLayout.glassBlurSigmaLight,
    };
  }

  Color _resolveFillColor(
    BiliBeatsTokens tokens, {
    required bool effectiveReducedMotion,
  }) {
    if (fillOverride != null) {
      return fillOverride!;
    }
    if (effectiveReducedMotion) {
      return tokens.glassFillDense;
    }
    return switch (variant) {
      LiquidGlassVariant.island => tokens.glassFill,
      LiquidGlassVariant.capsule => tokens.glassFillSubtle,
      LiquidGlassVariant.modal => tokens.glassFillDense,
      LiquidGlassVariant.darkOverlay => tokens.glassFillSubtle,
    };
  }

  List<BoxShadow> _resolveShadows(BiliBeatsTokens tokens) {
    if (!showShadow) {
      return const <BoxShadow>[];
    }
    final shadow = tokens.glassShadow;
    return switch (variant) {
      LiquidGlassVariant.island => <BoxShadow>[
        BoxShadow(color: shadow, blurRadius: 28, offset: const Offset(0, 10)),
        BoxShadow(
          color: shadow.withValues(alpha: shadow.a * 0.45),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
      LiquidGlassVariant.capsule => <BoxShadow>[
        BoxShadow(
          color: shadow.withValues(alpha: shadow.a * 0.72),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
        BoxShadow(
          color: shadow.withValues(alpha: shadow.a * 0.32),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ],
      LiquidGlassVariant.modal => <BoxShadow>[
        BoxShadow(color: shadow, blurRadius: 40, offset: const Offset(0, 18)),
        BoxShadow(
          color: shadow.withValues(alpha: shadow.a * 0.50),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
      LiquidGlassVariant.darkOverlay => <BoxShadow>[
        BoxShadow(
          color: shadow.withValues(alpha: shadow.a * 0.65),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: shadow.withValues(alpha: shadow.a * 0.30),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ],
    };
  }

  Widget _buildSurface(
    BuildContext context, {
    required bool effectiveReducedMotion,
    required Widget content,
  }) {
    final tokens = variant == LiquidGlassVariant.darkOverlay
        ? BiliBeatsTokens.dark
        : BiliBeatsTokens.of(context);
    final resolvedRadius = _resolveBorderRadius();
    final prefersOpaque = WindowAccessibility.prefersOpaqueSurfaces(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final fillColor = prefersOpaque
        ? tokens.bgElevated
        : _resolveFillColor(
            tokens,
            effectiveReducedMotion: effectiveReducedMotion,
          );
    final textDirection = Directionality.maybeOf(context);

    final innerContent = padding != null
        ? Padding(padding: padding!, child: content)
        : content;

    final surfaceBody = CustomPaint(
      key: LiquidGlassSurface.borderPaintKey,
      foregroundPainter: _LiquidGlassBorderPainter(
        borderRadius: resolvedRadius,
        topColor: highContrast ? tokens.textSecondary : tokens.glassSpecularTop,
        bottomColor: highContrast
            ? tokens.textSecondary
            : tokens.glassSpecularBottom,
        strokeWidth: _borderStrokeWidth,
        textDirection: textDirection,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(color: fillColor),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: prefersOpaque
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const <double>[0.0, 0.42],
                    colors: <Color>[
                      tokens.glassInnerGlow,
                      tokens.glassInnerGlow.withValues(alpha: 0.0),
                    ],
                  ),
          ),
          child: Material(type: MaterialType.transparency, child: innerContent),
        ),
      ),
    );

    final Widget blurredOrSolid;
    if (prefersOpaque || effectiveReducedMotion) {
      blurredOrSolid = surfaceBody;
    } else {
      final sigma = _resolveBlurSigma();
      final filter = ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);
      final canGroup = useBackdropGroup && BackdropGroup.of(context) != null;
      blurredOrSolid = canGroup
          ? BackdropFilter.grouped(filter: filter, child: surfaceBody)
          : BackdropFilter(filter: filter, child: surfaceBody);
    }

    final clipped = ClipRRect(
      borderRadius: resolvedRadius,
      child: blurredOrSolid,
    );

    if (!showShadow) {
      return clipped;
    }

    return CustomPaint(
      key: LiquidGlassSurface.shadowPaintKey,
      painter: _LiquidGlassShadowPainter(
        borderRadius: resolvedRadius,
        shadows: _resolveShadows(tokens),
        textDirection: textDirection,
      ),
      child: clipped,
    );
  }

  @override
  Widget build(BuildContext context) {
    final explicitReducedMotion = reducedMotion;
    if (explicitReducedMotion != null) {
      return _buildSurface(
        context,
        effectiveReducedMotion: explicitReducedMotion,
        content: child,
      );
    }

    return Consumer(
      child: child,
      builder: (context, ref, stableChild) {
        final isReduced = ref.watch(
          appPreferencesProvider.select(
            (async) =>
                async.value?.motionMode.trim().toLowerCase() == 'reduced',
          ),
        );
        return _buildSurface(
          context,
          effectiveReducedMotion: isReduced,
          content: stableChild!,
        );
      },
    );
  }
}

class _LiquidGlassShadowPainter extends CustomPainter {
  const _LiquidGlassShadowPainter({
    required this.borderRadius,
    required this.shadows,
    required this.textDirection,
  });

  final BorderRadius borderRadius;
  final List<BoxShadow> shadows;
  final TextDirection? textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || shadows.isEmpty) {
      return;
    }
    final rect = Offset.zero & size;
    final innerRRect = borderRadius.resolve(textDirection).toRRect(rect);

    double maxPad = 0;
    for (final shadow in shadows) {
      final pad =
          shadow.blurSigma * 3.0 +
          shadow.spreadRadius.abs() +
          math.max(shadow.offset.dx.abs(), shadow.offset.dy.abs());
      if (pad > maxPad) {
        maxPad = pad;
      }
    }
    final outerRect = rect.inflate(maxPad + 8.0);
    final clipPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(outerRect)
      ..addRRect(innerRRect);

    canvas.save();
    canvas.clipPath(clipPath);
    for (final shadow in shadows) {
      final shadowRRect = innerRRect
          .shift(shadow.offset)
          .inflate(shadow.spreadRadius);
      final paint = Paint()
        ..color = shadow.color
        ..maskFilter = shadow.blurSigma > 0
            ? MaskFilter.blur(shadow.blurStyle, shadow.blurSigma)
            : null;
      canvas.drawRRect(shadowRRect, paint);
    }
    canvas.restore();
  }

  static bool _shadowsEqual(List<BoxShadow> a, List<BoxShadow> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassShadowPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.textDirection != textDirection ||
        !_shadowsEqual(oldDelegate.shadows, shadows);
  }
}

class _LiquidGlassBorderPainter extends CustomPainter {
  const _LiquidGlassBorderPainter({
    required this.borderRadius,
    required this.topColor,
    required this.bottomColor,
    required this.strokeWidth,
    required this.textDirection,
  });

  final BorderRadius borderRadius;
  final Color topColor;
  final Color bottomColor;
  final double strokeWidth;
  final TextDirection? textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final rect = Offset.zero & size;
    final rrect = borderRadius
        .resolve(textDirection)
        .toRRect(rect)
        .deflate(strokeWidth * 0.5);
    final midColor = Color.lerp(topColor, bottomColor, 0.72) ?? bottomColor;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const <double>[0.0, 0.45, 1.0],
        colors: <Color>[topColor, midColor, bottomColor],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassBorderPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.topColor != topColor ||
        oldDelegate.bottomColor != bottomColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.textDirection != textDirection;
  }
}
