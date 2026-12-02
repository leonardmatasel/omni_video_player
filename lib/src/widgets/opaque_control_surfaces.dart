import 'package:flutter/widgets.dart';

/// Inherited flag: control surfaces use an opaque background instead of translucent.
/// Set for players over a WebView with native controls (the YouTube IFrame), so ours mask them.
class OpaqueControlSurfaces extends InheritedWidget {
  const OpaqueControlSurfaces({
    super.key,
    required this.opaque,
    required super.child,
  });

  /// Whether control surfaces should be drawn fully opaque.
  final bool opaque;

  /// Returns the nearest [opaque] value, or `false` when there is no ancestor.
  static bool of(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<OpaqueControlSurfaces>();
    return inherited?.opaque ?? false;
  }

  @override
  bool updateShouldNotify(OpaqueControlSurfaces oldWidget) =>
      opaque != oldWidget.opaque;
}
