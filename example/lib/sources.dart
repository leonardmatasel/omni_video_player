import 'package:omni_video_player/omni_video_player.dart';

/// A video of the source catalog; [id] is stable, the saved choices use it.
class SourceSample {
  const SourceSample(this.id, this.label, this.build);

  final String id;
  final String label;
  final VideoSourceConfiguration Function() build;
}

const _forceWebView = YoutubeWebViewConfiguration(forceWebViewOnly: true);

VideoSourceConfiguration _youtube(String url, {bool webView = false}) =>
    VideoSourceConfiguration.youtube(
      videoUrl: Uri.parse(url),
      webView: webView ? _forceWebView : const YoutubeWebViewConfiguration(),
    );

final List<SourceSample> sourceSamples = [
  SourceSample(
    'youtube',
    'YouTube 16:9',
    () => _youtube('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
  ),
  SourceSample(
    'youtube-webview',
    'YouTube 16:9 · WebView',
    () =>
        _youtube('https://www.youtube.com/watch?v=dQw4w9WgXcQ', webView: true),
  ),
  SourceSample(
    'youtube-4-3-webview',
    'YouTube 4:3 · WebView',
    () =>
        _youtube('https://www.youtube.com/watch?v=jNQXAC9IVRw', webView: true),
  ),
  SourceSample(
    'youtube-short-webview',
    'YouTube Short /shorts/ · WebView',
    () => _youtube('https://www.youtube.com/shorts/kwWElKZVCBc', webView: true),
  ),
  SourceSample(
    'youtube-short-watch-webview',
    'YouTube Short watch?v= · WebView',
    () =>
        _youtube('https://www.youtube.com/watch?v=kwWElKZVCBc', webView: true),
  ),
  SourceSample(
    'youtube-live',
    'YouTube live',
    () => _youtube('https://www.youtube.com/watch?v=4xDzrJKXOOY'),
  ),
  SourceSample(
    'vimeo',
    'Vimeo (426x240)',
    () => VideoSourceConfiguration.vimeo(videoId: '1017406920'),
  ),
  SourceSample(
    'webm-2-35',
    'webm 2.35:1 (640x272)',
    () => VideoSourceConfiguration.network(
      videoUrl: Uri.parse('https://media.w3.org/2010/05/sintel/trailer.webm'),
    ),
  ),
  SourceSample(
    'webm-16-9',
    'webm 16:9 (640x360)',
    () => VideoSourceConfiguration.network(
      videoUrl: Uri.parse(
        'https://wiki.yoctoproject.org/wiki/images/a/a6/Big-buck-bunny_trailer.webm',
      ),
    ),
  ),
  SourceSample(
    'mp4-16-9',
    'mp4 16:9 (320x176)',
    () => VideoSourceConfiguration.network(
      videoUrl: Uri.parse('https://www.w3schools.com/tags/mov_bbb.mp4'),
    ),
  ),
  SourceSample(
    'asset-9-16',
    'mp4 vertical 9:16 (asset 360x640)',
    () => VideoSourceConfiguration.asset(
      videoDataSource: 'assets/portrait_9x16.mp4',
    ),
  ),
  SourceSample(
    'hls-4-3',
    'HLS 4:3 (400x300)',
    () => VideoSourceConfiguration.network(
      videoUrl: Uri.parse(
        'https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_4x3/bipbop_4x3_variant.m3u8',
      ),
    ),
  ),
];
