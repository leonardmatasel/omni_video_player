import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_player_view.dart';

PlatformInAppWebViewWidgetCreationParams? _params;

class _FakeWebViewPlatform extends InAppWebViewPlatform {
  @override
  PlatformInAppWebViewWidget createPlatformInAppWebViewWidget(
    PlatformInAppWebViewWidgetCreationParams params,
  ) => _FakeWebView(params);

  @override
  PlatformInAppWebViewController createPlatformInAppWebViewController(
    PlatformInAppWebViewControllerCreationParams params,
  ) => _FakeController(params);
}

class _FakeController extends PlatformInAppWebViewController {
  _FakeController(super.params) : super.implementation();
}

/// Keeps the creation params, so the test can call the trust handler.
class _FakeWebView extends PlatformInAppWebViewWidget {
  _FakeWebView(super.params) : super.implementation() {
    _params = params;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();

  @override
  T controllerFromPlatform<T>(PlatformInAppWebViewController controller) =>
      throw UnimplementedError();

  @override
  void dispose() {}
}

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
  setUp(() {
    InAppWebViewPlatform.instance = _FakeWebViewPlatform();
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

    expect(_params!.onReceivedServerTrustAuthRequest, isNull);
  });
}
