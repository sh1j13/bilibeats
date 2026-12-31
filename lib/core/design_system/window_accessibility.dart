import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Observes system accessibility settings that request opaque chrome surfaces,
/// combining Flutter's [MediaQuery.highContrastOf] with macOS's
/// `accessibilityDisplayShouldReduceTransparency` preference.
class WindowAccessibility extends StatelessWidget {
  const WindowAccessibility({super.key, required this.child});

  static final Stream<bool> _changes = const EventChannel(
    'bilibeats/window_accessibility',
  ).receiveBroadcastStream().map((Object? value) => value == true).distinct();

  final Widget child;

  static bool prefersOpaqueSurfaces(BuildContext context) =>
      MediaQuery.highContrastOf(context) ||
      (context.dependOnInheritedWidgetOfExactType<_Transparency>()?.reduce ??
          false);

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.macOS) {
      return child;
    }
    return StreamBuilder<bool>(
      stream: _changes,
      builder: (context, snapshot) =>
          _Transparency(reduce: snapshot.data ?? false, child: child),
    );
  }
}

class _Transparency extends InheritedWidget {
  const _Transparency({required this.reduce, required super.child});

  final bool reduce;

  @override
  bool updateShouldNotify(_Transparency oldWidget) =>
      reduce != oldWidget.reduce;
}
