import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_player_view.dart';
import 'package:webview_flutter/webview_flutter.dart' show WebViewController;
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'package:omni_video_player/src/utils/player_web_view_controller.dart';

import 'support/fake_webview_platform.dart';

late FakeWebViewPlatform _platform;

YouTubeWebViewController _youtube({
  bool useNativeControls = true,
  void Function(Uri)? onExternalLink,
  bool isLive = false,
}) => YouTubeWebViewController(
  duration: const Duration(seconds: 10),
  isLive: isLive,
  size: const Size(640, 360),
  callbacks: const VideoPlayerCallbacks(),
  options: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.youtube(
      videoUrl: Uri.parse('https://youtu.be/abc'),
      webView: YoutubeWebViewConfiguration(
        useNativeControls: useNativeControls,
        onExternalLink: onExternalLink,
      ),
    ),
  ),
  videoId: 'abc',
  globalController: null,
  globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
);

Future<void> _show(WidgetTester tester, YouTubeWebViewController c) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: YouTubeWebViewPlayerView(
          controller: c,
          customLoader: const SizedBox(),
        ),
      ),
    ),
  );
  // The HTML comes from the bundle, then the WebView is set up.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

void _post(String message) =>
    _platform.controller.postMessage('OmniPlayer', message);

void main() {
  setUp(() {
    WebViewPlatform.instance = _platform = FakeWebViewPlatform();
    rootBundle.clear(); // a cached load from another test never completes here
  });

  testWidgets('dispose unloads the page, so its audio stops', (tester) async {
    final c = _youtube();
    await _show(tester, c);

    await c.dispose();

    expect(_platform.controller.html, blankPlayerPage);
  });

  group('page messages', () {
    testWidgets('StateChange 1 plays', (tester) async {
      final youtube = _youtube()..duration = const Duration(seconds: 10);
      await _show(tester, youtube);

      _post('{"key":"StateChange","data":1}');

      expect(youtube.isPlaying, isTrue);
    });

    testWidgets('PlayerError 100 marks the video unavailable', (tester) async {
      final youtube = _youtube();
      await _show(tester, youtube);

      _post('{"key":"PlayerError","data":100}');

      expect(youtube.isUnavailable, isTrue);
    });

    testWidgets('PlaybackProgress moves the position', (tester) async {
      final youtube = _youtube()..duration = const Duration(seconds: 10);
      await _show(tester, youtube);

      _post(
        '{"key":"PlaybackProgress",'
        '"data":"{\\"currentTime\\":3,\\"loadedFraction\\":0.5}"}',
      );

      expect(youtube.currentPosition, const Duration(seconds: 3));
    });
  });

  testWidgets('page loading drives buffering and ready', (tester) async {
    final youtube = _youtube()..isReady = true;
    await _show(tester, youtube);
    final delegate = _platform.controller.delegate!;

    delegate.onProgress!(50);
    delegate.onPageFinished!('https://youtube-nocookie.com');

    expect(youtube.isBuffering, isTrue);
    expect(youtube.isReady, isFalse);
  });

  group('a live stream', () {
    late YouTubeWebViewController live;

    setUp(() {
      live = _youtube(isLive: true)..setWebViewController(WebViewController());
    });
    tearDown(() => live.dispose());

    test('seeks where asked', () async {
      await live.seekTo(const Duration(seconds: 4));

      expect(_platform.controller.scripts, ['seekTo(4, true);']);
    });

    test('ignores the initial position', () async {
      await live.seekTo(Duration.zero, skipHasPlaybackStarted: true);

      expect(_platform.controller.scripts, isEmpty);
    });
  });

  group('results', () {
    late YouTubeWebViewController youtube;

    setUp(() {
      youtube = _youtube()..setWebViewController(WebViewController());
    });
    tearDown(() => youtube.dispose());

    test('a quoted string, as Android sends it, is decoded', () async {
      _platform.result = (_) => '"12.3"';

      expect(double.tryParse(await youtube.runWithResult('getDuration')), 12.3);
    });

    test('an evaluation that throws gives no result', () async {
      _platform.result = (_) => throw ArgumentError('null result');

      expect(await youtube.runWithResult('getDuration'), '');
    });
  });

  group('navigation', () {
    final links = <Uri>[];
    setUp(links.clear);

    Future<NavigationDecision> navigate(WidgetTester tester, String url) async {
      await _show(tester, _youtube(onExternalLink: links.add));
      return await _platform.controller.delegate!.onNavigationRequest!(
        NavigationRequest(url: url, isMainFrame: true),
      );
    }

    testWidgets('a main frame leaving YouTube embed goes to onExternalLink', (
      tester,
    ) async {
      final url = 'https://www.youtube.com/watch?v=x';

      expect(await navigate(tester, url), NavigationDecision.prevent);
      expect(links, [Uri.parse(url)]);
    });

    testWidgets('the embed host loads', (tester) async {
      expect(
        await navigate(tester, 'https://youtube-nocookie.com/embed/abc'),
        NavigationDecision.navigate,
      );
      expect(links, isEmpty);
    });

    testWidgets('an unreadable URL loads', (tester) async {
      expect(await navigate(tester, '::'), NavigationDecision.navigate);
    });
  });

  testWidgets('the page loads from the youtube-nocookie origin', (
    tester,
  ) async {
    final youtube = _youtube();
    await _show(tester, youtube);

    expect(_platform.controller.baseUrl, 'https://youtube-nocookie.com');
    expect(_platform.controller.html, contains(youtube.playerId));
  });

  testWidgets('native mode hands the WebView the taps', (tester) async {
    await _show(tester, _youtube());

    final recognizers = _platform.widgets.last.gestureRecognizers;
    expect(recognizers.single.constructor(), isA<TapGestureRecognizer>());
  });

  testWidgets('custom mode keeps every touch in Flutter', (tester) async {
    await _show(tester, _youtube(useNativeControls: false));

    expect(_platform.widgets.last.gestureRecognizers, isEmpty);
  });

  test('the page talks only through the OmniPlayer channel', () {
    final html = File('assets/youtube_player.html').readAsStringSync();

    expect(html, isNot(contains('flutter_inappwebview')));
    expect(html, isNot(contains('window.parent')));
  });
}
