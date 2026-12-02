import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/utils/animated_blurred_circle_background.dart';
import 'package:omni_video_player/src/widgets/controls/video_control_icon_button.dart';
import 'package:omni_video_player/src/widgets/controls/video_play_pause_button.dart';
import 'package:omni_video_player/src/widgets/playlist/playlist_navigation_overlay.dart';

import 'support/platform_channel_stubs.dart';

/// Stato di riproduzione pilotabile dal test.
class _Controller extends WebmVideoWebViewController {
  _Controller()
    : super(
        duration: const Duration(seconds: 10),
        isLive: false,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: _config,
        videoUrlStr: 'https://example.com/v.webm',
        globalController: null,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
        isFile: false,
      );

  bool playing = true;
  bool finished = false;

  @override
  bool get isPlaying => playing;

  @override
  bool get isFinished => finished;

  void setPlaying(bool value) {
    playing = value;
    notifyListeners();
  }
}

final _config = VideoPlayerConfiguration(
  videoSourceConfiguration: VideoSourceConfiguration.network(
    videoUrl: Uri.parse('https://example.com/v.webm'),
  ),
);

Widget _withMotion(bool reduce, Widget child) => MediaQuery(
  data: MediaQueryData(disableAnimations: reduce),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: OmniVideoPlayerTheme(
      data: OmniVideoPlayerThemeData(),
      child: Material(child: child),
    ),
  ),
);

Widget _background(bool reduce) => _withMotion(
  reduce,
  const SizedBox(
    width: 300,
    height: 300,
    child: AnimatedBlurredCircleBackground(),
  ),
);

Widget _button(bool reduce, _Controller controller) => _withMotion(
  reduce,
  VideoPlayPauseButton(
    controller: controller,
    autoMuteOnStart: false,
    showReplayButton: true,
  ),
);

void main() {
  setUp(stubVolumeControllerChannel);

  testWidgets('with reduce motion the background does not animate', (
    tester,
  ) async {
    await tester.pumpWidget(_background(true));

    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('without reduce motion the background keeps moving', (
    tester,
  ) async {
    await tester.pumpWidget(_background(false));

    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('with reduce motion the icon changes with no duration', (
    tester,
  ) async {
    final controller = _Controller();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_button(true, controller));

    controller.setPlaying(false);
    await tester.pump();

    final icon = tester.widget<AnimatedIcon>(
      find.byKey(const ValueKey('play_pause')),
    );
    expect(icon.progress.value, 0.0);
    expect(
      tester.widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher)).duration,
      Duration.zero,
    );
  });

  testWidgets('without reduce motion the icon still animates', (tester) async {
    final controller = _Controller();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_button(false, controller));

    controller.setPlaying(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final icon = tester.widget<AnimatedIcon>(
      find.byKey(const ValueKey('play_pause')),
    );
    expect(icon.progress.value, greaterThan(0.0));
    expect(icon.progress.value, lessThan(1.0));
    expect(
      tester.widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher)).duration,
      const Duration(milliseconds: 600),
    );
  });

  OmniPlaylistController playlistAtFirst() {
    VideoSourceConfiguration source(String id) =>
        VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/$id.webm'),
        );
    return OmniPlaylistController(
      configuration: PlaylistConfiguration(items: [source('a'), source('b')]),
    );
  }

  // The button's own AnimatedOpacity, nearest to its icon; the overlay has an outer one.
  AnimatedOpacity previousButtonOpacity(WidgetTester tester) =>
      tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.byIcon(OmniVideoPlayerThemeData().icons.skipPrevious),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );

  Widget playlistOverlay(bool reduce, OmniPlaylistController playlist) =>
      _withMotion(
        reduce,
        PlaylistNavigationOverlay(
          playlistController: playlist,
          isVisible: true,
        ),
      );

  testWidgets('with reduce motion the playlist button changes at once', (
    tester,
  ) async {
    final playlist = playlistAtFirst();
    addTearDown(playlist.dispose);
    await tester.pumpWidget(playlistOverlay(true, playlist));

    playlist.next();
    await tester.pumpWidget(playlistOverlay(true, playlist));
    await tester.pump();

    final button = previousButtonOpacity(tester);
    expect(button.duration, Duration.zero);
    expect(button.opacity, 1.0);
    expect(
      tester
          .widget<FadeTransition>(
            find.descendant(
              of: find.byWidget(button),
              matching: find.byType(FadeTransition),
            ),
          )
          .opacity
          .value,
      1.0,
    );
  });

  testWidgets('without reduce motion the playlist button keeps 200 ms', (
    tester,
  ) async {
    final playlist = playlistAtFirst();
    addTearDown(playlist.dispose);
    await tester.pumpWidget(playlistOverlay(false, playlist));

    playlist.next();
    await tester.pumpWidget(playlistOverlay(false, playlist));

    expect(
      previousButtonOpacity(tester).duration,
      const Duration(milliseconds: 200),
    );
  });

  Widget controlIcon(bool reduce, IconData icon) => _withMotion(
    reduce,
    VideoControlIconButton(icon: icon, onPressed: () {}, semanticLabel: 'Mute'),
  );

  testWidgets('with reduce motion the control icon changes at once', (
    tester,
  ) async {
    await tester.pumpWidget(controlIcon(true, Icons.volume_up));

    await tester.pumpWidget(controlIcon(true, Icons.volume_off));
    await tester.pump();

    expect(find.byIcon(Icons.volume_up), findsNothing);
    expect(
      tester.widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher)).duration,
      Duration.zero,
    );
  });

  testWidgets('without reduce motion the control icon keeps 100 ms', (
    tester,
  ) async {
    await tester.pumpWidget(controlIcon(false, Icons.volume_up));

    expect(
      tester.widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher)).duration,
      const Duration(milliseconds: 100),
    );
  });
}
