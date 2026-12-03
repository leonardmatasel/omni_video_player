import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/utils/player_web_view_controller.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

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
  WebViewController? _webViewController;
  File? _htmlFile;

  @override
  void initState() {
    super.initState();
    _loadHtmlTemplate();
  }

  @override
  void dispose() {
    _htmlFile?.delete().ignore();
    super.dispose();
  }

  Future<void> _loadHtmlTemplate() async {
    final rawHtml = await rootBundle.loadString(
      'packages/omni_video_player/assets/webm_video_player.html',
    );
    if (!mounted) return;

    final controller = await createPlayerWebViewController(
      widget.controller.handleBridgeMessage,
    );
    await controller.setBackgroundColor(const Color(0x00000000));
    if (!mounted) return;

    widget.controller.setWebViewController(controller);
    setState(() => _webViewController = controller);
    if (widget.controller.isFile) {
      await _loadFile(controller, rawHtml);
    } else {
      await controller.loadHtmlString(
        webmPlayerHtml(rawHtml, widget.controller.videoUrlStr),
      );
    }
  }

  /// The page goes to a temp file, so WebKit can read the video next to it.
  /// Paths are compared resolved: on iOS `/var` links to `/private/var`.
  Future<void> _loadFile(WebViewController controller, String template) async {
    final videoPath = _resolved(widget.controller.videoUrlStr);
    final file = _htmlFile = File(
      '${Directory.systemTemp.path}/${widget.controller.playerId}.html',
    );
    await file.writeAsString(webmPlayerHtml(template, videoPath, isFile: true));
    final htmlPath = _resolved(file.path);
    final readAccessDir = commonReadAccessDir(htmlPath, videoPath);
    // Read access to the whole disk is not granted: a source error, as for an
    // unreadable file.
    if (readAccessDir == '/') {
      widget.controller.hasError = true;
      return;
    }

    final platform = controller.platform;
    if (platform is WebKitWebViewController) {
      await platform.loadFileWithParams(
        WebKitLoadFileParams(
          absoluteFilePath: htmlPath,
          readAccessPath: readAccessDir,
        ),
      );
    } else {
      await controller.loadFile(htmlPath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final webViewController = _webViewController;
    if (webViewController == null) {
      return Center(child: widget.customLoader);
    }

    // The controls are ours: the page stays out of the screen reader.
    return ExcludeSemantics(
      child: IgnorePointer(
        // Default widget params: texture composition on Android.
        child: WebViewWidget(controller: webViewController),
      ),
    );
  }
}

/// [path] without links; as it is when there is no such file.
String _resolved(String path) {
  try {
    return File(path).resolveSymbolicLinksSync();
  } on FileSystemException {
    return path;
  }
}

/// The deepest directory holding both [a] and [b]; `/` when they share none.
@visibleForTesting
String commonReadAccessDir(String a, String b) {
  final x = File(a).parent.path.split('/');
  final y = File(b).parent.path.split('/');
  var i = 0;
  while (i < x.length && i < y.length && x[i] == y[i]) {
    i++;
  }
  final dir = x.take(i).join('/');
  return dir.isEmpty ? '/' : dir;
}
