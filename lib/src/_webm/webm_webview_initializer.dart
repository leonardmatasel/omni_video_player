import 'package:flutter/material.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_player_initializer_factory.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/_webm/webm_webview_player_view.dart';

/// Provides a fallback Web Video player (WebM/MP4) using an InAppWebView-based approach.
/// Useful for formats not natively supported on iOS (like VP8/VP9 WebM).
class WebmVideoWebViewInitializer
    implements IOmniVideoPlayerInitializerStrategy {
  final VideoPlayerConfiguration config;
  final VideoPlayerCallbacks callbacks;
  final GlobalPlaybackController? globalController;
  final VideoSourceConfiguration sourceConfig;
  final String videoUrl;
  final bool isFile;

  /// Size until the page sends `Ready`; defaults to a 16:9 placeholder.
  final Size? startSize;

  const WebmVideoWebViewInitializer({
    required this.config,
    required this.sourceConfig,
    required this.callbacks,
    required this.videoUrl,
    required this.isFile,
    this.globalController,
    this.startSize,
  });

  @override
  Future<OmniPlaybackController?> initialize() async {
    final controller = WebmVideoWebViewController(
      duration: Duration(
        seconds: 1,
      ), // La durata verrà aggiornata dall'evento 'Ready' JS
      isLive: false, // Assumiamo false per file statici (mp4/webm)
      size: startSize ?? const Size(1280, 720),
      callbacks: callbacks,
      options: config,
      videoUrlStr: videoUrl,
      globalController: globalController,
      globalKeyPlayer: config.globalKeyInitializer,
      isFile: isFile,
    );

    // Register the shared player after layout is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.sharedPlayerNotifier.value = WebmVideoWebViewPlayerView(
        key: config.globalKeyPlayer,
        controller: controller,
        customLoader: config.playerUIVisibilityOptions.showLoadingWidget
            // Inside the view, under its own named loader.
            ? ExcludeSemantics(child: config.customPlayerWidgets.loadingWidget)
            : const SizedBox.shrink(),
      );
    });

    return controller;
  }
}
