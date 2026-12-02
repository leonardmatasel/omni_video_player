import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_others/generic_playback_controller.dart';
import 'package:omni_video_player/src/_vimeo/vimeo_controller.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/_model/youtube_player_state.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_event_handler.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';

/// Fake che lancia [onPlay] dopo ogni `play` della piattaforma.
class _PlayHookPlatform extends FakeVideoPlayerPlatform {
  void Function()? onPlay;

  @override
  Future<void> play(int playerId) async {
    await super.play(playerId);
    onPlay?.call();
  }
}

void main() {
  late _PlayHookPlatform platform;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    platform = _PlayHookPlatform();
    VideoPlayerPlatform.instance = platform;
  });

  tearDown(() {
    platform.close();
  });

  Future<GenericPlaybackController> newController(List<Duration> ends) async {
    final controller = await GenericPlaybackController.create(
      videoUrl: Uri.parse('https://example.com/v.mp4'),
      dataSource: null,
      file: null,
      initialPlaybackSpeed: null,
      callbacks: VideoPlayerCallbacks(onSeekEnd: ends.add),
      type: VideoSourceType.network,
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
    );
    addTearDown(controller.dispose);

    return controller;
  }

  test(
    'seekTo in pausa chiama onSeekEnd una volta, con la posizione arrivata',
    () async {
      final ends = <Duration>[];
      final controller = await newController(ends);

      await controller.seekTo(const Duration(seconds: 5));

      expect(ends, [const Duration(seconds: 5)]);
    },
  );

  test(
    'seekTo in play chiama onSeekEnd una volta sola, con la posizione arrivata',
    () async {
      final ends = <Duration>[];
      final controller = await newController(ends);
      await controller.play(useGlobalController: false);
      ends.clear();
      // play() avanza il video oltre la posizione d'arrivo.
      platform.onPlay = () => controller.videoController.value = controller
          .videoController
          .value
          .copyWith(position: const Duration(seconds: 7));

      await controller.seekTo(const Duration(seconds: 5));
      platform.onPlay = null;

      expect(ends, [const Duration(seconds: 5)]);
    },
  );

  test('play senza seek non chiama onSeekEnd', () async {
    final ends = <Duration>[];
    final controller = await newController(ends);

    await controller.play(useGlobalController: false);

    expect(ends, isEmpty);
  });

  test('due isSeeking = false di fila danno una sola chiamata di onSeekEnd (Vimeo)', () {
    final ends = <Duration>[];
    final vimeo = VimeoController.create(
      videoId: '123',
      globalController: null,
      initialPosition: Duration.zero,
      initialVolume: 1.0,
      duration: const Duration(seconds: 100),
      size: const Size(640, 360),
      callbacks: VideoPlayerCallbacks(onSeekEnd: ends.add),
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      options: VideoPlayerConfiguration(
        videoSourceConfiguration: VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/v.mp4'),
        ),
      ),
    );

    vimeo.isSeeking = true;
    vimeo.isSeeking = false;
    vimeo.isSeeking = false;

    expect(ends, hasLength(1));
  });

  test('due isSeeking = false di fila danno una sola chiamata di onSeekEnd (YouTube WebView)', () {
    final ends = <Duration>[];
    final youtube = YouTubeWebViewController(
      duration: const Duration(seconds: 10),
      isLive: false,
      size: const Size(640, 360),
      callbacks: VideoPlayerCallbacks(onSeekEnd: ends.add),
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

    youtube.isSeeking = true;
    youtube.isSeeking = false;
    youtube.isSeeking = false;

    expect(ends, hasLength(1));
  });

  test(
    'uno stato del player non chiude un seek senza seekTo (YouTube WebView)',
    () async {
      final ends = <Duration>[];
      final youtube = YouTubeWebViewController(
        duration: const Duration(seconds: 10),
        isLive: false,
        size: const Size(640, 360),
        callbacks: VideoPlayerCallbacks(onSeekEnd: ends.add),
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
      final handler = YouTubeWebViewEventHandler(
        youtube,
        VideoPlayerConfiguration(
          videoSourceConfiguration: VideoSourceConfiguration.youtube(
            videoUrl: Uri.parse('https://youtu.be/abc'),
            webView: const YoutubeWebViewConfiguration(),
          ),
        ),
        const VideoPlayerCallbacks(),
      );
      final buffering = YoutubePlayerState.buffering.code;
      // La durata del costruttore non conta come nota: senza, handleStateChange la chiede a YouTube.
      youtube.duration = const Duration(seconds: 10);

      youtube.isSeeking = true;
      await handler.handleStateChange(buffering);

      expect(ends, isEmpty);
      expect(youtube.isSeeking, isTrue);

      await youtube.seekTo(const Duration(seconds: 5));
      await handler.handleStateChange(buffering);

      expect(ends, [const Duration(seconds: 5)]);
    },
  );

  test(
    'due isSeeking = false di fila danno una sola chiamata di onSeekEnd (WebM)',
    () {
      final ends = <Duration>[];
      final webm = WebmVideoWebViewController(
        duration: const Duration(seconds: 10),
        isLive: false,
        size: const Size(640, 360),
        callbacks: VideoPlayerCallbacks(onSeekEnd: ends.add),
        options: VideoPlayerConfiguration(
          videoSourceConfiguration: VideoSourceConfiguration.network(
            videoUrl: Uri.parse('https://example.com/v.webm'),
          ),
        ),
        videoUrlStr: 'https://example.com/v.webm',
        globalController: null,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
        isFile: false,
      );

      webm.isSeeking = true;
      webm.isSeeking = false;
      webm.isSeeking = false;

      expect(ends, hasLength(1));
    },
  );
}
