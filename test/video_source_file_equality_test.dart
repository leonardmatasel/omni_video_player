import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';

void main() {
  test(
    'due config file con lo stesso path sono uguali, con lo stesso hashCode',
    () {
      final a = VideoSourceConfiguration.file(videoFile: File('/tmp/a.mp4'));
      final b = VideoSourceConfiguration.file(videoFile: File('/tmp/a.mp4'));

      expect(identical(a.videoFile, b.videoFile), isFalse);
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    },
  );

  test('config file con path diversi non sono uguali', () {
    final a = VideoSourceConfiguration.file(videoFile: File('/tmp/a.mp4'));
    final b = VideoSourceConfiguration.file(videoFile: File('/tmp/b.mp4'));

    expect(a == b, isFalse);
  });
}
