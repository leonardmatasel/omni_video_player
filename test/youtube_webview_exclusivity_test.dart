import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';

import 'support/platform_channel_stubs.dart';

VideoPlayerConfiguration _config() => VideoPlayerConfiguration(
  videoSourceConfiguration: VideoSourceConfiguration.youtube(
    videoUrl: Uri.parse('https://www.youtube.com/watch?v=Cp4RRAEgpeU'),
  ),
);

/// Un controller YouTube senza WebView che registra le pause.
class _Controller extends YouTubeWebViewController {
  _Controller(GlobalPlaybackController global)
    : super(
        duration: const Duration(minutes: 3),
        isLive: false,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: _config(),
        videoId: 'Cp4RRAEgpeU',
        globalController: global,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      );

  final List<String> calls = [];

  @override
  Future<void> run(String functionName, {Map<String, dynamic>? data}) async =>
      calls.add(functionName);
}

void main() {
  setUp(stubVolumeControllerChannel);

  group('schermo intero', () {
    test('play mette in pausa il player che suonava', () async {
      final global = GlobalPlaybackController();
      final other = _Controller(global);
      await global.requestPlay(other);

      final controller = _Controller(global)..isFullScreen = true;
      await controller.play();

      expect(other.calls, contains('pauseVideo'));
      expect(global.currentVideoPlaying, controller);
    });

    test('pause passa dal globale', () async {
      final global = GlobalPlaybackController();
      final controller = _Controller(global);
      await global.requestPlay(controller);

      controller.isFullScreen = true;
      await controller.pause();

      expect(global.currentVideoPlaying, isNull);
    });
  });
}
