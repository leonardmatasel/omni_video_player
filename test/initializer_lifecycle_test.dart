import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_initializer.dart';
import 'package:omni_video_player/src/_core/omni_video_player_fullscreen.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';
import 'support/platform_channel_stubs.dart';

Widget _app({
  required GlobalKey<OmniVideoPlayerInitializerState> key,
  bool autoFullScreenAtStart = false,
}) {
  return MaterialApp(
    home: OmniVideoPlayerTheme(
      data: OmniVideoPlayerThemeData(),
      child: Material(
        child: OmniVideoPlayerInitializer(
          key: key,
          configuration: VideoPlayerConfiguration(
            videoSourceConfiguration: VideoSourceConfiguration.network(
              videoUrl: Uri.parse('https://example.invalid/v.mp4'),
            ).copyWith(autoFullScreenAtStart: autoFullScreenAtStart),
          ),
          callbacks: const VideoPlayerCallbacks(),
          buildPlayer: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    ),
  );
}

/// Drains the 15 s readiness watchdog that a network source arms.
Future<void> _drainWatchdog(WidgetTester tester) async {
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

  testWidgets('unmounting during initialize disposes the controller it made', (
    tester,
  ) async {
    final key = GlobalKey<OmniVideoPlayerInitializerState>();
    platform.holdInitialized = true;
    await tester.pumpWidget(_app(key: key));
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    platform.releaseInitialized();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    expect(platform.calls, contains('dispose'));
  });

  testWidgets('refresh does not reopen fullscreen after it was closed once', (
    tester,
  ) async {
    final key = GlobalKey<OmniVideoPlayerInitializerState>();
    await tester.pumpWidget(_app(key: key, autoFullScreenAtStart: true));
    await tester.pump();
    expect(find.byType(OmniVideoPlayerFullscreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);

    unawaited(key.currentState!.refresh());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);
    await _drainWatchdog(tester);
  });

  testWidgets('refresh that outlives its widget does not call setState', (
    tester,
  ) async {
    final key = GlobalKey<OmniVideoPlayerInitializerState>();
    await tester.pumpWidget(_app(key: key));
    await tester.pump();

    final refresh = key.currentState!.refresh();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(await refresh, isFalse);
    await _drainWatchdog(tester);
  });
}
