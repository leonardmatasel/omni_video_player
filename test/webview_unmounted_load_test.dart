import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/_webm/webm_webview_player_view.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_player_view.dart';

const _assets = 'flutter/assets';

/// Tiene il bundle in attesa finche' `release` non completa.
void _holdBundle(Completer<void> release) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler(_assets, (message) async {
        await release.future;
        return ByteData.sublistView(
          Uint8List.fromList(utf8.encode('<source src="<<videoUrl>>">')),
        );
      });
}

WebmVideoWebViewController _webm() => WebmVideoWebViewController(
  duration: const Duration(seconds: 10),
  isLive: false,
  size: const Size(640, 360),
  callbacks: const VideoPlayerCallbacks(),
  options: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.network(
      videoUrl: Uri.parse('https://example.com/v.webm'),
    ),
  ),
  videoUrlStr: 'https://example.com/v.webm',
  globalController: null,
  globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
  isFile: false,
);

YouTubeWebViewController _youtube() => YouTubeWebViewController(
  duration: const Duration(seconds: 10),
  isLive: false,
  size: const Size(640, 360),
  callbacks: const VideoPlayerCallbacks(),
  options: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.youtube(
      videoUrl: Uri.parse('https://youtu.be/abc'),
    ),
  ),
  videoId: 'abc',
  globalController: null,
  globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
);

/// Smonta la vista, poi fa rispondere il bundle: nessuna eccezione attesa.
Future<void> _unmountBeforeBundle(WidgetTester tester, Widget view) async {
  final release = Completer<void>();
  _holdBundle(release);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(_assets, null),
  );

  await tester.pumpWidget(MaterialApp(home: Scaffold(body: view)));
  await tester.pumpWidget(const SizedBox());

  release.complete();
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

void main() {
  setUp(() => rootBundle.clear());

  testWidgets('WebM smontata prima del template non fa setState', (
    tester,
  ) async {
    await _unmountBeforeBundle(
      tester,
      WebmVideoWebViewPlayerView(
        controller: _webm(),
        customLoader: const SizedBox(),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('YouTube smontata prima del template non fa setState', (
    tester,
  ) async {
    await _unmountBeforeBundle(
      tester,
      YouTubeWebViewPlayerView(
        controller: _youtube(),
        customLoader: const SizedBox(),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
