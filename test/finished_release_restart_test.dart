import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';
import 'support/platform_channel_stubs.dart';

Widget _player(
  VideoPlayerConfiguration configuration,
  VideoPlayerCallbacks callbacks,
) => MaterialApp(
  home: Scaffold(
    body: OmniVideoPlayerTheme(
      data: OmniVideoPlayerThemeData(),
      child: Center(
        child: SizedBox(
          width: 200,
          height: 400,
          child: ListView(
            children: [
              OmniVideoPlayer(
                configuration: configuration,
                callbacks: callbacks,
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

/// Smonta l'albero e lascia scadere i timer di init, altrimenti il framework segnala un timer pendente.
Future<void> _drain(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 31));
}

void main() {
  late VideoPlayerPlatform original;
  late FakeVideoPlayerPlatform platform;

  setUp(() {
    stubVolumeControllerChannel();
    original = VideoPlayerPlatform.instance;
    platform = FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = platform;
  });

  tearDown(() {
    platform.close();
    VideoPlayerPlatform.instance = original;
  });

  testWidgets(
    'un video finito rilasciato fuori vista torna da zero: onFinished non riscatta',
    (tester) async {
      var finished = 0;
      OmniPlaybackController? controller;
      final configuration = VideoPlayerConfiguration(
        videoSourceConfiguration: VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.invalid/clip.mp4'),
        ).copyWith(autoPlay: true),
      );

      await tester.pumpWidget(
        _player(
          configuration,
          VideoPlayerCallbacks(
            onControllerCreated: (c) => controller = c,
            onFinished: () => finished++,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      // Durata fittizia di 10s: il seek alla fine fa scattare onFinished una volta.
      await tester.runAsync(() async {
        controller!.seekTo(const Duration(seconds: 10));
        // Attende la posizione d'arrivo, non un tempo fisso.
        for (var i = 0; i < 100 && !controller!.isFinished; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pump();
      expect(finished, 1);

      final finishedController = controller!;
      final callsBeforeRelease = platform.calls.length;
      configuration.globalKeyInitializer.currentState!.releaseForOffView();
      await tester.pump();

      // Tornato in vista: si reinizializza e autoPlay riparte da zero.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(controller, isNot(same(finishedController)));
      // Il ritorno non riporta il video alla fine: niente seek a 10s.
      expect(
        platform.calls.skip(callsBeforeRelease),
        isNot(contains('seek:10000')),
      );
      expect(controller!.currentPosition, Duration.zero);
      expect(controller!.isFinished, isFalse);
      expect(finished, 1);

      await _drain(tester);
    },
  );
}
