import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';

class YTLive extends StatelessWidget {
  const YTLive({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.redAccent,
      body: Center(
        child: OmniVideoPlayer(
          callbacks: VideoPlayerCallbacks(
            onControllerCreated: (controller) {
              // For more details, see example/lib/example.dart or refer to the "Sync UI" section in the README.
            },
          ),
          configuration: VideoPlayerConfiguration(
            videoSourceConfiguration: VideoSourceConfiguration.youtube(
              videoUrl: Uri.parse(
                'https://www.youtube.com/watch?v=4xDzrJKXOOY',
              ),
            ),
            customPlayerWidgets: CustomPlayerWidgets().copyWith(
              loadingWidget: CircularProgressIndicator(color: Colors.white),
              thumbnailFit: BoxFit.fitWidth,
            ),
            playerUIVisibilityOptions: PlayerUIVisibilityOptions(
              enableZoom: true,
              showLiveIndicator: true,
              showFullScreenButton: true,
              showGradientBottomControl: true,
              useSafeAreaForBottomControls: true,
            ),
            liveLabel: 'LIVE LOFI GIRL',
            playerTheme: OmniVideoPlayerThemeData().copyWith(
              colors: VideoPlayerColorScheme().copyWith(
                liveIndicator: Colors.white,
              ),
              backdrop: VideoPlayerBackdropTheme().copyWith(
                backgroundColor: Colors.black,
                alpha: 100,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
