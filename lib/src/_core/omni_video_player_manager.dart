import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:omni_video_player/omni_video_player/controllers/global_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/controllers/omni_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_callbacks.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_configuration.dart';
import 'package:omni_video_player/omni_video_player/models/video_source_type.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';
import 'package:omni_video_player/src/_vimeo/web/vimeo_video_player.dart';
import 'package:omni_video_player/src/utils/animated_blurred_circle_background.dart';
import 'package:omni_video_player/src/_core/omni_video_player_initializer.dart';
import 'package:omni_video_player/src/_core/omni_video_player_error_view.dart';
import 'package:omni_video_player/src/_core/omni_video_player_view.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_fit.dart';
import 'package:omni_video_player/src/api/vimeo_video_api.dart';
import 'package:omni_video_player/src/api/youtube_video_api.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../../src/_youtube/web/player_widget_interface.dart';

/// A configurable and extensible video player supporting multiple video sources.
///
/// Supports YouTube, network URLs, and local videos (other platforms planned).
/// Handles theming, initialization, controller binding, and error display.
class OmniVideoPlayerManager extends StatefulWidget {
  const OmniVideoPlayerManager({
    super.key,
    required this.configuration,
    required this.callbacks,
  });

  /// Video playback configuration and source information.
  final VideoPlayerConfiguration configuration;

  /// Callback handlers for player lifecycle and state changes.
  final VideoPlayerCallbacks callbacks;

  @override
  State<OmniVideoPlayerManager> createState() => _OmniVideoPlayerManagerState();
}

class _OmniVideoPlayerManagerState extends State<OmniVideoPlayerManager> {
  late VideoPlayerConfiguration _config = widget.configuration;
  late VideoPlayerCallbacks _callbacks = widget.callbacks;

  VideoPlayerConfiguration get config => _config;
  VideoPlayerCallbacks get callbacks => _callbacks;

  @override
  void didUpdateWidget(covariant OmniVideoPlayerManager oldWidget) {
    super.didUpdateWidget(oldWidget);

    final oldType =
        oldWidget.configuration.videoSourceConfiguration.videoSourceType;
    final newType =
        widget.configuration.videoSourceConfiguration.videoSourceType;

    if (oldType != newType) {
      setState(() {
        _config = widget.configuration;
        _callbacks = widget.callbacks;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return OmniVideoPlayerTheme(
      data: config.playerTheme,
      child: Stack(
        children: [_buildBackgroundOverlay(), _buildPlayerContent(context)],
      ),
    );
  }

  /// Builds the animated blurred background if configured in the theme.
  Widget _buildBackgroundOverlay() {
    final overlayColor = config.playerTheme.backdrop.backgroundColor;
    final overlayAlpha = config.playerTheme.backdrop.alpha;

    if (overlayColor == null || overlayAlpha == null) return SizedBox.shrink();

    final borderRadius = BorderRadius.circular(
      config.playerTheme.shapes.borderRadius,
    );

    final background = AnimatedBlurredCircleBackground(
      color: overlayColor,
      alpha: overlayAlpha,
    );

    if (config.enableBackgroundOverlayClip == true) {
      return Positioned.fill(
        child: ClipRRect(borderRadius: borderRadius, child: background),
      );
    }

    return Positioned.fill(child: background);
  }

  /// Builds the appropriate video content based on platform and source type.
  Widget _buildPlayerContent(BuildContext context) {
    final sourceType = config.videoSourceConfiguration.videoSourceType;

    if (kIsWeb && sourceType == VideoSourceType.youtube) {
      return _buildWebYoutubePlayer();
    }

    if (kIsWeb && sourceType == VideoSourceType.vimeo) {
      return _buildWebVimeoPlayer();
    }

    return _buildInitializedVideoPlayer();
  }

  /// Builds the YouTube player for web.
  Widget _buildWebYoutubePlayer() {
    final videoUrl = config.videoSourceConfiguration.videoUrl!;
    final videoId = VideoId(videoUrl.toString()).toString();

    return _buildWebFit(
      videoId: videoId,
      startSize: YouTubeService.startSize(videoUrl),
      videoSize: () => YouTubeService.fetchVideoSize(videoId, videoUrl),
      player: YoutubePlayerWidget(
        videoId: videoId,
        mute: widget.configuration.videoSourceConfiguration.autoMuteOnStart,
        autoPlay: widget.configuration.videoSourceConfiguration.autoPlay,
        start: widget
            .configuration
            .videoSourceConfiguration
            .initialPosition
            .inSeconds,
      ),
    );
  }

  Widget _buildWebVimeoPlayer() {
    final videoId = config.videoSourceConfiguration.videoId;
    const startSize = Size(640, 360);

    return _buildWebFit(
      videoId: videoId!,
      startSize: startSize,
      videoSize: () async {
        final info = await VimeoVideoApi.fetchVimeoVideoInfo(videoId);
        if (info == null) return startSize;
        return Size(info.width.toDouble(), info.height.toDouble());
      },
      player: VimeoVideoPlayer(
        videoId: videoId,
        autoPlay: config.videoSourceConfiguration.autoPlay,
        mute: config.videoSourceConfiguration.autoMuteOnStart,
      ),
    );
  }

  /// Fits the web [player] with [PlayerUIVisibilityOptions.videoFit] in a box
  /// of [PlayerUIVisibilityOptions.customAspectRatioNormal], or in all the
  /// available space without it; a new [videoId] fetches its size again.
  Widget _buildWebFit({
    required String videoId,
    required Size startSize,
    required Future<Size> Function() videoSize,
    required Widget player,
  }) {
    final options = config.playerUIVisibilityOptions;
    final fit = OmniWebVideoFit(
      key: ValueKey(videoId),
      startSize: startSize,
      videoSize: videoSize,
      fit: options.videoFit,
      child: player,
    );
    final ratio = options.customAspectRatioNormal;
    if (ratio == null) return SizedBox.expand(child: fit);
    return Center(
      child: AspectRatio(aspectRatio: ratio, child: fit),
    );
  }

  /// Initializes and builds the Flutter video player with full UI and state management.
  Widget _buildInitializedVideoPlayer() {
    return OmniVideoPlayerInitializer(
      key: config.globalKeyInitializer,
      configuration: config,
      callbacks: callbacks,
      globalController: GlobalPlaybackController(),
      buildPlayer: (context, controller, thumbnail) {
        final customWidgets = config.customPlayerWidgets;
        final visibilityOptions = config.playerUIVisibilityOptions;

        // Rebuild this outer frame only when isReady/hasError change — the only
        // things it reads. On a ~5x/sec position tick the player subtree is no
        // longer reconstructed; the view and its controls update via their own
        // (narrower) listeners instead. Cuts rebuild churn / jank.
        return _ReadyErrorGate(
          controller: controller,
          builder: (context, isReady, hasError) {
            return Align(
              alignment: Alignment.center,
              child: Stack(
                children: [
                  if (visibilityOptions.showLoadingWidget &&
                      !isReady &&
                      !hasError)
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.center,
                        // Under the view's own loader, which the reader already hears.
                        child: ExcludeSemantics(
                          child: customWidgets.loadingWidget,
                        ),
                      ),
                    ),
                  if (!hasError)
                    OmniVideoPlayerView(
                      configuration: config.copyWith(
                        customPlayerWidgets: customWidgets.copyWith(
                          thumbnail: customWidgets.thumbnail ?? thumbnail,
                        ),
                      ),
                      callbacks: callbacks,
                      controller: controller,
                      // Uses the original config's key (attached to the
                      // initializer); copyWith would mint a new, unattached one.
                      onReleaseForOffView: () => config
                          .globalKeyInitializer
                          .currentState
                          ?.releaseForOffView(),
                    )
                  else
                    _buildErrorPlaceholder(),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Builds a rounded-corner error placeholder if enabled.
  Widget _buildErrorPlaceholder() {
    final borderRadius = BorderRadius.circular(
      config.playerTheme.shapes.borderRadius,
    );

    final showError = config.playerUIVisibilityOptions.showErrorPlaceholder;
    if (!showError) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: borderRadius,
      child:
          config.customPlayerWidgets.errorPlaceholder ??
          const OmniVideoPlayerErrorView(),
    );
  }
}

/// Rebuilds [builder] only when the controller's `isReady`/`hasError` change,
/// instead of on every ~5x/sec position notification (an `AnimatedBuilder`
/// would). The builder reads only those two flags; the player view and its
/// controls keep updating through their own narrower listeners.
class _ReadyErrorGate extends StatefulWidget {
  const _ReadyErrorGate({required this.controller, required this.builder});

  final OmniPlaybackController controller;
  final Widget Function(BuildContext context, bool isReady, bool hasError)
  builder;

  @override
  State<_ReadyErrorGate> createState() => _ReadyErrorGateState();
}

class _ReadyErrorGateState extends State<_ReadyErrorGate> {
  late bool _ready = widget.controller.isReady;
  late bool _error = widget.controller.hasError;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  void _onChange() {
    if (!mounted) return;
    final ready = widget.controller.isReady;
    final error = widget.controller.hasError;
    if (ready == _ready && error == _error) return;
    setState(() {
      _ready = ready;
      _error = error;
    });
  }

  @override
  void didUpdateWidget(covariant _ReadyErrorGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_onChange);
      widget.controller.addListener(_onChange);
      _ready = widget.controller.isReady;
      _error = widget.controller.hasError;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _ready, _error);
}
