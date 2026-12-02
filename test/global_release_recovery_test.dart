import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_error_view.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';
import 'support/platform_channel_stubs.dart';

Widget _player(VideoPlayerCallbacks callbacks) => MaterialApp(
  home: Scaffold(
    body: OmniVideoPlayerTheme(
      data: OmniVideoPlayerThemeData(),
      child: OmniVideoPlayer(
        configuration: VideoPlayerConfiguration(
          videoSourceConfiguration: VideoSourceConfiguration.network(
            videoUrl: Uri.parse('https://example.invalid/clip.mp4'),
          ),
        ),
        callbacks: callbacks,
      ),
    ),
  ),
);

/// Copre il ritardo di refresh e l'intervallo del VisibilityDetector; il giro
/// reale serve al dispose di video_player, che il tempo finto non chiude.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(seconds: 1));
  }
}

Future<void> _drain(WidgetTester tester) async {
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

  testWidgets('un player in pausa torna pronto dopo tre releaseAllResources', (
    tester,
  ) async {
    OmniPlaybackController? controller;
    await tester.pumpWidget(
      _player(VideoPlayerCallbacks(onControllerCreated: (c) => controller = c)),
    );
    await _settle(tester);
    expect(controller!.isReady, isTrue);

    for (var i = 0; i < 3; i++) {
      final released = controller!;
      var done = false;
      unawaited(
        GlobalPlaybackController().releaseAllResources().then(
          (_) => done = true,
        ),
      );
      await _settle(tester);

      expect(done, isTrue, reason: 'rilascio ${i + 1}');

      expect(controller, isNot(same(released)), reason: 'rilascio ${i + 1}');
      expect(controller!.isReady, isTrue, reason: 'rilascio ${i + 1}');
      expect(find.byType(OmniVideoPlayerErrorView), findsNothing);
    }

    await _drain(tester);
  });

  testWidgets(
    'un init che fallisce sempre si ferma dopo _maxRetries tentativi',
    (tester) async {
      platform.failInit = true;
      await tester.pumpWidget(_player(const VideoPlayerCallbacks()));
      for (var i = 0; i < 4; i++) {
        await _settle(tester);
      }
      final creates = platform.calls.where((c) => c == 'create').length;
      for (var i = 0; i < 4; i++) {
        await _settle(tester);
      }

      // I tentativi si fermano: l'errore resta e non nasce altro player.
      expect(platform.calls.where((c) => c == 'create'), hasLength(creates));
      expect(find.byType(OmniVideoPlayerErrorView), findsOneWidget);

      await _drain(tester);
    },
  );
}
