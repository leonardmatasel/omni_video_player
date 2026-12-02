import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';
import 'package:omni_video_player/src/utils/animated_fade_visibility.dart';

/// Bottom control bar on a vertical gradient (semi-transparent black fading to clear),
/// so controls stay readable over the video. Fades with visibility; [padding] sets inner spacing.
class GradientBottomControlBar extends StatelessWidget {
  /// Whether the control bar is visible.
  final bool isVisible;

  /// The content of the control bar, usually video playback controls.
  final Widget child;

  /// Padding inside the control bar around the child.
  final EdgeInsets padding;

  final bool useSafeAreaForBottomControls;

  final bool showGradientBottomControl;

  /// Creates a gradient bottom control bar with animated visibility.
  const GradientBottomControlBar({
    super.key,
    required this.isVisible,
    required this.child,
    required this.useSafeAreaForBottomControls,
    required this.showGradientBottomControl,
    this.padding = const EdgeInsets.only(right: 8, left: 8, top: 16),
  });

  @override
  Widget build(BuildContext context) {
    final theme = OmniVideoPlayerTheme.of(context)!;
    return Positioned(
      bottom: 0,
      right: 0,
      left: 0,
      child: AnimatedFadeVisibility(
        visible: isVisible,
        child: Container(
          decoration: showGradientBottomControl
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    theme.shapes.borderRadius,
                  ),
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.7),
                      Colors.transparent,
                    ],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                )
              : null,
          child: SafeArea(
            top: false,
            right: false,
            left: false,
            bottom: useSafeAreaForBottomControls,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
