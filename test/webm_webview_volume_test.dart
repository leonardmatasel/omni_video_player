import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';

void main() {
  late WebmVideoWebViewController controller;

  setUp(() {
    controller = WebmVideoWebViewController(
      duration: const Duration(seconds: 1),
      isLive: false,
      size: const Size(1280, 720),
      callbacks: const VideoPlayerCallbacks(),
      options: VideoPlayerConfiguration(
        videoSourceConfiguration: VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/v.webm'),
        ),
      ),
      videoUrlStr: 'https://example.com/v.webm',
      globalController: null,
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      isFile: false,
    );
    addTearDown(controller.dispose);
  });

  test('a new controller starts at the HTML scale top, 1.0', () {
    expect(controller.volume, 1.0);
  });

  test('mute then unMute restores 1.0', () {
    controller.mute();
    controller.unMute();

    expect(controller.volume, 1.0);
  });

  test('a volume above 1.0 is limited to 1.0', () {
    controller.volume = 5;

    expect(controller.volume, 1.0);
  });

  test('a NaN volume is 0.0', () {
    controller.volume = double.nan;

    expect(controller.volume, 0.0);
  });
}
