import 'package:flutter/widgets.dart';
import 'package:omni_video_player/src/utils/accessibility/reduce_motion.dart';

/// Fades its child in and out by opacity. When hidden the child is non-interactive,
/// so it does not receive gestures. Use for controls, toolbars and overlays.
class AnimatedFadeVisibility extends StatelessWidget {
  /// Whether the [child] should be visible and interactive.
  final bool visible;

  /// The widget to fade in/out.
  final Widget child;

  /// The duration of the fade animation.
  ///
  /// Defaults to 300ms.
  final Duration duration;

  /// The animation curve used for the fade transition.
  ///
  /// Defaults to [Curves.easeInOut].
  final Curve curve;

  /// Optional parameter to control whether the widget should
  /// fade in immediately or wait for visibility changes.
  final bool animateOnInit;

  const AnimatedFadeVisibility({
    super.key,
    required this.visible,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeInOut,
    this.animateOnInit = false,
  });

  @override
  Widget build(BuildContext context) {
    final instant = (animateOnInit && visible) || reduceMotionOf(context);
    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: instant ? Duration.zero : duration,
      curve: curve,
      child: IgnorePointer(ignoring: !visible, child: child),
    );
  }
}
