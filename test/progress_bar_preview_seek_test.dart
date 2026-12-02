import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/widgets/bottom_control_bar/progress_bar_with_preview.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';
import 'support/platform_channel_stubs.dart';

/// Un controller che non supporta il seek, come il WebM su iOS.
class _NoSeekController extends WebmVideoWebViewController {
  _NoSeekController()
    : super(
        duration: const Duration(seconds: 10),
        isLive: false,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: VideoPlayerConfiguration(
          videoSourceConfiguration: VideoSourceConfiguration.network(
            videoUrl: Uri.parse('https://example.com/v.mp4'),
          ),
        ),
        videoUrlStr: 'https://example.com/v.mp4',
        globalController: null,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
        isFile: false,
      );

  @override
  bool get supportsSeek => false;
}

Future<void> _pumpBar(
  WidgetTester tester, {
  required OmniPlaybackController controller,
  required bool allowSeeking,
}) => tester.pumpWidget(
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
            allowSeeking: allowSeeking,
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

  testWidgets('senza seek non apre il decoder dell\'anteprima', (tester) async {
    await _pumpBar(
      tester,
      controller: _NoSeekController(),
      allowSeeking: false,
    );
    await tester.pump();

    expect(platform.calls, isNot(contains('create')));
  });

  testWidgets('con seek apre il decoder dell\'anteprima', (tester) async {
    await _pumpBar(tester, controller: _NoSeekController(), allowSeeking: true);
    await tester.pump();

    expect(platform.calls, contains('create'));
  });
}
