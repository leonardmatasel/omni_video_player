import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_error_view.dart';
import 'package:omni_video_player/src/_core/omni_video_player_initializer.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_event_handler.dart';
import 'package:omni_video_player/src/api/youtube_video_api.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'support/platform_channel_stubs.dart';

const _id = 'Cp4RRAEgpeU';

VideoPlayerConfiguration _config({
  GlobalKey<OmniVideoPlayerInitializerState>? key,
}) => VideoPlayerConfiguration(
  globalKeyInitializer: key,
  videoSourceConfiguration: VideoSourceConfiguration.youtube(
    videoUrl: Uri.parse('https://www.youtube.com/watch?v=$_id'),
  ),
);

/// `refresh()` dell'initializer contato, senza rifare l'init.
class _CountingInitializerState extends OmniVideoPlayerInitializerState {
  int refreshes = 0;

  @override
  Future<bool> refresh({
    VideoSourceConfiguration? videoSourceConfiguration,
  }) async {
    refreshes++;
    return true;
  }
}

class _CountingInitializer extends OmniVideoPlayerInitializer {
  _CountingInitializer({super.key})
    : super(
        configuration: _config(),
        callbacks: const VideoPlayerCallbacks(),
        buildPlayer: (_, _, _) => const SizedBox.shrink(),
      );

  @override
  OmniVideoPlayerInitializerState createState() => _CountingInitializerState();
}

/// Un `YoutubeExplode` per cui il video e' privato: ogni chiamata lancia.
class _UnavailableYt implements YoutubeExplode {
  final _videos = _UnavailableVideos();

  int get manifestCalls => _videos.streamsClient.calls;

  @override
  VideoClient get videos => _videos;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnavailableVideos implements VideoClient {
  @override
  final _UnavailableStreams streamsClient = _UnavailableStreams();

  @override
  Future<Video> get(dynamic videoId) async =>
      throw VideoUnavailableException.unavailable(VideoId(_id));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnavailableStreams implements StreamClient {
  int calls = 0;

  @override
  Future<StreamManifest> getManifest(
    dynamic videoId, {
    List<YoutubeApiClient>? ytClients,
    bool requireWatchPage = true,
    bool fullManifest = false,
  }) async {
    calls++;
    throw VideoUnavailableException.unavailable(VideoId(_id));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

_UnavailableYt _useUnavailableYt() {
  final original = YouTubeService.yt;
  final yt = _UnavailableYt();
  YouTubeService.yt = yt;
  addTearDown(() => YouTubeService.yt = original);
  return yt;
}

Widget _themed(Widget child, {VideoPlayerLabelTheme? labels}) => Directionality(
  textDirection: TextDirection.ltr,
  child: OmniVideoPlayerTheme(
    data: OmniVideoPlayerThemeData().copyWith(labels: labels),
    child: child,
  ),
);

void main() {
  setUpAll(
    () => VisibilityDetectorController.instance.updateInterval = Duration.zero,
  );

  group('retry', () {
    test('rilancia subito un video non disponibile', () async {
      var attempts = 0;

      await expectLater(
        retry<void>(() async {
          attempts++;
          throw VideoUnavailableException.unavailable(VideoId(_id));
        }, delay: Duration.zero),
        throwsA(isA<VideoUnavailableException>()),
      );
      expect(attempts, 1);
    });

    test('riprova gli altri errori fino a retries', () async {
      var attempts = 0;

      await expectLater(
        retry<void>(
          () async {
            attempts++;
            throw Exception('rete');
          },
          retries: 3,
          delay: Duration.zero,
        ),
        throwsException,
      );
      expect(attempts, 3);
    });
  });

  group('handleError dell\'iframe', () {
    Future<(YouTubeWebViewController, _CountingInitializerState)> setUp(
      WidgetTester tester,
      Object code,
    ) async {
      stubVolumeControllerChannel();
      _useUnavailableYt();
      final key = GlobalKey<OmniVideoPlayerInitializerState>();
      await tester.pumpWidget(_themed(_CountingInitializer(key: key)));
      await tester.pumpAndSettle();
      final controller = YouTubeWebViewController(
        duration: const Duration(seconds: 1),
        isLive: false,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: _config(),
        videoId: _id,
        globalController: null,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      );
      YouTubeWebViewEventHandler(
        controller,
        _config(key: key),
        const VideoPlayerCallbacks(),
      ).handleError(code);
      return (controller, key.currentState! as _CountingInitializerState);
    }

    testWidgets('100 segna il video non disponibile, senza refresh', (
      tester,
    ) async {
      final (controller, initializer) = await setUp(tester, 100);

      expect(controller.hasError, isTrue);
      expect(controller.isUnavailable, isTrue);
      expect(initializer.refreshes, 0);
    });

    testWidgets('150 resta un errore, il retry lo fa l\'initializer', (
      tester,
    ) async {
      final (controller, initializer) = await setUp(tester, '150');

      expect(controller.hasError, isTrue);
      expect(controller.isUnavailable, isFalse);
      expect(initializer.refreshes, 0);
    });

    testWidgets('100: isUnavailable è già vero quando hasError notifica', (
      tester,
    ) async {
      final controller = YouTubeWebViewController(
        duration: const Duration(seconds: 1),
        isLive: false,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: _config(),
        videoId: _id,
        globalController: null,
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      );
      // Il listener dell'initializer legge isUnavailable in questo momento.
      bool? unavailableWhenErrorNotified;
      controller.addListener(() {
        if (controller.hasError) {
          unavailableWhenErrorNotified ??= controller.isUnavailable;
        }
      });

      YouTubeWebViewEventHandler(
        controller,
        _config(),
        const VideoPlayerCallbacks(),
      ).handleError(100);

      expect(unavailableWhenErrorNotified, isTrue);
    });
  });

  group('OmniVideoPlayerErrorView', () {
    const labels = VideoPlayerLabelTheme();

    testWidgets('un video non disponibile ha il suo testo', (tester) async {
      await tester.pumpWidget(
        _themed(const OmniVideoPlayerErrorView(isUnavailable: true)),
      );

      expect(find.text(labels.videoUnavailableMessage), findsOneWidget);
      expect(find.text(labels.errorMessage), findsNothing);
    });

    testWidgets('gli altri errori mostrano errorMessage', (tester) async {
      await tester.pumpWidget(_themed(const OmniVideoPlayerErrorView()));

      expect(find.text(labels.errorMessage), findsOneWidget);
    });

    testWidgets('il testo si cambia con copyWith', (tester) async {
      await tester.pumpWidget(
        _themed(
          const OmniVideoPlayerErrorView(isUnavailable: true),
          labels: labels.copyWith(videoUnavailableMessage: 'x'),
        ),
      );

      expect(find.text('x'), findsOneWidget);
    });
  });

  testWidgets(
    'nel nativo un video privato va subito in errore e non si ricarica',
    (tester) async {
      stubVolumeControllerChannel();
      final yt = _useUnavailableYt();
      final key = GlobalKey<OmniVideoPlayerInitializerState>();

      await tester.pumpWidget(
        _themed(
          SizedBox(
            width: 320,
            height: 180,
            child: _CountingInitializer(key: key),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Altri giri di visibilita' a errore gia' mostrato.
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.text(const VideoPlayerLabelTheme().videoUnavailableMessage),
        findsOneWidget,
      );
      // androidVr e client di default, una volta sola: niente retry ne' WebView.
      expect(yt.manifestCalls, 2);
      expect((key.currentState! as _CountingInitializerState).refreshes, 0);
    },
  );
}
