import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/src/controllers/video_playback_controller.dart';

void main() {
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  test('on Android asset and file sources mix with other apps audio', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    final asset = VideoPlaybackController.asset('assets/v.mp4');
    final file = VideoPlaybackController.file(File('/tmp/v.mp4'));
    addTearDown(asset.dispose);
    addTearDown(file.dispose);

    expect(asset.videoPlayerOptions?.mixWithOthers, isTrue);
    expect(file.videoPlayerOptions?.mixWithOthers, isTrue);
  });

  test('the three constructors get the same options on Android', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    final uri = VideoPlaybackController.uri(
      Uri.parse('https://example.com/v.mp4'),
    );
    final asset = VideoPlaybackController.asset('assets/v.mp4');
    final file = VideoPlaybackController.file(File('/tmp/v.mp4'));
    addTearDown(uri.dispose);
    addTearDown(asset.dispose);
    addTearDown(file.dispose);

    expect(
      asset.videoPlayerOptions?.mixWithOthers,
      uri.videoPlayerOptions?.mixWithOthers,
    );
    expect(
      file.videoPlayerOptions?.mixWithOthers,
      uri.videoPlayerOptions?.mixWithOthers,
    );
  });
}
