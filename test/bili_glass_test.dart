import 'package:bilibeats/core/design_system/tokens.dart';
import 'package:bilibeats/core/theme/app_theme.dart';
import 'package:bilibeats/shared/widgets/bili_glass.dart';
import 'package:bilibeats/shared/widgets/liquid_glass_surface.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:real_liquid_glass/real_liquid_glass.dart';

void main() {
  testWidgets(
    'BiliGlass keeps LiquidGlassSurface fallback off native Apple platforms',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: BiliBeatsTheme.light(),
            home: const Scaffold(
              body: BiliGlass(
                variant: LiquidGlassVariant.capsule,
                child: SizedBox(width: 120, height: 44, child: Text('Search')),
              ),
            ),
          ),
        ),
      );

      expect(LiquidGlass.isNativePlatform, isFalse);
      expect(find.byType(BiliGlass), findsOneWidget);
      expect(find.byType(LiquidGlassSurface), findsOneWidget);
      expect(find.byType(LiquidGlassContainer), findsNothing);
      expect(
        tester
            .widget<LiquidGlassSurface>(find.byType(LiquidGlassSurface))
            .variant,
        LiquidGlassVariant.capsule,
      );
    },
  );

  testWidgets('dense BiliGlass uses the opaque player bar fill on fallback', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: BiliBeatsTheme.light(),
          home: const Scaffold(
            body: BiliGlass(
              dense: true,
              child: SizedBox(width: 240, height: 76, child: Text('Dock')),
            ),
          ),
        ),
      ),
    );

    expect(
      tester
          .widget<LiquidGlassSurface>(find.byType(LiquidGlassSurface))
          .fillOverride,
      BiliBeatsTheme.light().extension<BiliBeatsTokens>()!.drawerFill,
    );
  });

  testWidgets('frosted BiliGlass uses the translucent player bar fill', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: BiliBeatsTheme.light(),
          home: const Scaffold(
            body: BiliGlass(
              frosted: true,
              child: SizedBox(width: 240, height: 76, child: Text('Dock')),
            ),
          ),
        ),
      ),
    );

    expect(
      tester
          .widget<LiquidGlassSurface>(find.byType(LiquidGlassSurface))
          .fillOverride,
      BiliBeatsTheme.light().extension<BiliBeatsTokens>()!.playerBarFill,
    );
  });

  testWidgets('BiliGlassGroup is a passthrough off native Apple platforms', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: BiliGlassGroup(child: Text('chrome'))),
    );

    expect(find.text('chrome'), findsOneWidget);
    expect(find.byType(AppKitView), findsNothing);
  });
}
