import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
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

  Future<GenericPlaybackController> newController({
    VideoPlayerCallbacks callbacks = const VideoPlayerCallbacks(),
  }) async {
    final controller = await GenericPlaybackController.create(
      videoUrl: Uri.parse('https://example.com/v.mp4'),
      dataSource: null,
      file: null,
      initialPlaybackSpeed: null,
      callbacks: callbacks,
      type: VideoSourceType.network,
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
    );
    addTearDown(controller.dispose);
    platform.calls.clear();

    return controller;
  }

  test('a replay seeks back to zero off Android', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final controller = await newController();

    await controller.replay(useGlobalController: false);

    expect(platform.calls, contains('seek:0'));
    expect(platform.calls, isNot(contains('create')));
  });

  test('on Android a replay rebuilds the player instead of seeking', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final controller = await newController();

    await controller.replay(useGlobalController: false);

    // The flush behind a seek can take tens of seconds there; a fresh player
    // starts over with no flush at all.
    expect(platform.calls, contains('create'));
    expect(platform.calls, isNot(contains('seek:0')));
  });

  test('isReplaying covers the window and closes on playback', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final controller = await newController();

    final seen = <bool>[];
    controller.addListener(() => seen.add(controller.isReplaying));

    expect(controller.isReplaying, isFalse);
    await controller.replay(useGlobalController: false);

    // A UI reading isPlaying/isSeeking alone sees a stopped video for all of
    // this window and offers a restart that is already happening.
    expect(seen, contains(true));
    expect(controller.isReplaying, isFalse);
  });

  test(
    'on Android a replay keeps the chosen speed on the rebuilt player',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final controller = await newController();
      await controller.setPlaybackSpeed(1.5);
      platform.speeds.clear();

      await controller.replay(useGlobalController: false);

      // The rebuilt player starts at 1.0 unless the speed is reapplied to it.
      expect(controller.playbackSpeed, 1.5);
      expect(platform.speeds, [1.5]);
    },
  );

  test('on Android a replay rebuilds on the current quality and puts the '
      'separate audio back at zero', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final controller = await GenericPlaybackController.create(
      videoUrl: Uri.parse('https://example.com/720'),
      audioUrl: Uri.parse('https://example.com/audio'),
      dataSource: null,
      file: null,
      initialPlaybackSpeed: null,
      callbacks: const VideoPlayerCallbacks(),
      type: VideoSourceType.youtube,
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      qualityUrls: {
        OmniVideoQuality.high720: Uri.parse('https://example.com/720'),
        OmniVideoQuality.medium360: Uri.parse('https://example.com/360'),
      },
      currentVideoQuality: OmniVideoQuality.high720,
    );
    addTearDown(controller.dispose);
    final audio = controller.audioController!;

    await controller.switchQuality(OmniVideoQuality.medium360);
    await controller.seekTo(const Duration(seconds: 10));
    expect(audio.value.position, isNot(Duration.zero));

    await controller.replay(useGlobalController: false);

    // The replay rebuilds from the quality on screen, not the first one.
    expect(controller.videoController.dataSource, 'https://example.com/360');
    expect(audio.value.position, Duration.zero);
  });

  test('on Android a rebuild that fails keeps the old player and closes the '
      'replay', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final controller = await newController();
    final before = controller.videoController;
    platform.failInit = true;

    await controller.replay(useGlobalController: false);

    expect(controller.videoController, same(before));
    expect(controller.isReplaying, isFalse);
    expect(controller.isSeeking, isFalse);
  });

  test('on Android a replay asks onSeekRequest for zero and stops when it is '
      'refused', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final asked = <Duration>[];
    final controller = await newController(
      callbacks: VideoPlayerCallbacks(
        onSeekRequest: (target) {
          asked.add(target);

          return false;
        },
      ),
    );

    await controller.replay(useGlobalController: false);

    // Same contract as the seek path: the app that refuses zero stops it.
    expect(asked, [Duration.zero]);
    expect(platform.calls, isNot(contains('create')));
    expect(platform.calls, isNot(contains('play')));
    expect(controller.isReplaying, isFalse);
  });

  test('off Android a replay refused by onSeekRequest neither seeks nor '
      'plays', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final controller = await newController(
      callbacks: VideoPlayerCallbacks(onSeekRequest: (_) => false),
    );

    await controller.replay(useGlobalController: false);

    expect(platform.calls, isNot(contains('seek:0')));
    expect(platform.calls, isNot(contains('play')));
    expect(controller.isReplaying, isFalse);
  });

  test('a quality switch that fails puts a playing video back to play on '
      'the old quality', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final controller = await GenericPlaybackController.create(
      videoUrl: Uri.parse('https://example.com/720'),
      dataSource: null,
      file: null,
      initialPlaybackSpeed: null,
      callbacks: const VideoPlayerCallbacks(),
      type: VideoSourceType.youtube,
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      qualityUrls: {
        OmniVideoQuality.high720: Uri.parse('https://example.com/720'),
        OmniVideoQuality.medium360: Uri.parse('https://example.com/360'),
      },
      currentVideoQuality: OmniVideoQuality.high720,
    );
    addTearDown(controller.dispose);
    await controller.play(useGlobalController: false);
    expect(controller.isPlaying, isTrue);
    final before = controller.videoController;
    platform.calls.clear();
    platform.failInit = true;

    await controller.switchQuality(OmniVideoQuality.medium360);

    expect(controller.videoController, same(before));
    expect(controller.currentVideoQuality, OmniVideoQuality.high720);
    // The failed player's dispose is async and can land after the play.
    expect(platform.calls.where((c) => c != 'dispose').last, 'play');
  });
}
