import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:real_liquid_glass/real_liquid_glass.dart';

import '../../core/bridge/app_providers.dart';
import '../../core/design_system/tokens.dart';
import '../../core/design_system/window_accessibility.dart';
import 'liquid_glass_surface.dart';

/// Shared chrome material for BiliBeats floating surfaces.
///
/// macOS hosts Apple's native Liquid Glass (`NSGlassEffectView`) through
/// [LiquidGlassContainer]. Linux, widget tests, reduced motion, and Reduce
/// Transparency keep the existing [LiquidGlassSurface] fallback so layout,
/// contrast, and BackdropGroup behavior stay stable.
class BiliGlass extends StatelessWidget {
  const BiliGlass({
    super.key,
    required this.child,
    this.variant = LiquidGlassVariant.island,
    this.borderRadius,
    this.padding,
    this.useBackdropGroup = true,
    this.reducedMotion,
    this.showShadow = true,
    this.dense = false,
    this.frosted = false,
  });

  final Widget child;
  final LiquidGlassVariant variant;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool useBackdropGroup;
  final bool? reducedMotion;
  final bool showShadow;

  /// Denser fill for chrome that sits over scrolling content, such as the
  /// queue drawer. Native Liquid Glass is otherwise too transparent there.
  final bool dense;

  /// Frosted fill for the floating playback capsule. Native Liquid Glass keeps
  /// the rim, while the fill stays strong enough for controls to remain legible.
  final bool frosted;

  BiliBeatsTokens _tokens(BuildContext context) {
    return variant == LiquidGlassVariant.darkOverlay
        ? BiliBeatsTokens.dark
        : BiliBeatsTokens.of(context);
  }

  Color? _fillOverride(BuildContext context) {
    final tokens = _tokens(context);
    if (dense) {
      return tokens.drawerFill;
    }
    if (frosted) {
      return tokens.playerBarFill;
    }
    return null;
  }

  LiquidGlassSurface _fallback(BuildContext context, {bool? reduced}) {
    return LiquidGlassSurface(
      variant: variant,
      borderRadius: borderRadius,
      padding: padding,
      useBackdropGroup: useBackdropGroup,
      reducedMotion: reduced ?? reducedMotion,
      showShadow: showShadow,
      fillOverride: _fillOverride(context),
      child: child,
    );
  }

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

  LiquidGlassShape _resolveShape() {
    final radius = _resolveBorderRadius().topLeft.x;
    if (variant == LiquidGlassVariant.capsule ||
        radius >= BiliBeatsRadii.pill ||
        radius >= BiliBeatsLayout.dockRadius) {
      return const LiquidGlassShape.capsule();
    }
    return LiquidGlassShape.roundedRectangle(radius);
  }

  Widget _nativeOrFallback(
    BuildContext context, {
    required bool effectiveReducedMotion,
  }) {
    final opaque = WindowAccessibility.prefersOpaqueSurfaces(context);
    if (!LiquidGlass.isNativePlatform || effectiveReducedMotion || opaque) {
      return _fallback(context, reduced: effectiveReducedMotion);
    }

    final fill = _fillOverride(context);
    final shape = _resolveShape();
    final paddedChild = padding == null
        ? child
        : Padding(padding: padding!, child: child);
    final glass = LiquidGlassContainer(
      style: LiquidGlassStyle.regular,
      shape: shape,
      tint: fill,
      child: fill == null
          ? paddedChild
          : ClipRRect(
              borderRadius: shape.capsule
                  ? BiliBeatsRadii.borderPill
                  : _resolveBorderRadius(),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.passthrough,
                children: <Widget>[
                  Positioned.fill(
                    child: IgnorePointer(child: ColoredBox(color: fill)),
                  ),
                  paddedChild,
                ],
              ),
            ),
    );
    if (!shape.capsule) {
      return glass;
    }
    return ClipRRect(
      borderRadius: BiliBeatsRadii.borderPill,
      clipBehavior: Clip.antiAlias,
      child: glass,
    );
  }

  @override
  Widget build(BuildContext context) {
    final explicitReducedMotion = reducedMotion;
    if (explicitReducedMotion != null) {
      return _nativeOrFallback(
        context,
        effectiveReducedMotion: explicitReducedMotion,
      );
    }

    return Consumer(
      child: child,
      builder: (context, ref, _) {
        final isReduced =
            MediaQuery.disableAnimationsOf(context) ||
            ref.watch(
              appPreferencesProvider.select(
                (async) =>
                    async.value?.motionMode.trim().toLowerCase() == 'reduced',
              ),
            );
        return _nativeOrFallback(context, effectiveReducedMotion: isReduced);
      },
    );
  }
}

/// Merges nearby native glass shapes on macOS and stays a passthrough
/// everywhere else.
class BiliGlassGroup extends StatelessWidget {
  const BiliGlassGroup({super.key, required this.child, this.spacing = 8});

  final Widget child;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassGroup(spacing: spacing, child: child);
  }
}
