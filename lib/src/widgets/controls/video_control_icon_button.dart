import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';
import 'package:omni_video_player/src/utils/accessibility/accessible.dart';
import 'package:omni_video_player/src/utils/accessibility/reduce_motion.dart';

/// A customizable icon button for player controls, themed by [OmniVideoPlayerTheme].
/// The icon change is animated, and instant under reduced motion.
class VideoControlIconButton extends StatelessWidget {
  /// The icon to display inside the button.
  final IconData icon;

  /// The callback invoked when the button is tapped.
  final VoidCallback onPressed;

  final String semanticLabel;

  final bool? expanded;

  final FocusNode? focusNode;

  /// Creates a new video control button.
  const VideoControlIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.expanded,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = OmniVideoPlayerTheme.of(context)!;
    final duration = reduceMotionOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 100);

    return Accessible.clickable(
      label: semanticLabel,
      onTap: onPressed,
      expanded: expanded,
      focusNode: focusNode,
      splashBorderRadius: BorderRadius.circular(100),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: AnimatedSwitcher(
          duration: duration,
          child: Icon(
            icon,
            key: ValueKey(icon),
            color: theme.colors.icon,
            size: 24,
          ),
        ),
      ),
    );
  }
}
