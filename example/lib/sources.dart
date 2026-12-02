import 'dart:io';

import 'package:omni_video_player/omni_video_player.dart';

/// How the package plays a source: what applies depends on it.
enum SourceKind {
  youtube,
  youtubeWebView,
  youtubeLive,
  vimeo,

  /// mp4 or webm from a link.
  network,
  hls,
  asset,

  /// A video chosen on the phone; its path is never saved.
  file;

  bool get isYoutube =>
      this == youtube || this == youtubeWebView || this == youtubeLive;
}

/// A video of the source catalog; [id] is stable, the saved choices use it.
class SourceSample {
  const SourceSample(this.id, this.label, this.kind, this.build);

  final String id;
  final String label;
  final SourceKind kind;
  final VideoSourceConfiguration Function() build;
}

VideoSourceConfiguration _youtube(String url, {bool webView = false}) =>
    VideoSourceConfiguration.youtube(
      videoUrl: Uri.parse(url),
      webView: YoutubeWebViewConfiguration(forceWebViewOnly: webView),
    );

final List<SourceSample> sourceSamples = [
  SourceSample(
    'youtube',
    'YouTube 16:9',
    SourceKind.youtube,
    () => _youtube('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
  ),
  SourceSample(
    'youtube-webview',
    'YouTube 16:9 · WebView',
    SourceKind.youtubeWebView,
    () =>
        _youtube('https://www.youtube.com/watch?v=dQw4w9WgXcQ', webView: true),
  ),
  SourceSample(
    'youtube-4-3-webview',
    'YouTube 4:3 · WebView',
    SourceKind.youtubeWebView,
    () =>
        _youtube('https://www.youtube.com/watch?v=jNQXAC9IVRw', webView: true),
  ),
  SourceSample(
    'youtube-short-webview',
    'YouTube Short /shorts/ · WebView',
    SourceKind.youtubeWebView,
    () => _youtube('https://www.youtube.com/shorts/kwWElKZVCBc', webView: true),
  ),
  SourceSample(
    'youtube-short-watch-webview',
    'YouTube Short watch?v= · WebView',
    SourceKind.youtubeWebView,
    () =>
        _youtube('https://www.youtube.com/watch?v=kwWElKZVCBc', webView: true),
  ),
  SourceSample(
    'youtube-live',
    'YouTube live',
    SourceKind.youtubeLive,
    () => _youtube('https://www.youtube.com/watch?v=4xDzrJKXOOY'),
  ),
  SourceSample(
    'vimeo',
    'Vimeo (426x240)',
    SourceKind.vimeo,
    () => VideoSourceConfiguration.vimeo(videoId: '1017406920'),
  ),
  SourceSample(
    'webm-2-35',
    'webm 2.35:1 (640x272)',
    SourceKind.network,
    () => VideoSourceConfiguration.network(
      videoUrl: Uri.parse(
        'https://github.com/leonardmatasel/omni_video_player/releases/download/media/sintel-trailer.webm',
      ),
    ),
  ),
  SourceSample(
    'webm-16-9',
    'webm 16:9 (640x360)',
    SourceKind.network,
    () => VideoSourceConfiguration.network(
      videoUrl: Uri.parse(
        'https://github.com/leonardmatasel/omni_video_player/releases/download/media/big-buck-bunny-trailer.webm',
      ),
    ),
  ),
  SourceSample(
    'mp4-16-9',
    'mp4 16:9 (320x176)',
    SourceKind.network,
    () => VideoSourceConfiguration.network(
      videoUrl: Uri.parse('https://www.w3schools.com/tags/mov_bbb.mp4'),
    ),
  ),
  SourceSample(
    'asset-9-16',
    'mp4 vertical 9:16 (asset 360x640)',
    SourceKind.asset,
    () => VideoSourceConfiguration.asset(
      videoDataSource: 'assets/portrait_9x16.mp4',
    ),
  ),
  SourceSample(
    'hls-4-3',
    'HLS 4:3 (400x300)',
    SourceKind.hls,
    () => VideoSourceConfiguration.network(
      videoUrl: Uri.parse(
        'https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_4x3/bipbop_4x3_variant.m3u8',
      ),
    ),
  ),
  fileSource,
];

/// Built with an example path: the chosen file replaces it in the choices.
final fileSource = SourceSample(
  'file',
  'Phone file',
  SourceKind.file,
  () => VideoSourceConfiguration.file(videoFile: File('path/to/video.mp4')),
);
