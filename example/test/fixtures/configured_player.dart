// Player texts are the package's English defaults: translate them with VideoPlayerLabelTheme and VideoPlayerAccessibilityTheme.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player.dart';

Widget videoPlayer() {
  final source = VideoSourceConfiguration.file(
    videoFile: File('path/to/video.mp4'),
  );
  return OmniVideoPlayer(
    configuration: VideoPlayerConfiguration(
      videoSourceConfiguration: source.copyWith(
        autoPlay: true,
        initialVolume: 0.5,
        initialPosition: Duration(seconds: 5),
        availablePlaybackSpeed: [0.5, 1.0, 2.0],
      ),
      playerUIVisibilityOptions: const PlayerUIVisibilityOptions(
        showSeekBar: false,
        videoFit: BoxFit.cover,
        customAspectRatioNormal: 16 / 9,
        restoreOrientationsAfterFullscreen: [
          DeviceOrientation.portraitUp,
          DeviceOrientation.landscapeLeft,
        ],
      ),
      playerTheme: const OmniVideoPlayerThemeData(
        colors: VideoPlayerColorScheme(active: Color(0xFFF44336)),
        shapes: VideoPlayerShapeTheme(borderRadius: 12.0),
        backdrop: VideoPlayerBackdropTheme(alpha: 200),
      ),
      customPlayerWidgets: const CustomPlayerWidgets(
        thumbnailFit: BoxFit.contain,
      ),
      enableBackgroundOverlayClip: false,
    ),
    callbacks: const VideoPlayerCallbacks(),
  );
}
