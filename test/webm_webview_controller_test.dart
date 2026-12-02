import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_initializer.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';

WebmVideoWebViewController _controller({
  GlobalKey<OmniVideoPlayerInitializerState>? key,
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
  isFile: false,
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
}
