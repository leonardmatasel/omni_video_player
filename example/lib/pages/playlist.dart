import 'package:example/strings/strings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';

/// The player's theme in the app's language, with the example's own colours and icons.
OmniVideoPlayerThemeData playlistTheme(Strings strings) =>
    OmniVideoPlayerThemeData().copyWith(
      labels: strings.playerLabels,
      colors: VideoPlayerColorScheme().copyWith(
        controlButtonBackground: Colors.deepPurple,
        controlButtonIcon: Colors.white,
      ),
      icons: VideoPlayerIconTheme().copyWith(
        skipPrevious: Icons.fast_rewind_rounded,
        skipNext: Icons.fast_forward_rounded,
      ),
      accessibility: strings.playerAccessibility.copyWith(
        previousTrackLabel: strings.previousSong,
        nextTrackLabel: strings.nextSong,
      ),
    );

class Playlist extends StatelessWidget {
  const Playlist({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(Localizations.localeOf(context).languageCode);
    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: Center(
        child: OmniVideoPlaylist(
          playlistConfiguration: PlaylistConfiguration(
            autoAdvance: true,
            loop: true,
            items: [
              VideoSourceConfiguration.youtube(
                videoUrl: Uri.parse(
                  'https://www.youtube.com/watch?v=djV11Xbc914',
                ),
              ),
              VideoSourceConfiguration.youtube(
                videoUrl: Uri.parse(
                  'https://www.youtube.com/watch?v=Zi_XLOBDo_Y',
                ),
              ),
              VideoSourceConfiguration.youtube(
                videoUrl: Uri.parse(
                  'https://www.youtube.com/watch?v=fJ9rUzIMcZQ',
                ),
              ),
            ],
          ),
          playerConfiguration: VideoPlayerConfiguration(
            liveLabel: strings.liveLabel,
            videoSourceConfiguration: VideoSourceConfiguration.youtube(
              videoUrl: Uri.parse(
                'https://www.youtube.com/watch?v=djV11Xbc914',
              ),
            ),
            playerUIVisibilityOptions: PlayerUIVisibilityOptions(
              enableZoom: true,
            ),
            playerTheme: playlistTheme(strings),
          ),
          callbacks: VideoPlayerCallbacks(),
          playlistCallbacks: PlaylistCallbacks(
            onVideoChanged: (index) => debugPrint('Playlist: now at $index'),
            onPlaylistCompleted: () => debugPrint('Playlist: completed'),
          ),
        ),
      ),
    );
  }
}
