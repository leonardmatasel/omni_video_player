import 'package:flutter/widgets.dart';
import 'package:omni_video_player/src/utils/accessibility/reduce_motion.dart';

/// Like [AnimatedSwitcher], but the new child fades in on top of the old one,
/// which stays opaque and then disappears at once: a fade-over, not a crossfade.
class OverlayTransitionSwitcher extends StatelessWidget {
  /// The widget below this widget in the tree.
  final Widget child;

  /// The duration of the fade animation.
  final Duration duration;

  /// How to size the stack that holds the children.
  final StackFit fit;

  /// Creates an [OverlayTransitionSwitcher] that animates a fade-over between children.
  const OverlayTransitionSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 500),
    this.fit = StackFit.loose,
  });

  @override
  Widget build(BuildContext context) {
    final duration = reduceMotionOf(context) ? Duration.zero : this.duration;
    return AnimatedSwitcher(
      switchOutCurve: CeilCurve(),
      switchInCurve: Curves.ease,
      reverseDuration: duration,
      duration: duration,
      child: child,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        fit: fit,
        children: <Widget>[...previousChildren, ?currentChild],
      ),
    );
  }
}

/// Curve that rounds every value up to 1 once t > 0: an immediate opacity step, not a fade.
class CeilCurve extends Curve {
  @override
  double transformInternal(double t) {
    return t.ceil().toDouble();
  }
}
