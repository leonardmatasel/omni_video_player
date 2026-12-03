import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_vimeo/vimeo_controller.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'support/fake_webview_platform.dart';

VideoPlayerConfiguration _config() => VideoPlayerConfiguration(
  videoSourceConfiguration: VideoSourceConfiguration.network(
    videoUrl: Uri.parse('https://example.com/v.mp4'),
  ),
);

VimeoController _vimeo() => VimeoController.create(
  videoId: '123',
  globalController: null,
  initialPosition: Duration.zero,
  initialVolume: 1.0,
  duration: const Duration(seconds: 100),
  size: const Size(640, 360),
  callbacks: const VideoPlayerCallbacks(),
  globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
  options: _config(),
);

void main() {
  late FakeWebViewPlatform platform;
  setUp(() => WebViewPlatform.instance = platform = FakeWebViewPlatform());

  test(
    'play() completes only once the JS play command has completed',
    () async {
      final vimeo = _vimeo();
      platform.scriptGate = Completer<void>();
      vimeo.setWebViewController(WebViewController());
      vimeo.isReady = true;

      var done = false;
      final play = vimeo.play().then((_) => done = true);
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      platform.scriptGate!.complete();
      await play;
      expect(done, isTrue);
    },
  );

  test(
    'play() on a controller not yet ready completes only after isReady',
    () async {
      final vimeo = _vimeo();
      platform.scriptGate = Completer<void>();
      vimeo.setWebViewController(WebViewController());

      var done = false;
      final play = vimeo.play().then((_) => done = true);
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      vimeo.isReady = true;
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      platform.scriptGate!.complete();
      await play;
      expect(done, isTrue);
    },
  );

  test(
    'dispose() completes a play() queued before ready, without running it',
    () async {
      final vimeo = _vimeo();
      vimeo.setWebViewController(WebViewController());

      final play = vimeo.play();
      await vimeo.dispose();
      await play;

      expect(platform.controller.scripts, isEmpty);
    },
  );
}
