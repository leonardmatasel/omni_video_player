import 'dart:io';

import 'package:example/choices.dart';
import 'package:example/dart_code.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';

void main() {
  test('the set values that apply, as the configured fixture', () {
    final choices = Choices({
      'source': File('/data/user/0/picked.mp4'),
      'autoPlay': true,
      'initialVolume': 0.5,
      'initialPosition': const Duration(seconds: 5),
      'availablePlaybackSpeed': const [0.5, 1.0, 2.0],
      // These three do nothing for a file on Android: left out.
      'preferredQualities': const [OmniVideoQuality.high720],
      'youtubeWebView.enableFallback': false,
      'mixWithOthers': true,
      'enableBackgroundOverlayClip': false,
      'thumbnailFit': BoxFit.contain,
      'showSeekBar': false,
      'videoFit': BoxFit.cover,
      'customAspectRatioNormal': 16 / 9,
      'restoreOrientationsAfterFullscreen': const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
      ],
      'colors.active': const Color(0xFFF44336),
      'shapes.borderRadius': 12.0,
      'backdrop.alpha': 200,
    });

    expect(
      dartCode(choices),
      File('test/fixtures/configured_player.dart').readAsStringSync(),
    );
  });

  test('the code keeps a value that works on some platform', () {
    // initialVolume is off for YouTube on web, mixWithOthers on Android.
    final youtube = Choices({'source': 'youtube', 'initialVolume': 0.5});
    expect(dartCode(youtube), contains('initialVolume: 0.5'));
    final network = Choices({'source': 'webm-16-9', 'mixWithOthers': true});
    expect(dartCode(network), contains('mixWithOthers: true'));
  });

  test('a quality out of its limit is left out, the code compiles', () {
    final youtube = Choices({
      'source': 'youtube',
      'availableQualities': const [OmniVideoQuality.low144],
    });
    final code = dartCode(youtube);
    expect(code, isNot(contains('availableQualities')));
    expect(code, isNot(contains('preferredQualities')));
  });

  test('a speed pair out of its limit is left out of the code', () {
    final youtube = Choices({
      'source': 'youtube',
      'availablePlaybackSpeed': const [0.5, 2.0],
    });
    final code = dartCode(youtube);
    expect(code, isNot(contains('availablePlaybackSpeed')));
    expect(code, isNot(contains('initialPlaybackSpeed')));
  });

  test('the defaults pass only the source, as the default fixture', () {
    expect(
      dartCode(const Choices()),
      File('test/fixtures/default_player.dart').readAsStringSync(),
    );
  });
}
