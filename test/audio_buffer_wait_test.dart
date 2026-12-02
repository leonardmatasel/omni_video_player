import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_others/generic_playback_controller.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';

void main() {
  late FakeVideoPlayerPlatform platform;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    platform = FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = platform;
  });

  tearDown(() {
    platform.close();
    debugDefaultTargetPlatformOverride = null;
  });

  test(
    'play does not wait longer for a stuck audio buffer than for video',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final controller = await GenericPlaybackController.create(
        videoUrl: Uri.parse('https://example.com/v.mp4'),
        audioUrl: Uri.parse('https://example.com/a.m4a'),
        dataSource: null,
        file: null,
        initialPlaybackSpeed: null,
        callbacks: const VideoPlayerCallbacks(),
        type: VideoSourceType.network,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      );
      addTearDown(controller.dispose);
      platform.calls.clear();

      // Player 0 is the video, player 1 the audio.
      platform.sendBufferingStart(1);
      await Future<void>.delayed(Duration.zero);
      expect(controller.audioController!.value.isBuffering, isTrue);
      final watch = Stopwatch()..start();
      await controller.play(useGlobalController: false);
      watch.stop();

      expect(platform.calls, contains('play'));
      // The video waits at most 2 s for its buffer; audio gets the same bound.
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    },
  );
}
