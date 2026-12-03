import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_player_view.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'support/fake_webview_platform.dart';

YouTubeWebViewController _youtube() => YouTubeWebViewController(
  duration: const Duration(seconds: 10),
  isLive: false,
  size: const Size(640, 360),
  callbacks: const VideoPlayerCallbacks(),
  options: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.youtube(
      videoUrl: Uri.parse('https://youtu.be/abc'),
      webView: const YoutubeWebViewConfiguration(),
    ),
  ),
  videoId: 'abc',
  globalController: null,
  globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
);

void main() {
  late FakeWebViewPlatform platform;

  setUp(() {
    WebViewPlatform.instance = platform = FakeWebViewPlatform();
    rootBundle.clear();
  });

  testWidgets('YouTube leaves server trust to the system', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: YouTubeWebViewPlayerView(
            controller: _youtube(),
            customLoader: const SizedBox(),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();

    expect(platform.controller.delegate!.onSslAuthError, isNull);
  });
}
