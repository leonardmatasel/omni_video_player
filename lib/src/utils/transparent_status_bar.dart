import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Mimics the status bar height and applies a system UI overlay style, for layouts
/// without an AppBar (notably fullscreen). Implements [PreferredSizeWidget].
class TransparentStatusBar extends StatelessWidget
    implements PreferredSizeWidget {
  /// The [MediaQueryData] from which the top padding (status bar height) is derived.
  final MediaQueryData mediaQueryData;

  /// Optional style for the system overlays (status bar icons and background color).
  final SystemUiOverlayStyle? systemUiOverlayStyle;

  /// Creates a [TransparentStatusBar] that occupies the status bar height
  /// and applies the given [systemUiOverlayStyle].
  const TransparentStatusBar({
    super.key,
    required this.mediaQueryData,
    this.systemUiOverlayStyle,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      toolbarHeight: preferredSize.height,
      systemOverlayStyle: systemUiOverlayStyle,
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(mediaQueryData.padding.top);
}
