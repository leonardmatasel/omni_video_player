import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

/// A WebView that plays inline without a gesture, with page messages from the
/// `OmniPlayer` channel sent to [onMessage]. WebKit parameters only when the
/// registered platform is WebKit, so test fakes take the generic branch.
Future<WebViewController> createPlayerWebViewController(
  void Function(String) onMessage, {
  NavigationDelegate? delegate,
}) async {
  final controller = WebViewController.fromPlatformCreationParams(
    WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const {},
          )
        : const PlatformWebViewControllerCreationParams(),
  );
  // Awaited: on iOS the channel is added async, and early messages would be lost.
  await controller.addJavaScriptChannel(
    'OmniPlayer',
    onMessageReceived: (message) => onMessage(message.message),
  );
  if (delegate != null) await controller.setNavigationDelegate(delegate);
  await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
  final platform = controller.platform;
  if (platform is AndroidWebViewController) {
    await platform.setMediaPlaybackRequiresUserGesture(false);
  } else if (platform is WebKitWebViewController) {
    await platform.setAllowsLinkPreview(false);
  }
  return controller;
}

const blankPlayerPage = '<html></html>';

/// Unloads the player page: a WebView out of the tree lives, and plays, until
/// its controller is collected. Best-effort, the native view may be gone.
Future<void> unloadPlayerWebView(WebViewController? controller) async {
  try {
    await controller?.loadHtmlString(blankPlayerPage);
  } catch (_) {}
}
