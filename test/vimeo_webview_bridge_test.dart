import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_vimeo/vimeo_controller.dart';
import 'package:omni_video_player/src/_vimeo/vimeo_player_view.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'package:omni_video_player/src/utils/player_web_view_controller.dart';

import 'support/fake_webview_platform.dart';

late FakeWebViewPlatform _platform;

VimeoController _vimeo() => VimeoController.create(
  videoId: '123',
  globalController: null,
  initialPosition: Duration.zero,
  initialVolume: null,
  duration: const Duration(seconds: 100),
  size: const Size(640, 360),
  callbacks: const VideoPlayerCallbacks(),
  globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
  options: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.network(
      videoUrl: Uri.parse('https://example.com/v.mp4'),
    ),
  ),
);

Future<void> _show(WidgetTester tester, VimeoController vimeo) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: VimeoPlayerView(
          videoId: '123',
          controller: vimeo,
          preferredQualities: const [OmniVideoQuality.high720],
        ),
      ),
    ),
  );
  await tester.pump();
}

void _post(String message) =>
    _platform.controller.postMessage('OmniPlayer', message);

void main() {
  setUp(() => WebViewPlatform.instance = _platform = FakeWebViewPlatform());

  testWidgets('dispose unloads the page, so its audio stops', (tester) async {
    final vimeo = _vimeo();
    await _show(tester, vimeo);

    await vimeo.dispose();

    expect(_platform.controller.html, blankPlayerPage);
  });

  testWidgets('onTime moves the position', (tester) async {
    final vimeo = _vimeo();
    await _show(tester, vimeo);

    _post('{"key":"onTime","data":12.3}');

    expect(vimeo.currentPosition, const Duration(milliseconds: 12300));
  });

  testWidgets('onFinish finishes the video', (tester) async {
    final vimeo = _vimeo()..hasStarted = true;
    await _show(tester, vimeo);

    _post('{"key":"onFinish"}');

    expect(vimeo.isFinished, isTrue);
    expect(vimeo.isPlaying, isFalse);
  });

  testWidgets('onReady runs the commands queued before it', (tester) async {
    final vimeo = _vimeo();
    await _show(tester, vimeo);
    vimeo.play(useGlobalController: false);
    expect(_platform.controller.scripts, isNot(contains('player.play();')));

    _post('{"key":"onReady"}');

    expect(vimeo.isReady, isTrue);
    expect(_platform.controller.scripts, contains('player.play();'));
  });

  testWidgets('page loading drives buffering', (tester) async {
    final vimeo = _vimeo();
    await _show(tester, vimeo);

    _platform.controller.delegate!.onProgress!(100);
    expect(vimeo.isBuffering, isFalse);
    _platform.controller.delegate!.onProgress!(40);
    expect(vimeo.isBuffering, isTrue);
  });

  testWidgets('the page loads from the Vimeo origin and talks on the channel', (
    tester,
  ) async {
    await _show(tester, _vimeo());

    expect(_platform.controller.baseUrl, 'https://player.vimeo.com');
    expect(_platform.controller.html, contains('OmniPlayer.postMessage'));
    expect(_platform.controller.html, isNot(contains('console.log')));
  });
}
