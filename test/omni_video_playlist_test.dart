import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_fullscreen.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';
import 'support/platform_channel_stubs.dart';

VideoSourceConfiguration _video(String name) =>
    VideoSourceConfiguration.network(
      videoUrl: Uri.parse('https://example.invalid/$name.mp4'),
    );

Future<OmniPlaylistController> _mount(
  WidgetTester tester,
  List<VideoSourceConfiguration> items,
) async {
  late OmniPlaylistController playlist;
  await tester.pumpWidget(
    MaterialApp(
      home: Material(
        child: Center(
          child: SizedBox(
            width: 320,
            height: 180,
            child: OmniVideoPlaylist(
              playlistConfiguration: PlaylistConfiguration(items: items),
              playerConfiguration: VideoPlayerConfiguration(
                videoSourceConfiguration: items.first,
              ),
              callbacks: const VideoPlayerCallbacks(),
              onPlaylistControllerCreated: (c) => playlist = c,
            ),
          ),
        ),
      ),
    ),
  );
  return playlist;
}

bool _innerAutoPlay(WidgetTester tester) => tester
    .widget<OmniVideoPlayer>(find.byType(OmniVideoPlayer))
    .configuration
    .videoSourceConfiguration
    .autoPlay;

/// Drains the 15 s readiness watchdog that a network source arms.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 31));
}

void main() {
  late VideoPlayerPlatform original;
  late FakeVideoPlayerPlatform platform;

  setUp(() {
    stubVolumeControllerChannel();
    original = VideoPlayerPlatform.instance;
    platform = FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = platform;
  });

  tearDown(() {
    platform.close();
    VideoPlayerPlatform.instance = original;
  });

  testWidgets('the first video keeps its autoPlay, a navigated one plays', (
    tester,
  ) async {
    final playlist = await _mount(tester, [_video('a'), _video('b')]);

    expect(_innerAutoPlay(tester), isFalse);

    playlist.next();
    await tester.pump();
    expect(_innerAutoPlay(tester), isTrue);

    await _unmount(tester);
  });

  testWidgets('moving on from fullscreen shrinks it before the video changes', (
    tester,
  ) async {
    final playlist = await _mount(tester, [
      _video('a').copyWith(autoFullScreenAtStart: true),
      _video('b'),
    ]);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(OmniVideoPlayerFullscreen), findsOneWidget);
    // Under the fullscreen route the inline player is offstage.
    Key? inlineKey() =>
        tester.widget(find.byType(OmniVideoPlayer, skipOffstage: false)).key;
    final first = inlineKey();

    playlist.next();
    await tester.pump();

    // The route waits for the shrink, and the old player stays to shrink into.
    expect(find.byType(OmniVideoPlayerFullscreen), findsOneWidget);
    expect(inlineKey(), first);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);
    expect(inlineKey(), isNot(first));

    await _unmount(tester);
  });
}
