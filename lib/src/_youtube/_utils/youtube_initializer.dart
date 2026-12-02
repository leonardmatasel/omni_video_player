import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_player_initializer_factory.dart';
import 'package:omni_video_player/src/_others/generic_playback_controller.dart';
import 'package:omni_video_player/src/_youtube/_utils/youtube_webview_initializer.dart';
import 'package:omni_video_player/src/api/youtube_video_api.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Handles initialization of YouTube videos using the YouTube Explode API.
/// Falls back to an InAppWebView-based player if needed.
class YouTubeInitializer implements IOmniVideoPlayerInitializerStrategy {
  final VideoPlayerConfiguration config;
  final VideoPlayerCallbacks callbacks;
  final GlobalPlaybackController? globalController;
  final VideoSourceConfiguration sourceConfig;

  /// Start size of the WebView fallback, see [YouTubeWebViewInitializer].
  final Size? startSize;

  const YouTubeInitializer({
    required this.config,
    required this.callbacks,
    required this.sourceConfig,
    this.globalController,
    this.startSize,
  });

  @override
  Future<OmniPlaybackController?> initialize() async {
    final videoId = VideoId(sourceConfig.videoUrl!.toString());

    final videoInfo = await YouTubeService.getVideoYoutubeDetails(videoId);
    final isLiveStream = videoInfo?.isLive ?? false;

    // Native HLS for YouTube live always returns 403 (googlevideo PoToken access
    // control, upstream youtube_explode_dart#373). Route live straight to the WebView.
    if (isLiveStream) {
      return _initializeWebViewFallback(videoId, true);
    }

    try {
      final streamData = await _fetchOnDemandStream(videoId);

      final controller = await _buildController(streamData, false);

      _registerSharedPlayer(controller);

      callbacks.onControllerCreated?.call(controller);
      return controller;
    } catch (error) {
      YouTubeService.yt = YoutubeExplode();
      // Drop the cached (now-failing) stream URLs so any retry / refresh /
      // playback-error recovery re-extracts fresh ones instead of reusing the
      // 403ing URL for the rest of the cache TTL. (#78)
      YouTubeService.evict(videoId);

      debugPrint("YouTube initialization error: $error");

      if (error is VideoUnplayableException) {
        rethrow;
      }

      if (sourceConfig.youtubeWebView.enableFallback) {
        debugPrint("Fallback: switching to WebView mode...");
        return _initializeWebViewFallback(videoId, false);
      }

      // Rethrow so the initializer's normal retry handles it; the cache eviction
      // above yields fresh URLs. No recursive refresh() from here.
      rethrow;
    }
  }

  // ----------------------------------------------------------
  // 🎥 Stream Fetchers
  // ----------------------------------------------------------

  Future<_YouTubeStreamData> _fetchOnDemandStream(VideoId id) async {
    final urls = await YouTubeService.fetchVideoAndAudioUrlsCached(
      id,
      timeout: sourceConfig.timeoutDuration,
      preferredQualities: sourceConfig.preferredQualities,
      availableQualities: sourceConfig.availableQualities,
    );

    return _YouTubeStreamData(
      videoUrl: Uri.parse(urls.videoStreamUrl),
      qualityUrls: urls.videoQualityUrls,
      currentQuality: urls.currentQuality,
      duration: urls.duration,
    );
  }

  // ----------------------------------------------------------
  // 🧩 Controller Construction
  // ----------------------------------------------------------

  Future<GenericPlaybackController> _buildController(
    _YouTubeStreamData data,
    bool isLive,
  ) async {
    return GenericPlaybackController.create(
      videoUrl: data.videoUrl,
      dataSource: null,
      file: null,
      isLive: isLive,
      globalController: globalController,
      initialPosition: sourceConfig.initialPosition,
      initialVolume: sourceConfig.initialVolume,
      initialPlaybackSpeed: sourceConfig.initialPlaybackSpeed,
      callbacks: callbacks,
      type: sourceConfig.videoSourceType,
      mixWithOthers: sourceConfig.mixWithOthers,
      globalKeyPlayer: config.globalKeyInitializer,
      qualityUrls: data.qualityUrls,
      currentVideoQuality: data.currentQuality,
      knownDuration: data.duration,
    );
  }

  // ----------------------------------------------------------
  // ⚙️ Helpers
  // ----------------------------------------------------------

  void _registerSharedPlayer(GenericPlaybackController controller) {
    controller.sharedPlayerNotifier.value = VideoPlayer(
      key: config.globalKeyPlayer,
      controller.videoController,
    );
  }

  Future<OmniPlaybackController?> _initializeWebViewFallback(
    VideoId videoId,
    bool isLive,
  ) async {
    return YouTubeWebViewInitializer(
      config: config,
      callbacks: callbacks,
      globalController: globalController,
      sourceConfig: sourceConfig,
      videoId: videoId.toString(),
      isLive: isLive,
      startSize: startSize,
    ).initialize();
  }
}

// ----------------------------------------------------------
// 📦 Internal DTO
// ----------------------------------------------------------

class _YouTubeStreamData {
  final Uri videoUrl;
  final Map<OmniVideoQuality, Uri>? qualityUrls;
  final OmniVideoQuality? currentQuality;
  final Duration? duration;

  const _YouTubeStreamData({
    required this.videoUrl,
    this.qualityUrls,
    this.currentQuality,
    this.duration,
  });
}
