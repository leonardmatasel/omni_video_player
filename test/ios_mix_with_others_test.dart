import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_others/generic_playback_controller.dart';
import 'package:omni_video_player/src/controllers/video_playback_controller.dart';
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

  test('on iOS asset and file sources mix only when asked', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    final mixing = VideoPlaybackController.asset(
      'assets/v.mp4',
      mixWithOthers: true,
    );
    final mixingFile = VideoPlaybackController.file(
      File('/tmp/v.mp4'),
      mixWithOthers: true,
    );
    final plain = VideoPlaybackController.asset('assets/v.mp4');
    final plainFile = VideoPlaybackController.file(File('/tmp/v.mp4'));
    addTearDown(mixing.dispose);
    addTearDown(mixingFile.dispose);
    addTearDown(plain.dispose);
    addTearDown(plainFile.dispose);

    expect(mixing.videoPlayerOptions?.mixWithOthers, isTrue);
    expect(mixingFile.videoPlayerOptions?.mixWithOthers, isTrue);
    expect(plain.videoPlayerOptions?.mixWithOthers, isFalse);
    expect(plainFile.videoPlayerOptions?.mixWithOthers, isFalse);
  });

  test(
    'GenericPlaybackController.create passes mixWithOthers to an asset on iOS',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      final controller = await GenericPlaybackController.create(
        videoUrl: null,
        dataSource: 'assets/v.mp4',
        file: null,
        initialPlaybackSpeed: null,
        callbacks: const VideoPlayerCallbacks(),
        type: VideoSourceType.asset,
        mixWithOthers: true,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      );
      addTearDown(controller.dispose);

      expect(
        controller.videoController.videoPlayerOptions?.mixWithOthers,
        isTrue,
      );
    },
  );
}
