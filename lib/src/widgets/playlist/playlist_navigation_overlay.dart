import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player/controllers/omni_playlist_controller.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';
import 'package:omni_video_player/src/utils/accessibility/accessible.dart';
import 'package:omni_video_player/src/utils/accessibility/reduce_motion.dart';
import 'package:omni_video_player/src/utils/animated_fade_visibility.dart';
import 'package:omni_video_player/src/widgets/opaque_control_surfaces.dart';

/// Next/previous buttons shown over the player in playlist mode.
/// Dimmed, not hidden, when there is no video in that direction.
class PlaylistNavigationOverlay extends StatelessWidget {
  /// The playlist controller managing navigation state.
  final OmniPlaylistController playlistController;

  /// Whether the overlay controls are currently visible.
  final bool isVisible;

  const PlaylistNavigationOverlay({
    super.key,
    required this.playlistController,
    required this.isVisible,
  });

  @override
  Widget build(BuildContext context) {
    final theme = OmniVideoPlayerTheme.of(context);
    final iconColor =
        theme?.colors.controlButtonIcon ?? theme?.colors.icon ?? Colors.white;
    final baseBackground =
        theme?.colors.controlButtonBackground ?? Colors.black;
    final backgroundColor = OpaqueControlSurfaces.of(context)
        ? baseBackground
        : baseBackground.withAlpha(100);

    return AnimatedFadeVisibility(
      visible: isVisible,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Previous button
            _NavigationButton(
              icon: theme?.icons.skipPrevious ?? Icons.skip_previous_rounded,
              isEnabled: playlistController.hasPrevious,
              iconColor: iconColor,
              backgroundColor: backgroundColor,
              semanticLabel:
                  theme?.accessibility.previousTrackLabel ?? 'Previous video',
              onPressed: () => playlistController.previous(),
            ),
            const Spacer(),
            // Next button
            _NavigationButton(
              icon: theme?.icons.skipNext ?? Icons.skip_next_rounded,
              isEnabled: playlistController.hasNext,
              iconColor: iconColor,
              backgroundColor: backgroundColor,
              semanticLabel:
                  theme?.accessibility.nextTrackLabel ?? 'Next video',
              onPressed: () => playlistController.next(),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavigationButton extends StatelessWidget {
  final IconData icon;
  final bool isEnabled;
  final Color iconColor;
  final Color backgroundColor;
  final String semanticLabel;
  final VoidCallback onPressed;

  const _NavigationButton({
    required this.icon,
    required this.isEnabled,
    required this.iconColor,
    required this.backgroundColor,
    required this.semanticLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final duration = reduceMotionOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return AnimatedOpacity(
      opacity: isEnabled ? 1.0 : 0.3,
      duration: duration,
      child: Semantics(
        enabled: isEnabled,
        child: Material(
          color: backgroundColor,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Accessible.clickable(
            label: semanticLabel,
            onTap: isEnabled ? onPressed : null,
            splashBorderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(icon, color: iconColor, size: 32),
            ),
          ),
        ),
      ),
    );
  }
}
