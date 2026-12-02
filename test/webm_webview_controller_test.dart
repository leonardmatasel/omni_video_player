import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_initializer.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/_webm/webm_webview_event_handler.dart';

import 'support/platform_channel_stubs.dart';

WebmVideoWebViewController _controller({
  GlobalKey<OmniVideoPlayerInitializerState>? key,
  bool isFile = false,
}) => WebmVideoWebViewController(
  duration: const Duration(seconds: 1),
  isLive: false,
  size: const Size(1280, 720),
  callbacks: const VideoPlayerCallbacks(),
  options: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.network(
      videoUrl: Uri.parse('https://example.com/v.webm'),
    ),
  ),
  videoUrlStr: 'https://example.com/v.webm',
  globalController: null,
  globalKeyPlayer: key ?? GlobalKey<OmniVideoPlayerInitializerState>(),
  isFile: isFile,
);

WebmVideoWebViewEventHandler _handler(WebmVideoWebViewController controller) =>
    WebmVideoWebViewEventHandler(
      controller,
      VideoPlayerConfiguration(
        videoSourceConfiguration: VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/v.webm'),
        ),
      ),
      const VideoPlayerCallbacks(),
    );

/// Registra la configurazione passata a `refresh()`, senza rifare l'init.
class _RecordingInitializerState extends OmniVideoPlayerInitializerState {
  final refreshed = <VideoSourceConfiguration?>[];

  @override
  Future<bool> refresh({
    VideoSourceConfiguration? videoSourceConfiguration,
  }) async {
    refreshed.add(videoSourceConfiguration);
    return true;
  }
}

class _RecordingInitializer extends OmniVideoPlayerInitializer {
  _RecordingInitializer({super.key})
    : super(
        configuration: VideoPlayerConfiguration(
          videoSourceConfiguration: VideoSourceConfiguration.network(
            videoUrl: Uri.parse('https://example.com/v.webm'),
          ),
        ),
        callbacks: const VideoPlayerCallbacks(),
        buildPlayer: (_, _, _) => const SizedBox.shrink(),
      );

  @override
  OmniVideoPlayerInitializerState createState() => _RecordingInitializerState();
}

void main() {
  setUp(stubVolumeControllerChannel);

  group('videoSourceType', () {
    test('un file locale è di tipo file', () {
      final controller = _controller(isFile: true);
      addTearDown(controller.dispose);

      expect(controller.videoSourceType, VideoSourceType.file);
    });

    test('una URL di rete è di tipo network', () {
      final controller = _controller();
      addTearDown(controller.dispose);

      expect(controller.videoSourceType, VideoSourceType.network);
    });
  });

  group('mappe non tipizzate dal bridge', () {
    test('handleReady legge durata da una Map<Object?, Object?>', () async {
      final controller = _controller();
      addTearDown(controller.dispose);
      final handler = _handler(controller);

      await handler.handleReady(<Object?, Object?>{'duration': 10});

      expect(controller.duration, const Duration(seconds: 10));
    });

    test('handlePlaybackProgress legge durata e posizione da una '
        'Map<Object?, Object?>', () {
      final controller = _controller();
      addTearDown(controller.dispose);
      final handler = _handler(controller);

      handler.handlePlaybackProgress(<Object?, Object?>{
        'currentTime': 5,
        'duration': 10,
      });

      expect(controller.duration, const Duration(seconds: 10));
      expect(controller.currentPosition, const Duration(seconds: 5));
    });
  });

  group('setPlaybackSpeed', () {
    test(
      'a speed of 0 throws ArgumentError, like the other controllers',
      () async {
        final controller = _controller();
        addTearDown(controller.dispose);

        Object? error;
        try {
          await controller.setPlaybackSpeed(0);
        } catch (e) {
          error = e;
        }

        expect(error, isA<ArgumentError>());
      },
    );
  });

  group('loadVideoSource', () {
    testWidgets('refresh dell\'initializer riceve la nuova configurazione', (
      tester,
    ) async {
      final key = GlobalKey<OmniVideoPlayerInitializerState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: OmniVideoPlayerTheme(
            data: OmniVideoPlayerThemeData(),
            child: _RecordingInitializer(key: key),
          ),
        ),
      );
      // L'init reale fallisce nel test: il tempo lascia scadere i suoi retry.
      await tester.pump(const Duration(seconds: 5));

      final controller = _controller(key: key);
      addTearDown(controller.dispose);
      final next = VideoSourceConfiguration.network(
        videoUrl: Uri.parse('https://example.com/altro.mp4'),
      );
      controller.loadVideoSource(next);

      expect((key.currentState! as _RecordingInitializerState).refreshed, [
        next,
      ]);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('supportsSeek per piattaforma', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('falso su iOS', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final controller = _controller();
      addTearDown(controller.dispose);

      expect(controller.supportsSeek, isFalse);
    });

    test('vero su Android', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final controller = _controller();
      addTearDown(controller.dispose);

      expect(controller.supportsSeek, isTrue);
    });
  });
}
