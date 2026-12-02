import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';

// Inietta l'URL nel template, escapato per l'attributo src. Un file diventa
// URI file:// percent-encodato, altrimenti # e ? troncano il path.
String webmPlayerHtml(String template, String url, {bool isFile = false}) =>
    template.replaceAll(
      '<<videoUrl>>',
      const HtmlEscape(HtmlEscapeMode.attribute)
          .convert(isFile ? Uri.file(url).toString() : url),
    );

class WebmVideoWebViewPlayerView extends StatefulWidget {
  final WebmVideoWebViewController controller;
  final Widget customLoader;

  const WebmVideoWebViewPlayerView({
    super.key,
    required this.controller,
    required this.customLoader,
  });

  @override
  State<WebmVideoWebViewPlayerView> createState() =>
      _WebmVideoWebViewPlayerViewState();
}

class _WebmVideoWebViewPlayerViewState
    extends State<WebmVideoWebViewPlayerView> {
  String? _htmlContent;

  @override
  void initState() {
    super.initState();
    _loadHtmlTemplate();
  }

  Future<void> _loadHtmlTemplate() async {
    // Carica il template HTML5 creato sopra
    final rawHtml = await rootBundle.loadString(
      'packages/omni_video_player/assets/webm_video_player.html',
    );
    if (!mounted) return;

    final html = webmPlayerHtml(
      rawHtml,
      widget.controller.videoUrlStr,
      isFile: widget.controller.isFile,
    );

    setState(() => _htmlContent = html);
  }

  @override
  Widget build(BuildContext context) {
    if (_htmlContent == null) {
      return Center(child: widget.customLoader);
    }

    // The controls are ours: the page stays out of the screen reader.
    return ExcludeSemantics(
      child: IgnorePointer(
        ignoring:
            true, // Imposta a false se vuoi che i controlli nativi HTML funzionino, true se usi overlay Flutter
        child: InAppWebView(
          initialData: InAppWebViewInitialData(
            data: _htmlContent!,
            encoding: 'utf-8',
            mimeType: 'text/html',
            baseUrl: widget.controller.isFile ? WebUri("file://") : null,
          ),
          initialSettings: InAppWebViewSettings(
            allowFileAccessFromFileURLs: widget.controller.isFile,
            allowUniversalAccessFromFileURLs: widget.controller.isFile,
            mediaPlaybackRequiresUserGesture: false,
            allowsInlineMediaPlayback: true, // Fondamentale per iOS
            useHybridComposition: false,
            useWideViewPort: false,
            transparentBackground: true,
            disableContextMenu: true,
            supportZoom: false,
            disableHorizontalScroll: true,
            disableVerticalScroll: true,
            allowsAirPlayForMediaPlayback: true,
            allowsPictureInPictureMediaPlayback: true,
            allowBackgroundAudioPlaying: false,
            // Disable text selection / the iOS text-interaction callout.
            isTextInteractionEnabled: false,
          ),
          onWebViewCreated: (webViewController) {
            widget.controller.setWebViewController(webViewController);
          },
        ),
      ),
    );
  }
}
