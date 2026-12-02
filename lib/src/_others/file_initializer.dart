import 'package:flutter/foundation.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_others/generic_playback_controller.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_player_initializer_factory.dart';
import 'package:video_player/video_player.dart' show VideoPlayer;

class FileInitializer implements IOmniVideoPlayerInitializerStrategy {
  final VideoPlayerConfiguration options;
  final VideoPlayerCallbacks callbacks;
  final GlobalPlaybackController? globalController;
  final VideoSourceConfiguration videoSourceConfiguration;

  FileInitializer({
    required this.options,
    required this.callbacks,
    this.globalController,
    required this.videoSourceConfiguration,
  });

  @override
  Future<OmniPlaybackController?> initialize() async {
    if (kIsWeb) {
      throw Exception(
        "File initializer is not supported on web, see DOC: https://pub.dev/packages/video_player_web",
      );
    }

    final controller = await GenericPlaybackController.create(
      videoUrl: null,
      dataSource: null,
      file: videoSourceConfiguration.videoFile,
      isLive: false,
      globalController: globalController,
      initialPosition: videoSourceConfiguration.initialPosition,
      initialVolume: videoSourceConfiguration.initialVolume,
      initialPlaybackSpeed: videoSourceConfiguration.initialPlaybackSpeed,
      callbacks: callbacks,
      type: videoSourceConfiguration.videoSourceType,
      mixWithOthers: videoSourceConfiguration.mixWithOthers,
      globalKeyPlayer: options.globalKeyInitializer,
    );

    controller.sharedPlayerNotifier.value = VideoPlayer(
      key: options.globalKeyPlayer,
      controller.videoController,
    );

    callbacks.onControllerCreated?.call(controller);
    return controller;
  }
}
