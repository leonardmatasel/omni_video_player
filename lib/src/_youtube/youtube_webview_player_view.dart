import 'dart:convert';

import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

import 'youtube_webview_controller.dart';
import '../utils/player_web_view_controller.dart';
import '../../omni_video_player/models/youtube_web_view_configuration.dart';

/// Player parameters JSON. The interface language follows the device; subtitles
/// are left to YouTube so they follow the user's own caption choice.
String buildYoutubePlayerVars() {
  final language =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  return jsonEncode({
    'autoplay': 0,
    'mute': 1,
    'cc_load_policy': 0,
    'controls': 0,
    'enablejsapi': 1,
    'fs': 0,
    'hl': language,
    'iv_load_policy': 3,
    // Must match the WebView baseUrl origin (no 'www') for the IFrame API handshake.
    'origin': 'https://youtube-nocookie.com',
    'playsinline': 1,
    'rel': 0,
  });
}

class YouTubeWebViewPlayerView extends StatefulWidget {
  final YouTubeWebViewController controller;
  final Widget customLoader;

  const YouTubeWebViewPlayerView({
    super.key,
    required this.controller,
    required this.customLoader,
  });

  @override
  State<YouTubeWebViewPlayerView> createState() =>
      _YouTubeWebViewPlayerViewState();
}

class _YouTubeWebViewPlayerViewState extends State<YouTubeWebViewPlayerView> {
  WebViewController? _webViewController;

  YoutubeWebViewConfiguration get _webViewConfig =>
      widget.controller.options.videoSourceConfiguration.youtubeWebView;

  /// Whether [uri] is a load the embed legitimately performs, given whether it
  /// targets the main frame. Anything else is treated as a link that navigates
  /// away from the player and is blocked.
  bool _isAllowedNavigation(Uri? uri, {required bool isMainFrame}) {
    if (uri == null) return true;
    final scheme = uri.scheme;
    // Initial / in-memory loads.
    if (scheme.isEmpty ||
        scheme == 'data' ||
        scheme == 'about' ||
        scheme == 'blob') {
      return true;
    }
    final host = uri.host;
    bool hostIs(String h) => host == h || host.endsWith('.$h');

    // The main frame is our static embed page; it must only ever be our
    // youtube-nocookie host. Any other main-frame navigation (e.g. a YouTube
    // watch page busting out of the iframe) is a page change → block.
    if (isMainFrame) {
      return hostIs('youtube-nocookie.com');
    }

    // Sub-frame: allow the embed + its resource hosts.
    if (hostIs('youtube-nocookie.com') ||
        hostIs('googlevideo.com') ||
        hostIs('ytimg.com') ||
        hostIs('gstatic.com') ||
        hostIs('googleapis.com')) {
      return true;
    }
    // On youtube.com sub-frames, allow only the embed/player/API paths; block
    // human-facing pages (/watch, /channel, /@handle, /results, /shorts, home…).
    if (hostIs('youtube.com')) {
      final p = uri.path;
      const allowedPrefixes = [
        '/embed',
        '/youtubei',
        '/s/',
        '/iframe_api',
        '/api/',
        '/generate_204',
      ];
      return allowedPrefixes.any((pre) => p.startsWith(pre));
    }
    // Unknown host inside the player → block.
    return false;
  }

  // Sync on purpose: an async callback makes Android reload allowed pages.
  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (_isAllowedNavigation(uri, isMainFrame: request.isMainFrame)) {
      return NavigationDecision.navigate;
    }
    if (uri != null) _webViewConfig.onExternalLink?.call(uri);
    return NavigationDecision.prevent;
  }

  @override
  void initState() {
    super.initState();
    _loadHtmlTemplate();
  }

  /// Loads the HTML template from the package assets and injects dynamic data.
  Future<void> _loadHtmlTemplate() async {
    final native = widget.controller.usesNativeCenterControls;

    final rawHtml = await rootBundle.loadString(
      'packages/omni_video_player/assets/youtube_player.html',
    );
    if (!mounted) return;

    final html = rawHtml
        .replaceAll('<<playerId>>', widget.controller.playerId)
        .replaceAll('<<host>>', 'https://www.youtube-nocookie.com')
        .replaceAll('<<playerVars>>', buildYoutubePlayerVars())
        .replaceAll('<<pointerEvents>>', native ? 'auto' : 'none');

    final controller = await createPlayerWebViewController(
      widget.controller.handleBridgeMessage,
      delegate: NavigationDelegate(
        onNavigationRequest: _onNavigationRequest,
        onProgress: (progress) =>
            widget.controller.isBuffering = progress != 100,
        onPageStarted: (_) => widget.controller.isReady = false,
        onPageFinished: (_) => widget.controller.isReady = false,
      ),
    );
    if (!mounted) return;

    widget.controller.setWebViewController(controller);
    setState(() => _webViewController = controller);
    await controller.loadHtmlString(
      html,
      baseUrl: 'https://youtube-nocookie.com',
    );
  }

  @override
  Widget build(BuildContext context) {
    final webViewController = _webViewController;
    if (webViewController == null) {
      return Center(child: widget.customLoader);
    }

    final native = widget.controller.usesNativeCenterControls;
    // With our controls, or with the reader on, the page offers it nothing.
    return ExcludeSemantics(
      excluding: !native || MediaQuery.accessibleNavigationOf(context),
      child: IgnorePointer(
        ignoring:
            !native, // native mode: iframe interactive (YouTube handles taps)
        // Default widget params: texture composition on Android, not hybrid,
        // which stutters YouTube under the overlaid Flutter controls.
        child: WebViewWidget(
          controller: webViewController,
          // Native mode the iframe is live, and a platform view left to itself
          // claims every touch. Hand it the taps it needs (play/pause, YouTube's
          // double-tap) and nothing else, so a pinch stays with Flutter.
          gestureRecognizers: native
              ? <Factory<OneSequenceGestureRecognizer>>{
                  Factory(() => TapGestureRecognizer()),
                }
              : const {},
        ),
      ),
    );
  }
}
