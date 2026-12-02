import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_vimeo/vimeo_controller.dart';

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

class _NoPlatform implements PlatformInAppWebViewController {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// A WebView whose `evaluateJavascript` answers with [onEvaluate].
class _FakeWebView extends InAppWebViewController {
  _FakeWebView(this.onEvaluate) : super.fromPlatform(platform: _NoPlatform());

  final Future<dynamic> Function(String source) onEvaluate;

  @override
  Future<dynamic> evaluateJavascript({
    required String source,
    ContentWorld? contentWorld,
  }) => onEvaluate(source);
}

void main() {
  test(
    'play() completes only once the JS play command has completed',
    () async {
      final vimeo = _vimeo();
      final evaluated = Completer<dynamic>();
      vimeo.setWebViewController(_FakeWebView((_) => evaluated.future));
      vimeo.isReady = true;

      var done = false;
      final play = vimeo.play().then((_) => done = true);
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      evaluated.complete(null);
      await play;
      expect(done, isTrue);
    },
  );

  test(
    'play() on a controller not yet ready completes only after isReady',
    () async {
      final vimeo = _vimeo();
      final evaluated = Completer<dynamic>();
      vimeo.setWebViewController(_FakeWebView((_) => evaluated.future));

      var done = false;
      final play = vimeo.play().then((_) => done = true);
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      vimeo.isReady = true;
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      evaluated.complete(null);
      await play;
      expect(done, isTrue);
    },
  );

  test(
    'dispose() completes a play() queued before ready, without running it',
    () async {
      final vimeo = _vimeo();
      final evaluated = <String>[];
      vimeo.setWebViewController(
        _FakeWebView((source) async {
          evaluated.add(source);
          return null;
        }),
      );

      final play = vimeo.play();
      await vimeo.dispose();
      await play;

      expect(evaluated, isEmpty);
    },
  );
}
