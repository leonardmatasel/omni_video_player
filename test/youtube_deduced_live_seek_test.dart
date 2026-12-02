import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_event_handler.dart';

import 'support/platform_channel_stubs.dart';

/// Controller YouTube senza WebView: `getDuration` vale 0 finché il test non lo cambia.
class _FakeYouTubeController extends YouTubeWebViewController {
  _FakeYouTubeController(VideoPlayerConfiguration config)
    : super(
        duration: const Duration(seconds: 1),
        isLive: false,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: config,
        videoId: 'Cp4RRAEgpeU',
        globalController: null,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      );

  String durationJs = '0';
  int durationReads = 0;
  final seeks = <(Duration, bool, dynamic)>[];

  @override
  Future<String> runWithResult(
    String functionName, {
    Map<String, dynamic>? data,
  }) async {
    if (functionName != 'getDuration') return '1';
    durationReads++;
    return durationJs;
  }

  @override
  Future<String> runJsonWithResult(String functionName) async =>
      '{"isLive": false}';

  @override
  Future<void> seekTo(
    Duration position, {
    dynamic skipHasPlaybackStarted = false,
  }) async {
    seeks.add((position, isLive, skipHasPlaybackStarted));
  }

  @override
  Future<void> pause({bool useGlobalController = true}) async {}

  @override
  Future<void> setPlaybackSpeed(double speed) async {}
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    stubVolumeControllerChannel();
  });

  test(
    'diretta dedotta che torna on-demand al PLAYING salta a initialPosition',
    () async {
      final config = VideoPlayerConfiguration(
        videoSourceConfiguration: VideoSourceConfiguration.youtube(
          videoUrl: Uri.parse('https://www.youtube.com/watch?v=Cp4RRAEgpeU'),
        ).copyWith(initialPosition: const Duration(seconds: 30)),
      );
      final controller = _FakeYouTubeController(config);
      addTearDown(controller.dispose);
      final handler = YouTubeWebViewEventHandler(
        controller,
        config,
        const VideoPlayerCallbacks(),
      );

      // Durata assente: il video si deduce diretta.
      await handler.handleStateChange(-1);
      expect(controller.isLive, isTrue);
      controller.seeks.clear();

      // YouTube ora dà la durata e isLive false: torna on-demand.
      controller.durationJs = '120';
      await handler.handleStateChange(1);

      expect(controller.isLive, isFalse);
      expect(controller.seeks, [(const Duration(seconds: 30), false, true)]);
    },
  );

  test(
    'un video da 3 s, inizializzato, arriva agli stati senza re-init',
    () async {
      final config = VideoPlayerConfiguration(
        videoSourceConfiguration: VideoSourceConfiguration.youtube(
          videoUrl: Uri.parse('https://www.youtube.com/watch?v=Cp4RRAEgpeU'),
        ),
      );
      final controller = _FakeYouTubeController(config)..durationJs = '3';
      addTearDown(controller.dispose);
      final handler = YouTubeWebViewEventHandler(
        controller,
        config,
        const VideoPlayerCallbacks(),
      );

      // Prima della durata l'handler inizializza: legge getDuration.
      await handler.handleStateChange(-1);
      expect(controller.durationReads, 1);
      expect(controller.duration, const Duration(seconds: 1));

      await handler.handleStateChange(1);

      expect(controller.durationReads, 1);
      expect(controller.isPlaying, isTrue);
    },
  );
}
