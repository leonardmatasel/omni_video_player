import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';

class _NoPlatform implements PlatformInAppWebViewController {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Registra il JavaScript inviato al player, senza handler né WebView reale.
class _RecordingWebView extends InAppWebViewController {
  _RecordingWebView(this.sent) : super.fromPlatform(platform: _NoPlatform());

  final List<String> sent;

  @override
  void addJavaScriptHandler({
    required String handlerName,
    required Function callback,
  }) {}

  @override
  Future<dynamic> evaluateJavascript({
    required String source,
    ContentWorld? contentWorld,
  }) async {
    sent.add(source);
  }
}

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
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('volume su iOS: niente setVolume, solo unMute', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final youtube = _youtube();
    addTearDown(youtube.dispose);
    final sent = <String>[];
    youtube.setWebViewController(_RecordingWebView(sent));

    youtube.volume = 0.5;

    expect(sent, ['player.unMute()']);
  });

  test('volume su Android: setVolume al livello, poi unMute', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final youtube = _youtube();
    addTearDown(youtube.dispose);
    final sent = <String>[];
    youtube.setWebViewController(_RecordingWebView(sent));

    youtube.volume = 0.5;

    expect(sent, ['player.setVolume(50.0)', 'player.unMute()']);
  });
}
