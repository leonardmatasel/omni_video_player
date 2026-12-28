import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_fullscreen.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_player_controls_overlay.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_player_viewport.dart';
import 'package:omni_video_player/src/_others/generic_playback_controller.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'support/fake_video_player_platform.dart';
import 'support/platform_channel_stubs.dart';

// Stands in for the YouTube and Vimeo WebView controllers too: same
// switchFullScreenMode shape.
class _StillController extends WebmVideoWebViewController {
  _StillController()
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
}

final _config = VideoPlayerConfiguration(
  videoSourceConfiguration: VideoSourceConfiguration.network(
    videoUrl: Uri.parse('https://example.com/v.webm'),
  ),
  playerUIVisibilityOptions: const PlayerUIVisibilityOptions(
    showScrubbingThumbnailPreview: false,
  ),
);

class _Probe extends StatelessWidget {
  const _Probe({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

final _toggles = <bool>[];
final _routeObserver = RouteObserver<PageRoute<dynamic>>();

// The page under the player: gets didPopNext when the fullscreen above it goes.
class _Aware extends StatefulWidget {
  const _Aware({required this.child, required this.onPopNext});
  final Widget child;
  final VoidCallback onPopNext;
  @override
  State<_Aware> createState() => _AwareState();
}

class _AwareState extends State<_Aware> with RouteAware {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeObserver.unsubscribe(this);
    _routeObserver.subscribe(this, ModalRoute.of(context)! as PageRoute);
  }

  @override
  void dispose() {
    _routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() => widget.onPopNext();

  @override
  Widget build(BuildContext context) => widget.child;
}

Widget _fullscreenPage(_StillController controller) => OmniVideoPlayerTheme(
  data: OmniVideoPlayerThemeData(),
  child: OmniVideoPlayerFullscreen(
    controller: controller,
    configuration: _config,
    callbacks: VideoPlayerCallbacks(onFullScreenToggled: _toggles.add),
  ),
);

/// Mounts the inline player (controls overlay over the viewport), opens
/// fullscreen and returns the inline context plus a way to rebuild the host.
Future<(BuildContext, StateSetter)> _openFullscreen(
  WidgetTester tester,
  _StillController controller, {
  void Function(bool)? onToggle,
  VoidCallback? onPopNext,
  bool fromPlayer = false,
}) async {
  final playerKey = GlobalKey();
  controller.sharedPlayerNotifier.value = _Probe(key: playerKey);
  late BuildContext playerContext;
  late StateSetter rebuildHost;
  await tester.pumpWidget(
    MaterialApp(
      navigatorObservers: [_routeObserver],
      home: _Aware(
        onPopNext: onPopNext ?? () {},
        child: StatefulBuilder(
          builder: (ctx, setState) {
            playerContext = ctx;
            rebuildHost = setState;
            return OmniVideoPlayerTheme(
              data: OmniVideoPlayerThemeData(),
              child: Material(
                child: Center(
                  child: SizedBox(
                    width: 320,
                    height: 180,
                    child: OmniVideoPlayerControlsOverlay(
                      controller: controller,
                      configuration: _config,
                      callbacks: VideoPlayerCallbacks(
                        onFullScreenToggled: _toggles.add,
                      ),
                      // Without a theme here, a page remounted by the player's
                      // move goes unnoticed.
                      child: IconTheme(
                        data: const IconThemeData(),
                        child: OmniVideoPlayerViewport(
                          controller: controller,
                          isFullScreenDisplay: false,
                          aspectRatio: 16 / 9,
                          videoFit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
  controller.switchFullScreenMode(
    fromPlayer ? playerKey.currentContext! : playerContext,
    pageBuilder: (_) => _fullscreenPage(controller),
    onToggle: onToggle,
  );
  await tester.pump();
  final page = tester.state(find.byType(OmniVideoPlayerFullscreen));
  await tester.pumpAndSettle();
  expect(tester.state(find.byType(OmniVideoPlayerFullscreen)), page);
  return (playerContext, rebuildHost);
}

Future<void> _swipeDown(WidgetTester tester, Offset at) async {
  final gesture = await tester.startGesture(at);
  for (var i = 0; i < 5; i++) {
    await gesture.moveBy(const Offset(0, 30));
  }
  await gesture.up();
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    stubVolumeControllerChannel();
    _toggles.clear();
  });

  testWidgets('system back out of fullscreen puts the player back inline', (
    tester,
  ) async {
    final controller = _StillController();
    await _openFullscreen(tester, controller);

    // Android back: WidgetsApp.didPopRoute -> Navigator.maybePop.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);
    expect(find.byType(_Probe), findsOneWidget, reason: 'inline is blank');
    expect(controller.isFullScreen, isFalse);
  });

  testWidgets('opening from the shared player mounts the page once', (
    tester,
  ) async {
    await _openFullscreen(tester, _StillController(), fromPlayer: true);
  });

  testWidgets('button exit reports onToggle(false) once, after the pop', (
    tester,
  ) async {
    final controller = _StillController();
    final (playerContext, _) = await _openFullscreen(
      tester,
      controller,
      onToggle: _toggles.add,
    );
    expect(_toggles, [true]);

    controller.switchFullScreenMode(
      playerContext,
      pageBuilder: null,
      onToggle: _toggles.add,
    );
    expect(controller.isFullScreen, isTrue);
    expect(_toggles, [true]);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);
    expect(controller.isFullScreen, isFalse);
    expect(_toggles, [true, false]);
  });

  testWidgets('system back resets the generic controller (control)', (
    tester,
  ) async {
    final platform = FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = platform;
    addTearDown(platform.close);
    final controller = (await tester.runAsync(
      () => GenericPlaybackController.create(
        videoUrl: Uri.parse('https://example.com/v.mp4'),
        dataSource: null,
        file: null,
        initialPlaybackSpeed: null,
        callbacks: const VideoPlayerCallbacks(),
        type: VideoSourceType.network,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      ),
    ))!;
    addTearDown(controller.dispose);
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) {
            context = ctx;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    controller.switchFullScreenMode(
      context,
      pageBuilder: (_) => const SizedBox.expand(),
    );
    await tester.pumpAndSettle();
    expect(controller.isFullScreen, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(controller.isFullScreen, isFalse);
  });

  testWidgets('a vertical swipe inline after fullscreen does nothing', (
    tester,
  ) async {
    final controller = _StillController();
    final (playerContext, rebuildHost) = await _openFullscreen(
      tester,
      controller,
    );

    // Any rebuild of the inline overlay while fullscreen is open, e.g. the
    // view's setState when the video finishes there.
    rebuildHost(() {});
    await tester.pump();

    controller.switchFullScreenMode(playerContext, pageBuilder: null);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(controller.isFullScreen, isFalse);
    _toggles.clear();

    await _swipeDown(tester, tester.getCenter(find.byType(_Probe)));

    expect(_toggles, isEmpty);
    expect(controller.isFullScreen, isFalse);
  });

  testWidgets('a vertical swipe in fullscreen exits', (tester) async {
    final controller = _StillController();
    await _openFullscreen(tester, controller);

    await _swipeDown(tester, tester.getCenter(find.byType(_Probe)));

    expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);
  });

  testWidgets(
    'system back out of fullscreen gives the page below didPopNext once',
    (tester) async {
      final controller = _StillController();
      var popNext = 0;
      await _openFullscreen(tester, controller, onPopNext: () => popNext++);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);
      expect(popNext, 1);
    },
  );

  testWidgets('a vertical swipe out gives the page below didPopNext once', (
    tester,
  ) async {
    final controller = _StillController();
    var popNext = 0;
    await _openFullscreen(tester, controller, onPopNext: () => popNext++);

    await _swipeDown(tester, tester.getCenter(find.byType(_Probe)));

    expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);
    expect(popNext, 1);
  });

  testWidgets('button exit gives the page below didPopNext once', (
    tester,
  ) async {
    final controller = _StillController();
    var popNext = 0;
    final (playerContext, _) = await _openFullscreen(
      tester,
      controller,
      onPopNext: () => popNext++,
    );

    controller.switchFullScreenMode(playerContext, pageBuilder: null);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);
    expect(popNext, 1);
  });

  testWidgets('a route pushed while fullscreen shrinks stays up', (
    tester,
  ) async {
    final controller = _StillController();
    final (playerContext, _) = await _openFullscreen(tester, controller);

    // Back starts the shrink; the route is no longer current when it ends.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 100));
    Navigator.of(playerContext)
        .push(MaterialPageRoute<void>(builder: (_) => const Text('sopra')));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.byType(OmniVideoPlayerFullscreen), findsNothing);
    expect(find.text('sopra'), findsOneWidget);
  });
}
