# omni_video_player example

One widget for every source: only `videoSourceConfiguration` changes.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';

void main() => runApp(const MaterialApp(home: PlayerPage()));

class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: OmniVideoPlayer(
          callbacks: VideoPlayerCallbacks(
            onControllerCreated: (controller) {
              // Play, pause, seek, volume, quality: the same API for every source.
            },
          ),
          configuration: VideoPlayerConfiguration(
            videoSourceConfiguration: VideoSourceConfiguration.youtube(
              videoUrl: Uri.parse('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
              preferredQualities: [OmniVideoQuality.high720],
            ),
            // Or: .vimeo(videoId: '1017406920')
            //     .network(videoUrl: Uri.parse('https://example.com/video.m3u8'))
            //     .asset(videoDataSource: 'assets/video.mp4')
            //     .file(videoFile: File('/path/to/video.mp4'))
          ),
        ),
      ),
    );
  }
}
```

The full example app is a configurator: pick a source, change any option, and it
shows the matching Dart code. It is in the
[repository](https://github.com/leonardmatasel/omni_video_player/tree/main/example).
