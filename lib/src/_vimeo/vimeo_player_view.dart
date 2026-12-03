import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_vimeo/vimeo_controller.dart';
import 'package:omni_video_player/src/utils/player_web_view_controller.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Vimeo player embedded in a WebView; events (play, pause, finish, seek)
/// are driven through a [VimeoController]. [videoId] is required and must not be empty.
class VimeoPlayerView extends StatefulWidget {
  /// Creates a [VimeoPlayerView] instance.
  ///
  /// Requires a non-empty [videoId] and a [VimeoController].
  VimeoPlayerView({
    super.key,
    required this.videoId,
    required this.controller,
    required this.preferredQualities,
  }) : assert(videoId.isNotEmpty, 'videoId cannot be empty!');

  /// The Vimeo video ID to be played.
  ///
  /// Example: for `https://vimeo.com/123456789`, the `videoId` is `'123456789'`.
  final String videoId;

  final List<OmniVideoQuality> preferredQualities;

  /// The [VimeoController] that manages interaction with the embedded Vimeo player.
  ///
  /// This is required to access internal controls and state.
  final VimeoController controller;

  @override
  State<VimeoPlayerView> createState() => _VimeoPlayerViewState();

  /// HTML embedding the Vimeo iframe, with JS listeners reporting events on the `OmniPlayer` channel.
  String _buildHtmlContent() {
    return '''
    <!DOCTYPE html>
    <html>
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
        <style>
          /* Disable text selection / the iOS long-press callout (copy, look
             up, translate, transcribe/Live Text) inside the player. */
          * {
            -webkit-user-select: none;
            user-select: none;
            -webkit-touch-callout: none;
          }

          html, body {
            margin: 0;
            padding: 0;
            height: 100vh;
            width: auto;
            background-color: black;
          }

          .video-container {
            display: flex;
            align-items: center;
            justify-content: center;
            width: 100%;
            height: 100%;
          }

          iframe {
            width: 100%;
            height: 100%;
            border: none;
          }
        </style>
        <script src="https://player.vimeo.com/api/player.js"></script>
      </head>
      <body>
        <div class="video-container">
          <iframe 
            id="player"
            src="${_buildIframeUrl()}"
          ></iframe>
        </div>
        <script>
          function sendMessage(key, data) {
            try { OmniPlayer.postMessage(JSON.stringify({key: key, data: data})); } catch (e) {}
          }
          const player = new Vimeo.Player('player');
          player.ready().then(() => sendMessage('onReady'));
          player.on('play', () => sendMessage('onPlay'));
          player.on('pause', () => sendMessage('onPause'));
          player.on('ended', () => sendMessage('onFinish'));
          player.on('seeked', () => sendMessage('onSeek'));
          player.on('timeupdate', (d) => sendMessage('onTime', d.seconds));
          player.on('error', () => sendMessage('onError'));
        </script>
      </body>
    </html>
  ''';
  }

  /// Constructs the Vimeo iframe URL with player parameters.
  ///
  /// Reference: https://help.vimeo.com/hc/en-us/articles/12426260232977-About-Player-parameters
  String _buildIframeUrl() {
    return 'https://player.vimeo.com/video/$videoId?'
        'autoplay=${false}'
        '&max_quality=${preferredQualities.first.qualityString}'
        '&loop=${false}'
        '&portrait=${false}'
        '&muted=${false}'
        '&title=${false}'
        '&byline=${false}'
        '&controls=${false}'
        '&dnt=${false}';
  }
}

class _VimeoPlayerViewState extends State<VimeoPlayerView> {
  WebViewController? _webViewController;

  @override
  void initState() {
    super.initState();
    _createWebView();
  }

  Future<void> _createWebView() async {
    final controller = await createPlayerWebViewController(
      widget.controller.handleBridgeMessage,
      delegate: NavigationDelegate(
        onProgress: (progress) =>
            widget.controller.isBuffering = progress != 100,
      ),
    );
    if (!mounted) return;

    widget.controller.setWebViewController(controller);
    setState(() => _webViewController = controller);
    await controller.loadHtmlString(
      widget._buildHtmlContent(),
      baseUrl: 'https://player.vimeo.com',
    );
  }

  @override
  Widget build(BuildContext context) {
    final webViewController = _webViewController;
    if (webViewController == null) return const SizedBox.expand();

    final platform = webViewController.platform;
    // The iframe runs with controls=false: nothing in it is tappable, and an
    // interactive WebView would just swallow the Flutter gestures above it.
    // For the same reason it stays out of the screen reader.
    return ExcludeSemantics(
      child: IgnorePointer(
        // Hybrid on Android: Vimeo does not show with texture composition.
        child: platform is AndroidWebViewController
            ? WebViewWidget.fromPlatformCreationParams(
                params: AndroidWebViewWidgetCreationParams(
                  controller: platform,
                  displayWithHybridComposition: true,
                ),
              )
            : WebViewWidget(controller: webViewController),
      ),
    );
  }
}
