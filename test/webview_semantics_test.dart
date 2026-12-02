import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_vimeo/vimeo_controller.dart';
import 'package:omni_video_player/src/_vimeo/vimeo_player_view.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/_webm/webm_webview_player_view.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_player_view.dart';

/// Stands in for the native WebView: a node the screen reader can reach.
class _FakeWebViewPlatform extends InAppWebViewPlatform {
  @override
  PlatformInAppWebViewWidget createPlatformInAppWebViewWidget(
    PlatformInAppWebViewWidgetCreationParams params,
  ) => _FakeWebView(params);
}

class _FakeWebView extends PlatformInAppWebViewWidget {
  _FakeWebView(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) =>
      Semantics(label: 'web page', child: const SizedBox.expand());

  @override
  T controllerFromPlatform<T>(PlatformInAppWebViewController controller) =>
      throw UnimplementedError();

  @override
  void dispose() {}
}

VideoPlayerConfiguration _config({bool useNativeControls = true}) =>
    VideoPlayerConfiguration(
      videoSourceConfiguration: VideoSourceConfiguration.youtube(
        videoUrl: Uri.parse('https://youtu.be/abc'),
        webView: YoutubeWebViewConfiguration(
          useNativeControls: useNativeControls,
        ),
      ),
    );

YouTubeWebViewController _youtube({bool useNativeControls = true}) =>
    YouTubeWebViewController(
      duration: const Duration(seconds: 10),
      isLive: false,
      size: const Size(640, 360),
      callbacks: const VideoPlayerCallbacks(),
      options: _config(useNativeControls: useNativeControls),
      videoId: 'abc',
      globalController: null,
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
    );

Future<void> _show(WidgetTester tester, Widget view) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: view)));
  // The YouTube and WebM views load their HTML from the bundle first.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

Widget _youtubeView(YouTubeWebViewController controller) =>
    YouTubeWebViewPlayerView(
      controller: controller,
      customLoader: const SizedBox(),
    );

void main() {
  setUp(() {
    InAppWebViewPlatform.instance = _FakeWebViewPlatform();
    rootBundle.clear(); // a cached load from another test never completes here
  });

  testWidgets('YouTube native keeps its WebView reachable', (tester) async {
    final handle = tester.ensureSemantics();
    final controller = _youtube();
    expect(controller.usesNativeCenterControls, isTrue);

    await _show(tester, _youtubeView(controller));

    expect(find.semantics.byLabel('web page'), findsOne);
    handle.dispose();
  });

  testWidgets('YouTube loaded with the screen reader on is not native and '
      'hides its WebView', (tester) async {
    final handle = tester.ensureSemantics();
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final controller = _youtube();
    expect(controller.usesNativeCenterControls, isFalse);

    await _show(tester, _youtubeView(controller));

    expect(find.byType(InAppWebView), findsOneWidget);
    expect(find.semantics.byLabel('web page'), findsNothing);
    handle.dispose();
  });

  testWidgets('YouTube born native hides its WebView once the reader is on', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final controller = _youtube();
    expect(controller.usesNativeCenterControls, isTrue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await _show(tester, _youtubeView(controller));

    expect(find.byType(InAppWebView), findsOneWidget);
    expect(find.semantics.byLabel('web page'), findsNothing);
    handle.dispose();
  });

  testWidgets('YouTube with our controls hides its WebView', (tester) async {
    final handle = tester.ensureSemantics();

    await _show(tester, _youtubeView(_youtube(useNativeControls: false)));

    expect(find.byType(InAppWebView), findsOneWidget);
    expect(find.semantics.byLabel('web page'), findsNothing);
    handle.dispose();
  });

  testWidgets('Vimeo hides its WebView', (tester) async {
    final handle = tester.ensureSemantics();
    final controller = VimeoController.create(
      videoId: '123',
      globalController: null,
      initialPosition: Duration.zero,
      initialVolume: null,
      duration: const Duration(seconds: 10),
      size: const Size(640, 360),
      callbacks: const VideoPlayerCallbacks(),
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      options: _config(),
    );

    await _show(
      tester,
      VimeoPlayerView(
        videoId: '123',
        controller: controller,
        preferredQualities: const [OmniVideoQuality.high720],
      ),
    );

    expect(find.byType(InAppWebView), findsOneWidget);
    expect(find.semantics.byLabel('web page'), findsNothing);
    handle.dispose();
  });

  testWidgets('WebM hides its WebView', (tester) async {
    final handle = tester.ensureSemantics();
    final controller = WebmVideoWebViewController(
      duration: const Duration(seconds: 10),
      isLive: false,
      size: const Size(640, 360),
      callbacks: const VideoPlayerCallbacks(),
      options: _config(),
      videoUrlStr: 'https://example.com/v.webm',
      globalController: null,
      globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
      isFile: false,
    );

    await _show(
      tester,
      WebmVideoWebViewPlayerView(
        controller: controller,
        customLoader: const SizedBox(),
      ),
    );

    expect(find.byType(InAppWebView), findsOneWidget);
    expect(find.semantics.byLabel('web page'), findsNothing);
    handle.dispose();
  });
}
