import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/_webm/webm_webview_player_view.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'package:omni_video_player/src/utils/player_web_view_controller.dart';

import 'support/fake_webview_platform.dart';

late FakeWebViewPlatform _platform;

WebmVideoWebViewController _webm({
  String url = 'https://example.com/v.webm',
  bool isFile = false,
  void Function(Duration)? onSeekEnd,
}) => WebmVideoWebViewController(
  duration: const Duration(seconds: 1),
  isLive: false,
  size: const Size(1280, 720),
  callbacks: VideoPlayerCallbacks(onSeekEnd: onSeekEnd),
  options: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.network(
      videoUrl: Uri.parse('https://example.com/v.webm'),
    ),
  ),
  videoUrlStr: url,
  globalController: null,
  globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
  isFile: isFile,
);

/// Shows the view and waits until the page has been loaded, or has failed.
Future<void> _show(WidgetTester tester, WebmVideoWebViewController c) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: WebmVideoWebViewPlayerView(
          controller: c,
          customLoader: const SizedBox(),
        ),
      ),
    ),
  );
  await _until(
    tester,
    () =>
        c.hasError ||
        _platform.controllers.isNotEmpty &&
            (_platform.controller.html ?? _platform.controller.file) != null,
  );
}

/// Bundle and disk are real IO: their callbacks land only on a pump.
Future<void> _until(WidgetTester tester, bool Function() done) async {
  while (!done()) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
}

void _post(String message) =>
    _platform.controller.postMessage('OmniPlayer', message);

void main() {
  setUp(() {
    WebViewPlatform.instance = _platform = FakeWebViewPlatform();
    rootBundle.clear(); // a cached load from another test never completes here
  });

  testWidgets('dispose unloads the page, so its audio stops', (tester) async {
    final webm = _webm();
    await _show(tester, webm);

    await webm.dispose();

    expect(_platform.controller.html, blankPlayerPage);
  });

  group('page messages', () {
    testWidgets('PlaybackProgress sets position and duration', (tester) async {
      final webm = _webm();
      await _show(tester, webm);

      _post(
        '{"key":"PlaybackProgress","data":{"currentTime":3,"duration":60}}',
      );

      expect(webm.currentPosition, const Duration(seconds: 3));
      expect(webm.duration, const Duration(seconds: 60));
    });

    testWidgets('Ready brings the real video size', (tester) async {
      final webm = _webm();
      await _show(tester, webm);

      _post('{"key":"Ready","data":{"duration":60,"width":640,"height":360}}');
      await tester.pump();

      expect(webm.size, const Size(640, 360));
    });

    testWidgets('Seeked ends the seek', (tester) async {
      Duration? seekEnd;
      final webm = _webm(onSeekEnd: (p) => seekEnd = p);
      await _show(tester, webm);
      webm.isSeeking = true;

      _post('{"key":"Seeked"}');

      expect(seekEnd, Duration.zero);
    });
  });

  testWidgets('a network video loads as a string, without a base', (
    tester,
  ) async {
    await _show(tester, _webm());

    expect(_platform.controller.html, contains('https://example.com/v.webm'));
    expect(_platform.controller.baseUrl, isNull);
  });

  group('file video', () {
    late Directory videoDir;
    Link? link;

    setUp(() => videoDir = Directory.systemTemp.createTempSync('webm'));

    tearDown(() {
      link?.deleteSync();
      link = null;
      videoDir.deleteSync(recursive: true);
    });

    File video() => File('${videoDir.path}/v.webm')..createSync();

    testWidgets('loads an HTML file from the system temp, '
        'deleted with the view', (tester) async {
      final webm = _webm(url: video().path, isFile: true);
      await _show(tester, webm);

      final file = File(_platform.controller.file!);
      expect(file.parent.path, Directory.systemTemp.resolveSymbolicLinksSync());
      final html = await tester.runAsync(file.readAsString);
      final resolvedVideo = File(webm.videoUrlStr).resolveSymbolicLinksSync();
      expect(html, contains(Uri.file(resolvedVideo).toString()));

      await tester.pumpWidget(const SizedBox());
      await _until(tester, () => !file.existsSync());
    });

    testWidgets('reached through a link outside the system temp loads', (
      tester,
    ) async {
      video();
      final l = link = Link('.dart_tool/webm_link_test')
        ..createSync(videoDir.path);
      final webm = _webm(url: '${l.absolute.path}/v.webm', isFile: true);
      await _show(tester, webm);

      expect(_platform.controller.file, endsWith('.html'));
      expect(webm.hasError, isFalse);
    });
  });

  group('commonReadAccessDir', () {
    test('HTML and video in the app container share it', () {
      expect(
        commonReadAccessDir(
          '/var/mobile/App/tmp/a.html',
          '/var/mobile/App/tmp/x/v.webm',
        ),
        '/var/mobile/App/tmp',
      );
    });

    test('nothing in common but the root', () {
      expect(commonReadAccessDir('/private/a.html', '/var/b.webm'), '/');
    });
  });
}
