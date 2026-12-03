import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:webview_flutter/webview_flutter.dart' show WebViewController;
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'support/fake_webview_platform.dart';

YouTubeWebViewController _youtube() => YouTubeWebViewController.fromVideoId(
  videoId: '123',
  duration: const Duration(seconds: 100),
  isLive: false,
  size: const Size(640, 360),
  callbacks: const VideoPlayerCallbacks(),
  options: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.network(
      videoUrl: Uri.parse('https://example.com/v.mp4'),
    ),
  ),
  globalController: null,
  globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
);

void main() {
  late FakeWebViewPlatform platform;

  setUp(() => WebViewPlatform.instance = platform = FakeWebViewPlatform());
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  List<String> sentFor(TargetPlatform target) {
    debugDefaultTargetPlatformOverride = target;
    final youtube = _youtube();
    addTearDown(youtube.dispose);
    youtube.setWebViewController(WebViewController());

    youtube.volume = 0.5;

    return platform.controller.scripts;
  }

  test('volume su iOS: niente setVolume, solo unMute', () {
    expect(sentFor(TargetPlatform.iOS), ['player.unMute()']);
  });

  test('volume su Android: setVolume al livello, poi unMute', () {
    expect(sentFor(TargetPlatform.android), [
      'player.setVolume(50.0)',
      'player.unMute()',
    ]);
  });
}
