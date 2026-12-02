// Player texts are the package's English defaults: translate them with VideoPlayerLabelTheme and VideoPlayerAccessibilityTheme.

import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player.dart';

Widget videoPlayer() {
  final source = VideoSourceConfiguration.youtube(
    videoUrl: Uri.parse('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
  );
  return OmniVideoPlayer(
    configuration: VideoPlayerConfiguration(videoSourceConfiguration: source),
    callbacks: const VideoPlayerCallbacks(),
  );
}
