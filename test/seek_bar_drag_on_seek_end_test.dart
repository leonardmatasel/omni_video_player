import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_others/generic_playback_controller.dart';
import 'package:omni_video_player/src/widgets/bottom_control_bar/progress_bar.dart';
import 'package:omni_video_player/src/widgets/bottom_control_bar/video_playback_control_bar.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';
import 'support/platform_channel_stubs.dart';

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
    VideoPlayerPlatform.instance = original;
    platform.close();
  });

  testWidgets(
    'trascinare la barra chiama onSeekEnd una volta sola, con la posizione arrivata',
    (tester) async {
      final ends = <Duration>[];
      final options = VideoPlayerConfiguration(
        videoSourceConfiguration: VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/v.mp4'),
        ),
      );
      final controller = (await tester.runAsync(
        () => GenericPlaybackController.create(
          videoUrl: Uri.parse('https://example.com/v.mp4'),
          dataSource: null,
          file: null,
          initialPlaybackSpeed: null,
          callbacks: VideoPlayerCallbacks(onSeekEnd: ends.add),
          type: VideoSourceType.network,
          globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
        ),
      ))!;

      await tester.pumpWidget(
        MaterialApp(
          home: OmniVideoPlayerTheme(
            data: OmniVideoPlayerThemeData(),
            child: Scaffold(
              body: SizedBox(
                width: 400,
                child: VideoPlaybackControlBar(
                  controller: controller,
                  options: options,
                  callbacks: VideoPlayerCallbacks(onSeekEnd: ends.add),
                  onStartInteraction: () {},
                  onEndInteraction: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.drag(find.byType(ProgressBar), const Offset(100, 0));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(ends, hasLength(1));
      expect(ends.single, greaterThan(Duration.zero));
    },
  );
}
