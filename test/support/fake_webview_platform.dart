import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// A stand-in for the `webview_flutter` backend: records what the player
/// loads, runs and registers, and lets a test answer as the page would.
class FakeWebViewPlatform extends WebViewPlatform {
  final List<FakeWebViewController> controllers = [];
  final List<PlatformWebViewWidgetCreationParams> widgets = [];

  /// When set, every `runJavaScript` waits for it to complete.
  Completer<void>? scriptGate;

  /// Answers `runJavaScriptReturningResult`; may throw like a failed evaluation.
  Object Function(String script) result = (_) => '';

  FakeWebViewController get controller => controllers.single;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    final controller = FakeWebViewController(this, params);
    controllers.add(controller);
    return controller;
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => FakeNavigationDelegate(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) {
    widgets.add(params);
    return _FakeWebViewWidget(params);
  }
}

class FakeWebViewController extends PlatformWebViewController {
  FakeWebViewController(this._platform, super.params) : super.implementation();

  final FakeWebViewPlatform _platform;

  final List<String> scripts = [];
  final Map<String, JavaScriptChannelParams> channels = {};
  String? html;
  String? baseUrl;
  String? file;
  FakeNavigationDelegate? delegate;

  /// Sends [message] on [channel], as the page's `postMessage` would.
  void postMessage(String channel, String message) =>
      channels[channel]!.onMessageReceived(JavaScriptMessage(message: message));

  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {
    this.html = html;
    this.baseUrl = baseUrl;
  }

  @override
  Future<void> loadFile(String absoluteFilePath) async =>
      file = absoluteFilePath;

  @override
  Future<void> runJavaScript(String javaScript) async {
    scripts.add(javaScript);
    await _platform.scriptGate?.future;
  }

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async {
    scripts.add(javaScript);
    return _platform.result(javaScript);
  }

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {
    channels[params.name] = params;
  }

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async => delegate = handler as FakeNavigationDelegate;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}
}

class FakeNavigationDelegate extends PlatformNavigationDelegate {
  FakeNavigationDelegate(super.params) : super.implementation();

  NavigationRequestCallback? onNavigationRequest;
  ProgressCallback? onProgress;
  PageEventCallback? onPageStarted;
  PageEventCallback? onPageFinished;
  SslAuthErrorCallback? onSslAuthError;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback c) async =>
      onNavigationRequest = c;

  @override
  Future<void> setOnProgress(ProgressCallback c) async => onProgress = c;

  @override
  Future<void> setOnPageStarted(PageEventCallback c) async => onPageStarted = c;

  @override
  Future<void> setOnPageFinished(PageEventCallback c) async =>
      onPageFinished = c;

  @override
  Future<void> setOnSSlAuthError(SslAuthErrorCallback c) async =>
      onSslAuthError = c;
}

/// A node the screen reader can reach, like the native WebView.
class _FakeWebViewWidget extends PlatformWebViewWidget {
  _FakeWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) =>
      Semantics(label: 'web page', child: const SizedBox.expand());
}
