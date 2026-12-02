import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_initializer.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/_webm/webm_webview_event_handler.dart';

import 'support/platform_channel_stubs.dart';

const _url = 'https://example.com/v.webm';

VideoPlayerConfiguration _config({
  GlobalKey<OmniVideoPlayerInitializerState>? key,
  bool autoPlay = false,
}) => VideoPlayerConfiguration(
  globalKeyInitializer: key,
  videoSourceConfiguration: VideoSourceConfiguration.network(
    videoUrl: Uri.parse(_url),
  ).copyWith(autoPlay: autoPlay),
);

WebmVideoWebViewController _controller({GlobalPlaybackController? global}) =>
    WebmVideoWebViewController(
      duration: const Duration(seconds: 1),
      isLive: false,
      size: const Size(640, 360),
      callbacks: const VideoPlayerCallbacks(),
      options: _config(),
      videoUrlStr: _url,
      globalController: global,
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      isFile: false,
    );

/// Un player che registra play e pause senza una WebView.
class _RecordingController extends WebmVideoWebViewController {
  _RecordingController(GlobalPlaybackController global)
    : super(
        duration: const Duration(seconds: 10),
        isLive: false,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: _config(),
        videoUrlStr: _url,
        globalController: global,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
        isFile: false,
      );

  final List<String> calls = [];

  @override
  Future<void> play({bool useGlobalController = true}) async =>
      calls.add('play');

  @override
  Future<void> pause({bool useGlobalController = true}) async =>
      calls.add('pause');
}

/// `refresh()` dell'initializer contato, senza rifare l'init.
class _CountingInitializerState extends OmniVideoPlayerInitializerState {
  int refreshes = 0;

  @override
  Future<bool> refresh({
    VideoSourceConfiguration? videoSourceConfiguration,
  }) async {
    refreshes++;
    return true;
  }
}

class _CountingInitializer extends OmniVideoPlayerInitializer {
  _CountingInitializer({super.key})
    : super(
        configuration: _config(),
        callbacks: const VideoPlayerCallbacks(),
        buildPlayer: (_, _, _) => const SizedBox.shrink(),
      );

  @override
  OmniVideoPlayerInitializerState createState() => _CountingInitializerState();
}

void main() {
  setUp(stubVolumeControllerChannel);

  group('Ready dopo restart()', () {
    test('il secondo Ready non rifa le impostazioni iniziali', () async {
      var created = 0;
      final controller = _controller();
      final handler = WebmVideoWebViewEventHandler(
        controller,
        _config(),
        VideoPlayerCallbacks(onControllerCreated: (_) => created++),
      );

      await handler.handleReady({'duration': 0});
      expect(created, 1);

      controller.volume = 0.3;
      await handler.handleReady({'duration': 0});

      expect(created, 1);
      expect(controller.volume, 0.3);
    });
  });

  group('autoplay', () {
    test('con un altro player in riproduzione lo mette in pausa', () async {
      final global = GlobalPlaybackController();
      final other = _RecordingController(global);
      await global.requestPlay(other);

      final controller = _controller(global: global);
      controller.isFullyVisible = true;
      final handler = WebmVideoWebViewEventHandler(
        controller,
        _config(autoPlay: true),
        const VideoPlayerCallbacks(),
      );
      await handler.handleReady({'duration': 0});

      expect(other.calls, contains('pause'));
      expect(global.currentVideoPlaying, controller);
    });

    test('fuori schermo al Ready non parte: lo fa la visibilita', () async {
      final player = _RecordingController(GlobalPlaybackController());
      player.isFullyVisible = false;
      final handler = WebmVideoWebViewEventHandler(
        player,
        _config(autoPlay: true),
        const VideoPlayerCallbacks(),
      );
      await handler.handleReady({'duration': 0});

      expect(player.calls, isNot(contains('play')));
    });

    test('visibile al Ready parte', () async {
      final player = _RecordingController(GlobalPlaybackController());
      player.isFullyVisible = true;
      final handler = WebmVideoWebViewEventHandler(
        player,
        _config(autoPlay: true),
        const VideoPlayerCallbacks(),
      );
      await handler.handleReady({'duration': 0});

      expect(player.calls, contains('play'));
    });
  });

  group('handlePlaybackProgress', () {
    test('la prima durata vera non perde la posizione del suo tick', () {
      final controller = _controller();
      final handler = WebmVideoWebViewEventHandler(
        controller,
        _config(),
        const VideoPlayerCallbacks(),
      );

      handler.handlePlaybackProgress({'currentTime': 5, 'duration': 10});

      expect(controller.currentPosition, const Duration(seconds: 5));
      expect(controller.duration, const Duration(seconds: 10));
    });
  });

  group('handleError', () {
    testWidgets('non chiama refresh: lo fa l\'initializer', (tester) async {
      final key = GlobalKey<OmniVideoPlayerInitializerState>();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: OmniVideoPlayerTheme(
            data: OmniVideoPlayerThemeData(),
            child: _CountingInitializer(key: key),
          ),
        ),
      );
      // L'init reale fallisce nel test: il tempo lascia scadere i suoi retry.
      await tester.pump(const Duration(seconds: 5));

      final controller = _controller();
      WebmVideoWebViewEventHandler(
        controller,
        _config(key: key),
        const VideoPlayerCallbacks(),
      ).handleError('network');

      expect(controller.hasError, isTrue);
      expect((key.currentState! as _CountingInitializerState).refreshes, 0);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
