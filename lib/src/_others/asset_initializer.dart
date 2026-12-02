import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_others/generic_playback_controller.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_player_initializer_factory.dart';
import 'package:video_player/video_player.dart' show VideoPlayer;

class AssetInitializer implements IOmniVideoPlayerInitializerStrategy {
  final VideoPlayerConfiguration options;
  final VideoPlayerCallbacks callbacks;
  final GlobalPlaybackController? globalController;
  final VideoSourceConfiguration videoSourceConfiguration;

  AssetInitializer({
    required this.options,
    required this.callbacks,
    this.globalController,
    required this.videoSourceConfiguration,
  });

  @override
  Future<OmniPlaybackController?> initialize() async {
    final controller = await GenericPlaybackController.create(
      videoUrl: null,
      dataSource: videoSourceConfiguration.videoDataSource!,
      file: null,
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
