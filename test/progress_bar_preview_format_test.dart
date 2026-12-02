import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/widgets/bottom_control_bar/progress_bar_with_preview.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';
import 'support/platform_channel_stubs.dart';

/// Un controller con un URL dato, per il decoder dell'anteprima.
WebmVideoWebViewController _controllerFor(String url) =>
    WebmVideoWebViewController(
      duration: const Duration(seconds: 10),
      isLive: false,
      size: const Size(640, 360),
      callbacks: const VideoPlayerCallbacks(),
      options: VideoPlayerConfiguration(
        videoSourceConfiguration: VideoSourceConfiguration.network(
          videoUrl: Uri.parse(url),
        ),
      ),
      videoUrlStr: url,
      globalController: null,
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      isFile: false,
    );

Future<void> _pumpBar(WidgetTester tester, OmniPlaybackController controller) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              height: 40,
              child: ProgressBarWithPreview(
                controller: controller,
                activeColor: Colors.white,
                inactiveColor: Colors.grey,
                thumbColor: Colors.white,
                onChanged: null,
                onChangeStart: null,
                onChangeEnd: null,
                allowSeeking: true,
                showScrubbingThumbnailPreview: true,
                activeGradient: null,
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  late VideoPlayerPlatform original;
  late FakeVideoPlayerPlatform platform;

  setUp(() {
    stubVolumeControllerChannel();
    original = VideoPlayerPlatform.instance;
    platform = FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = platform;
  });

  tearDown(() {
    VideoPlayerPlatform.instance = original;
  });

  testWidgets('l\'anteprima di un data: DASH apre il decoder come DASH', (
    tester,
  ) async {
    final dash = Uri.dataFromString(
      '<MPD/>',
      mimeType: 'application/dash+xml',
      base64: true,
    ).toString();

    await _pumpBar(tester, _controllerFor(dash));
    await tester.pump();

    expect(platform.formats, [VideoFormat.dash]);
  });

  testWidgets('su iOS l\'HLS data: di YouTube non apre l\'anteprima', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final hls = Uri.dataFromString(
      '#EXTM3U',
      mimeType: 'application/vnd.apple.mpegurl',
      base64: true,
    ).toString();

    await _pumpBar(tester, _controllerFor(hls));
    await tester.pump();
    debugDefaultTargetPlatformOverride = null;

    expect(platform.formats, isEmpty);
  });

  testWidgets('l\'anteprima di un URL normale non ha formato', (tester) async {
    await _pumpBar(tester, _controllerFor('https://example.com/v.mp4'));
    await tester.pump();

    expect(platform.formats, [isNull]);
  });
}
