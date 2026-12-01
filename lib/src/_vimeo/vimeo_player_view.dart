import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_vimeo/vimeo_controller.dart';

/// A Vimeo video player widget using [InAppWebView] for embedding the Vimeo iframe player.
///
/// This widget renders a fullscreen Vimeo video using a WebView with support for
/// playback events such as play, pause, finish, and seek. It also allows you to hook
/// into WebView lifecycle events.
///
/// The video is controlled via a [VimeoController], which wraps the internal
/// WebView controller to provide video-related functionality.
///
/// ---
///
/// ### Example usage:
/// ```dart
/// VimeoVideoPlayer(
///   videoId: '123456789',
///   controller: myVimeoController,
///   onReady: () => print('Vimeo is ready!'),
///   onPlay: () => print('Playing...'),
/// )
/// ```
///
/// > **Note:** [videoId] is required and must not be empty.
class VimeoPlayerView extends StatelessWidget {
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
  Widget build(BuildContext context) {
    // NOTE: Known hot-reload issue with WebView ID reuse:
    // https://github.com/pichillilorenzo/flutter_inappwebview/issues/2504
    return AnimatedBuilder(
      animation: controller,
      // The iframe runs with controls=false: nothing in it is tappable, and an
      // interactive WebView would just swallow the Flutter gestures above it.
      // For the same reason it stays out of the screen reader.
      builder: (BuildContext context, Widget? child) => ExcludeSemantics(
        child: IgnorePointer(
          child: InAppWebView(
            initialSettings: InAppWebViewSettings(
              mediaPlaybackRequiresUserGesture: false,
              allowsInlineMediaPlayback: true,
              useHybridComposition: true,
              // Disable text selection / the iOS text-interaction callout at the
              // WebView level (covers the cross-origin iframe too).
              isTextInteractionEnabled: false,
            ),
            initialData: InAppWebViewInitialData(
              data: _buildHtmlContent(),
              baseUrl: WebUri("https://player.vimeo.com"),
            ),
            onConsoleMessage: (controller, consoleMessage) {
              final message = consoleMessage.message;
              debugPrint('Vimeo event: $message');
              if (message.startsWith('vimeo:')) {
                _manageVimeoPlayerEvent(message.split("vimeo:")[1].trim());
              }
            },
            onWebViewCreated: (controller) {
              this.controller.setWebViewController(controller);
            },
            onProgressChanged: (controller, progress) =>
                this.controller.isBuffering = progress != 100,
          ),
        ),
      ),
    );
  }

  /// Generates the HTML content embedding the Vimeo iframe player.
  ///
  /// This HTML defines styling and JavaScript event listeners to communicate
  /// player events back to the Flutter side via console logs.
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
          const player = new Vimeo.Player('player');
          player.ready().then(() => console.log('vimeo:onReady'));
          player.on('play', () => console.log('vimeo:onPlay'));
          player.on('pause', () => console.log('vimeo:onPause'));
          player.on('ended', () => console.log('vimeo:onFinish'));
          player.on('seeked', () => console.log('vimeo:onSeek'));
          player.on('timeupdate', (d) => console.log('vimeo:onTime:' + d.seconds));
          player.on('error', () => console.log('vimeo:onError'));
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

  /// Handles playback-related events received from the embedded Vimeo player.
  void _manageVimeoPlayerEvent(String event) {
    // Real playback position from the `timeupdate` event (A2): drives the
    // position instead of a wall-clock estimate.
    if (event.startsWith('onTime:')) {
      final seconds = double.tryParse(event.substring('onTime:'.length));
      if (seconds != null) controller.updatePositionFromPlayer(seconds);
      return;
    }
    switch (event) {
      case 'onReady':
        // Setting isReady=true drains the action queue, which executes any
        // mute/play calls that were made before the WebView was ready
        // (e.g. from autoMuteOnStart + autoPlay via _handleVisibilityChanged).
        controller.isReady = true;
        break;
      case 'onPlay':
        controller.isPlaying = true;
        controller.startPositionTimer();
        break;
      case 'onPause':
        controller.isPlaying = false;
        controller.stopPositionTimer();
        break;
      case 'onFinish':
        controller.isPlaying = false;
        controller.isSeeking = false;
        // Snap to the exact end so isFinished is reliably true even though
        // timeupdate anchors position to ~duration-ε.
        controller.currentPosition = controller.duration;
        controller.stopPositionTimer();
        break;
      case 'onSeek':
        controller.isSeeking = false;
        if (controller.wasPlayingBeforeSeek && !controller.isFinished) {
          controller.isPlaying = true;
          controller.play();
        }
        break;
      case 'onError':
        controller.options.globalKeyInitializer.currentState?.refresh();
        controller.hasError = true;
        break;
    }
  }
}
