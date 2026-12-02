import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_view.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'support/fake_video_player_platform.dart';
import 'support/platform_channel_stubs.dart';

const _url = 'https://example.com/v.webm';

final _config = VideoPlayerConfiguration(
  videoSourceConfiguration: VideoSourceConfiguration.network(
    videoUrl: Uri.parse(_url),
  ),
);

/// Un WebM senza WebView; `seekable: false` fa il WebM di iOS.
class _Webm extends WebmVideoWebViewController {
  _Webm({super.globalController, this.seekable = true})
    : super(
        duration: const Duration(seconds: 10),
        isLive: false,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: _config,
        videoUrlStr: _url,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
        isFile: false,
      );

  final bool seekable;
  final List<String> calls = [];

  @override
  bool get supportsSeek => seekable;

  @override
  Future<void> pause({bool useGlobalController = true}) async {
    calls.add('pause');
    await super.pause(useGlobalController: useGlobalController);
  }
}

void main() {
  setUp(stubVolumeControllerChannel);

  group('schermo intero', () {
    test('play mette in pausa il player che suonava', () async {
      final global = GlobalPlaybackController();
      final other = _Webm(globalController: global);
      await global.requestPlay(other);

      final controller = _Webm(globalController: global)..isFullScreen = true;
      await controller.play();

      expect(other.calls, contains('pause'));
      expect(global.currentVideoPlaying, controller);
    });

    test('pause passa dal globale', () async {
      final global = GlobalPlaybackController();
      final controller = _Webm(globalController: global);
      await global.requestPlay(controller);

      controller.isFullScreen = true;
      await controller.pause();

      expect(global.currentVideoPlaying, isNull);
    });
  });

  group('replay', () {
    test('un WebM che non fa seek passa dal globale', () async {
      final global = GlobalPlaybackController();
      final other = _Webm(globalController: global);
      await global.requestPlay(other);

      final controller = _Webm(globalController: global, seekable: false);
      await controller.replay();

      expect(other.calls, contains('pause'));
      expect(global.currentVideoPlaying, controller);
    });
  });

  group('fuori vista', () {
    late FakeVideoPlayerPlatform platform;

    setUp(() {
      VisibilityDetectorController.instance.updateInterval = Duration.zero;
      platform = FakeVideoPlayerPlatform();
      VideoPlayerPlatform.instance = platform;
    });

    tearDown(() => platform.close());

    Future<int> scrollAway(WidgetTester tester, _Webm controller) async {
      var releases = 0;
      final scroll = ScrollController();
      await tester.pumpWidget(
        MaterialApp(
          home: OmniVideoPlayerTheme(
            data: OmniVideoPlayerThemeData(),
            child: Material(
              child: SingleChildScrollView(
                controller: scroll,
                child: Column(
                  children: [
                    SizedBox(
                      height: 300,
                      child: OmniVideoPlayerView(
                        controller: controller,
                        configuration: _config,
                        callbacks: const VideoPlayerCallbacks(),
                        onReleaseForOffView: () => releases++,
                      ),
                    ),
                    const SizedBox(height: 5000),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      scroll.jumpTo(3000);
      await tester.pump();
      await tester.pump();
      return releases;
    }

    testWidgets('un WebM che non fa seek si mette in pausa', (tester) async {
      final controller = _Webm(seekable: false)..isPlaying = true;

      expect(await scrollAway(tester, controller), 0);
      expect(controller.calls, contains('pause'));
    });

    testWidgets('un WebM che fa seek si rilascia', (tester) async {
      final controller = _Webm()..isPlaying = true;

      expect(await scrollAway(tester, controller), 1);
    });
  });
}
