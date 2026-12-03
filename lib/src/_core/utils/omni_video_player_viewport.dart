import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player/controllers/omni_playback_controller.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_fit.dart';

/// Shows the shared player in the given `aspectRatio` (16/9 if not positive),
/// only in the inline or fullscreen view where the controller currently is.
class OmniVideoPlayerViewport extends StatelessWidget {
  /// Controller that manages media playback and provides video properties.
  final OmniPlaybackController controller;

  final bool isFullScreenDisplay;

  final double aspectRatio;

  final BoxFit videoFit;

  const OmniVideoPlayerViewport({
    super.key,
    required this.controller,
    required this.isFullScreenDisplay,
    required this.aspectRatio,
    required this.videoFit,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        controller,
        controller.sharedPlayerNotifier,
      ]),
      builder: (context, _) {
        final player = controller.sharedPlayerNotifier.value;

        final shouldRender = isFullScreenDisplay == controller.isFullScreen;

        return AspectRatio(
          aspectRatio: aspectRatio > 0 ? aspectRatio : 16 / 9,
          child: shouldRender && player != null
              ? OmniVideoFit(
                  size: controller.size,
                  fit: videoFit,
                  child: player,
                )
              : const SizedBox.shrink(),
        );
      },
    );
  }
}
