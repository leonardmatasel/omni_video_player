import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/src/controllers/video_playback_controller.dart';
import 'package:video_player/video_player.dart';

void main() {
  test('una diretta e\' HLS', () {
    final controller = VideoPlaybackController.uri(
      Uri.parse('https://manifest.googlevideo.com/live'),
      isLive: true,
    );

    expect(controller.formatHint, VideoFormat.hls);
  });

  test('un data: application/dash+xml e\' DASH', () {
    final controller = VideoPlaybackController.uri(
      Uri.dataFromString(
        '<MPD/>',
        mimeType: 'application/dash+xml',
        base64: true,
      ),
    );

    expect(controller.formatHint, VideoFormat.dash);
  });

  test('un URL normale non ha formato', () {
    final controller = VideoPlaybackController.uri(
      Uri.parse('https://rr1.googlevideo.com/videoplayback?itag=18'),
    );

    expect(controller.formatHint, isNull);
  });
}
