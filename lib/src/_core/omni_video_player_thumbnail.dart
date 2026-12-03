import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';

/// Static, non-interactive image preview shown before the video starts.
/// Wrapped in an [IgnorePointer]; it does not react to playback state.
class VideoPlayerThumbnail extends StatelessWidget {
  /// Creates a thumbnail preview for the video player.
  const VideoPlayerThumbnail({
    super.key,
    required this.imageProvider,
    required this.fit,
    required this.backgroundColor,
  });

  /// The image to be displayed as a preview.
  final ImageProvider imageProvider;

  /// How to fit the image within its bounds.
  final BoxFit fit;

  /// Background color behind the thumbnail image.
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      child: IgnorePointer(
        child: Image(
          image: imageProvider,
          fit: fit,
          semanticLabel: OmniVideoPlayerTheme.of(context)!
              .accessibility
              .thumbnailLabel,
        ),
      ),
    );
  }
}
