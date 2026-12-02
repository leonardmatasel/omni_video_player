import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/_webm/webm_webview_event_handler.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_event_handler.dart';

import 'support/platform_channel_stubs.dart';

VideoPlayerConfiguration _config(VideoSourceConfiguration source) =>
    VideoPlayerConfiguration(videoSourceConfiguration: source);

/// Controller YouTube senza WebView: `isLive` salta il polling della durata.
class _NoWebViewYouTubeController extends YouTubeWebViewController {
  _NoWebViewYouTubeController(VideoPlayerConfiguration config)
    : super(
        duration: const Duration(seconds: 1),
        isLive: true,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: config,
        videoId: 'Cp4RRAEgpeU',
        globalController: null,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      );

  @override
  Future<String> runWithResult(
    String functionName, {
    Map<String, dynamic>? data,
  }) async => '0';

  @override
  Future<void> pause({bool useGlobalController = true}) async {}

  @override
  Future<void> seekTo(
    Duration position, {
    dynamic skipHasPlaybackStarted = false,
  }) async {}

  @override
  Future<void> setPlaybackSpeed(double speed) async {}
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    stubVolumeControllerChannel();
    GlobalPlaybackController().setCurrentVolume(0.3);
    addTearDown(() => GlobalPlaybackController().setCurrentVolume(1.0));
  });

  group('WebM', () {
    Future<WebmVideoWebViewController> readyWith(
      VideoSourceConfiguration source,
    ) async {
      final config = _config(source);
      final controller = WebmVideoWebViewController(
        duration: const Duration(seconds: 1),
        isLive: false,
        size: const Size(1280, 720),
        callbacks: const VideoPlayerCallbacks(),
        options: config,
        videoUrlStr: 'https://example.com/v.webm',
        globalController: null,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
        isFile: false,
      );
      addTearDown(controller.dispose);
      final handler = WebmVideoWebViewEventHandler(
        controller,
        config,
        const VideoPlayerCallbacks(),
      );

      await handler.handleReady({'duration': 0, 'width': 640, 'height': 480});
      return controller;
    }

    test('senza initialVolume al ready vale il volume condiviso', () async {
      final controller = await readyWith(
        VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/v.webm'),
        ),
      );

      expect(controller.volume, 0.3);
    });

    test('con initialVolume esplicito vale quello', () async {
      final controller = await readyWith(
        VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/v.webm'),
        ).copyWith(initialVolume: 0.7),
      );

      expect(controller.volume, 0.7);
    });

    test(
      'senza sincronizzazione mute non prende il volume condiviso',
      () async {
        final controller = await readyWith(
          VideoSourceConfiguration.network(
            videoUrl: Uri.parse('https://example.com/v.webm'),
          ).copyWith(synchronizeMuteAcrossPlayers: false),
        );

        expect(controller.volume, 1.0);
      },
    );

    test('autoMuteOnStart parte muto e unMute torna a initialVolume', () async {
      final controller = await readyWith(
        VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/v.webm'),
        ).copyWith(autoMuteOnStart: true, initialVolume: 0.6),
      );

      expect(controller.isMuted, isTrue);
      controller.unMute();
      expect(controller.volume, 0.6);
    });

    test('autoMuteOnStart senza initialVolume: unMute torna a 1.0', () async {
      final controller = await readyWith(
        VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/v.webm'),
        ).copyWith(autoMuteOnStart: true, synchronizeMuteAcrossPlayers: false),
      );

      expect(controller.isMuted, isTrue);
      controller.unMute();
      expect(controller.volume, 1.0);
    });
  });

  group('YouTube', () {
    Future<YouTubeWebViewController> readyWith(
      VideoSourceConfiguration source,
    ) async {
      final config = _config(source);
      final controller = _NoWebViewYouTubeController(config);
      addTearDown(controller.dispose);
      final handler = YouTubeWebViewEventHandler(
        controller,
        config,
        const VideoPlayerCallbacks(),
      );

      await handler.handleStateChange(-1);
      return controller;
    }

    test('senza initialVolume al ready vale il volume condiviso', () async {
      final controller = await readyWith(
        VideoSourceConfiguration.youtube(
          videoUrl: Uri.parse('https://www.youtube.com/watch?v=Cp4RRAEgpeU'),
        ),
      );

      expect(controller.volume, 0.3);
    });

    test('con initialVolume esplicito vale quello', () async {
      final controller = await readyWith(
        VideoSourceConfiguration.youtube(
          videoUrl: Uri.parse('https://www.youtube.com/watch?v=Cp4RRAEgpeU'),
        ).copyWith(initialVolume: 0.7),
      );

      expect(controller.volume, 0.7);
    });

    test(
      'senza sincronizzazione mute non prende il volume condiviso',
      () async {
        final controller = await readyWith(
          VideoSourceConfiguration.youtube(
            videoUrl: Uri.parse('https://www.youtube.com/watch?v=Cp4RRAEgpeU'),
          ).copyWith(synchronizeMuteAcrossPlayers: false),
        );

        expect(controller.volume, 1.0);
      },
    );

    test('autoMuteOnStart parte muto e unMute torna a initialVolume', () async {
      final controller = await readyWith(
        VideoSourceConfiguration.youtube(
          videoUrl: Uri.parse('https://www.youtube.com/watch?v=Cp4RRAEgpeU'),
        ).copyWith(autoMuteOnStart: true, initialVolume: 0.6),
      );

      expect(controller.isMuted, isTrue);
      controller.unMute();
      expect(controller.volume, 0.6);
    });

    test('autoMuteOnStart senza initialVolume: unMute torna a 1.0', () async {
      final controller = await readyWith(
        VideoSourceConfiguration.youtube(
          videoUrl: Uri.parse('https://www.youtube.com/watch?v=Cp4RRAEgpeU'),
        ).copyWith(autoMuteOnStart: true, synchronizeMuteAcrossPlayers: false),
      );

      expect(controller.isMuted, isTrue);
      controller.unMute();
      expect(controller.volume, 1.0);
    });
  });
}
