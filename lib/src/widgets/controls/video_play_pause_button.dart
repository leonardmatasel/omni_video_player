import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player/controllers/global_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/controllers/omni_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';
import 'package:omni_video_player/src/utils/accessibility/accessible.dart';
import 'package:omni_video_player/src/utils/accessibility/reduce_motion.dart';
import 'package:omni_video_player/src/widgets/opaque_control_surfaces.dart';

/// A play/pause toggle button with animated icon and optional replay support.
///
/// The [VideoPlayPauseButton] displays an animated play/pause icon that reflects the current
/// playback state of the provided [OmniPlaybackController].
///
/// When the video is finished and is not a live stream, a replay icon is shown if [showReplayButton] is `true`.
/// Tapping the replay icon restarts playback and optionally triggers the [onReplay] callback.
///
/// This widget also supports automatically muting the video on the first play using [autoMuteOnStart].
///
/// ### Example usage:
/// ```dart
/// VideoPlayPauseButton(
///   controller: myController,
///   autoMuteOnStart: true,
///   onReplay: () => print("Video replayed"),
///   onFinish: () => print("Video finished"),
/// )
/// ```
class VideoPlayPauseButton extends StatefulWidget {
  /// Creates a toggle button for play, pause, and optionally replay.
  ///
  /// Requires a [OmniPlaybackController] and whether to auto-mute on first play.
  const VideoPlayPauseButton({
    super.key,
    required this.controller,
    required this.autoMuteOnStart,
    required this.showReplayButton,
    this.onReplay,
  });

  /// The controller that manages video playback and notifies state changes.
  ///
  /// This controller is listened to internally to update the button icon based on playback state.
  final OmniPlaybackController controller;

  /// Whether the video should be automatically muted when it starts for the first time.
  ///
  /// This is typically used when auto-playing muted content is desired.
  final bool autoMuteOnStart;

  /// Whether to display a replay icon when the video has finished playing.
  ///
  /// If `false`, the button becomes inactive once playback ends.
  final bool showReplayButton;

  /// Callback triggered when the user taps the replay button.
  ///
  /// Called only if [showReplayButton] is `true` and the video has finished playing.
  final VoidCallback? onReplay;

  @override
  State<VideoPlayPauseButton> createState() => _VideoPlayPauseButtonState();
}

class _VideoPlayPauseButtonState extends State<VideoPlayPauseButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _iconAnimationController;
  bool _reduceMotion = false;

  OmniPlaybackController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _iconAnimationController = AnimationController(
      vsync: this,
      value: controller.isPlaying ? 1 : 0,
      duration: const Duration(milliseconds: 400),
    );
    controller.addListener(_updateIconAnimation);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotionOf(context);
  }

  @override
  void didUpdateWidget(covariant VideoPlayPauseButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A released player comes back on a new controller: without this the button
    // keeps listening to the old one and its icon freezes.
    if (oldWidget.controller != controller) {
      oldWidget.controller.removeListener(_updateIconAnimation);
      controller.addListener(_updateIconAnimation);
      _updateIconAnimation();
    }
  }

  /// Syncs the animation with the controller's playback state.
  void _updateIconAnimation() {
    if (!mounted) return;

    setState(() {
      if (_reduceMotion) {
        _iconAnimationController.value = controller.isPlaying ? 1 : 0;
      } else if (controller.isPlaying) {
        _iconAnimationController.forward();
      } else {
        _iconAnimationController.reverse();
      }
    });
  }

  @override
  void dispose() {
    controller.removeListener(_updateIconAnimation);
    _iconAnimationController.dispose();
    super.dispose();
  }

  void _handleTap() => togglePlayback(
    controller,
    autoMuteOnStart: widget.autoMuteOnStart,
    showReplayButton: widget.showReplayButton,
    onReplay: widget.onReplay,
  );

  @override
  Widget build(BuildContext context) {
    final theme = OmniVideoPlayerTheme.of(context)!;

    return Center(
      child: Accessible.clickable(
        label: playPauseLabel(
          theme.accessibility,
          controller,
          showReplayButton: widget.showReplayButton,
        ),
        onTap: _handleTap,
        splashBorderRadius: BorderRadius.circular(200),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: OpaqueControlSurfaces.of(context)
                ? theme.colors.controlButtonBackground
                : theme.colors.controlButtonBackground.withAlpha(100),
            borderRadius: BorderRadius.circular(200),
          ),
          child: AnimatedSwitcher(
            duration: _reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 600),
            switchInCurve: Curves.easeInOut,
            switchOutCurve: Curves.fastOutSlowIn,
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: controller.isFinished
                ? widget.showReplayButton
                      ? Icon(
                          theme.icons.replay,
                          key: const ValueKey('replay'),
                          color:
                              theme.colors.controlButtonIcon ??
                              theme.colors.icon,
                          size: 32,
                        )
                      : null
                : AnimatedIcon(
                    key: const ValueKey('play_pause'),
                    icon: theme.icons.playPause,
                    progress: _iconAnimationController,
                    color: theme.colors.controlButtonIcon ?? theme.colors.icon,
                    size: 32,
                  ),
          ),
        ),
      ),
    );
  }
}

/// What tapping play/pause does next: replay, pause or play.
String playPauseLabel(
  VideoPlayerAccessibilityTheme labels,
  OmniPlaybackController controller, {
  required bool showReplayButton,
}) {
  if (controller.isFinished && showReplayButton) {
    return labels.replayButtonLabel;
  } else if (controller.isPlaying) {
    return labels.pauseButtonLabel;
  } else {
    return labels.playButtonLabel;
  }
}

/// Plays, pauses or replays [controller], as the center button does:
/// - mutes and plays on the first play if [autoMuteOnStart] is true;
/// - replays a finished video if [showReplayButton] is true.
void togglePlayback(
  OmniPlaybackController controller, {
  required bool autoMuteOnStart,
  required bool showReplayButton,
  VoidCallback? onReplay,
}) {
  if (!controller.isReady) return;
  if (!controller.hasStarted && autoMuteOnStart) {
    controller.mute();
    controller.play();
  } else if (controller.isFinished) {
    if (!showReplayButton) return;
    controller.replay();
    onReplay?.call();
  } else {
    controller.isPlaying ? controller.pause() : controller.play();
  }
}

/// Sets [controller]'s volume from the keyboard or the slider. Crossing mute in
/// either direction reports it through [onMuteToggled] and updates the global
/// exclusivity, without changing the shared volume.
Future<void> setPlayerVolume(
  OmniPlaybackController controller,
  double value, {
  void Function(bool isMuted)? onMuteToggled,
}) async {
  final leavesMute = controller.isMuted && value > 0;
  final entersMute = !controller.isMuted && value == 0;
  controller.volume = value;
  if (leavesMute) onMuteToggled?.call(false);
  if (entersMute) onMuteToggled?.call(true);
  if (!leavesMute && !entersMute) return;
  await GlobalPlaybackController()
      .handleVolumeChanged(controller)
      .catchError(
        (e) =>
            debugPrint('Failed to update exclusivity after volume change: $e'),
      );
}
