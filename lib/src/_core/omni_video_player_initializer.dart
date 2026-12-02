import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player/controllers/global_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/controllers/omni_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_callbacks.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_configuration.dart';
import 'package:omni_video_player/omni_video_player/models/video_source_type.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';
import 'package:omni_video_player/src/_core/omni_video_player_fullscreen.dart';
import 'package:omni_video_player/src/api/vimeo_video_api.dart';
import 'package:omni_video_player/src/api/youtube_video_api.dart';
import 'package:omni_video_player/src/controllers/global_volume_synchronizer.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_player_initializer_factory.dart';
import 'package:omni_video_player/src/_core/omni_video_player_error_view.dart';
import 'package:omni_video_player/src/_core/omni_video_player_thumbnail.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart'
    show VideoUnavailableException;

import '../../omni_video_player/models/video_source_configuration.dart';
import '../_vimeo/model/vimeo_video_info.dart';

import 'package:omni_video_player/src/widgets/indicators/loader_indicator.dart';

/// Initializes and builds an [OmniPlaybackController] and player UI.
/// Handles async source setup, thumbnails, error auto-retry and optional volume sync.
class OmniVideoPlayerInitializer extends StatefulWidget {
  const OmniVideoPlayerInitializer({
    super.key,
    required this.configuration,
    required this.callbacks,
    required this.buildPlayer,
    this.globalController,
  });

  final VideoPlayerConfiguration configuration;
  final VideoPlayerCallbacks callbacks;
  final GlobalPlaybackController? globalController;

  /// Called when the player is ready to be built.
  final Widget Function(
    BuildContext context,
    OmniPlaybackController controller,
    ImageProvider<Object>? thumbnail,
  )
  buildPlayer;

  @override
  State<OmniVideoPlayerInitializer> createState() =>
      OmniVideoPlayerInitializerState();
}

class OmniVideoPlayerInitializerState extends State<OmniVideoPlayerInitializer>
    with AutomaticKeepAliveClientMixin<OmniVideoPlayerInitializer> {
  @override
  bool get wantKeepAlive =>
      widget.configuration.videoSourceConfiguration.keepAlive;

  OmniPlaybackController? _controller;
  VimeoVideoInfo? _vimeoInfo;
  ImageProvider<Object>? _thumbnail;

  /// Proportions of the caller's thumbnail, a frame of the video: they stand in
  /// for its ratio until the controller knows it. Not YouTube's own thumbnail,
  /// which is letterboxed 4:3.
  double? _thumbnailRatio;

  /// Size of the controller released off view: it holds the placeholder's box
  /// and seeds the next WebView controller, whose own start size is a guess.
  Size? _releasedSize;

  ImageStream? _thumbnailStream;
  late final _thumbnailListener = ImageStreamListener(_onThumbnailResolved);

  /// Auto-fullscreen opens once per widget: refresh, recovery and return on
  /// screen don't reopen it.
  bool _autoFullScreenDone = false;

  bool _isLoading = true;
  bool _hasError = false;

  /// YouTube says the video is private, removed or missing: no retry helps.
  bool _isUnavailable = false;

  /// Budget for init/playback/network recovery attempts.
  int _errorRetryCount = 0;

  /// Separate budget for hardware-decoder exhaustion retries, so a couple of
  /// decoder blips don't silently burn the network/playback recovery budget.
  int _decoderRetryCount = 0;

  /// Guards against re-entrant recovery while a playback-error refresh is in
  /// flight (the controller keeps notifying `hasError` until it is replaced).
  bool _recovering = false;

  /// Position of the last playback error. The retry budget is restored only after
  /// playback advances well past it, so a source failing every seek can't loop forever.
  Duration _lastErrorPosition = Duration.zero;

  /// True while the controller has been released because the player scrolled
  /// out of view; it re-initializes when it returns on screen.
  bool _releasedOffView = false;

  /// Cancelable failsafe timer: fires [refresh] if the controller never
  /// becomes ready. Cancelled once it is ready, on reset, and on dispose so it
  /// can't fire against a stale controller.
  Timer? _readyTimeoutTimer;

  late VideoSourceConfiguration _sourceConfig =
      widget.configuration.videoSourceConfiguration;

  static const int _maxRetries = 2;
  static const int _maxDecoderRetries = 2;
  static const Duration _retryDelay = Duration(milliseconds: 250);
  static const Duration _readyTimeout = Duration(seconds: 30);

  /// Readiness watchdog for remote sources: YouTube, Vimeo and network links
  /// (WebM on iOS included), whose load can stall silently on a network blip.
  static const Duration _remoteReadyTimeout = Duration(seconds: 15);

  Duration get _readyTimeoutForSource {
    switch (_sourceConfig.videoSourceType) {
      case VideoSourceType.youtube:
      case VideoSourceType.vimeo:
      case VideoSourceType.network:
        return _remoteReadyTimeout;
      case VideoSourceType.asset:
      case VideoSourceType.file:
        return _readyTimeout;
    }
  }

  /// How far playback must advance past [_lastErrorPosition] to restore the retry budget.
  /// Deliberately generous: a stream failing every few seconds must not refund it.
  static const Duration _healthyProgress = Duration(seconds: 10);

  // 🧩 INIT
  @override
  void initState() {
    super.initState();
    widget.globalController?.addListener(_onGlobalControllerChanged);
    _initializePlayer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final thumbnail = widget.configuration.customPlayerWidgets.thumbnail;
    if (thumbnail == null || _thumbnailStream != null) return;

    // Assigned before addListener: a cached image calls back synchronously.
    _thumbnailStream = thumbnail.resolve(
      createLocalImageConfiguration(context),
    );
    _thumbnailStream!.addListener(_thumbnailListener);
  }

  void _onThumbnailResolved(ImageInfo info, bool _) {
    final ratio = info.image.width / info.image.height;
    info.dispose();
    // One frame is enough: an animated thumbnail would rebuild on every frame.
    _thumbnailStream?.removeListener(_thumbnailListener);
    if (mounted) setState(() => _thumbnailRatio = ratio);
  }

  /// A release from outside disposes our controller silently, so this is the only
  /// way recovery in [build] runs. An init in flight is left alone: it publishes its own state.
  void _onGlobalControllerChanged() {
    if (!mounted || _isLoading) return;
    if (_controller?.isDisposed ?? false) setState(() {});
  }

  // 🔄 PUBLIC REFRESH
  Future<bool> refresh({
    VideoSourceConfiguration? videoSourceConfiguration,
  }) async {
    if (_errorRetryCount >= _maxRetries) {
      setState(() => _hasError = true);
      return false;
    }

    await Future.delayed(_retryDelay);
    if (!mounted) return false;
    debugPrint('Refresh attempt #${_errorRetryCount + 1}');

    setState(() {
      _resetState();
      _errorRetryCount++;
      if (videoSourceConfiguration != null) {
        _sourceConfig = videoSourceConfiguration;
        _releasedSize = null;
      }
    });

    await _initializePlayer();
    return true;
  }

  void _resetState() {
    _readyTimeoutTimer?.cancel();
    _controller?.removeListener(_onControllerStateChanged);
    _controller = null;
    _isLoading = true;
    _hasError = false;
    _isUnavailable = false;
  }

  // 🚀 INITIALIZATION
  Future<void> _initializePlayer() async {
    try {
      if (_sourceConfig.videoSourceType == VideoSourceType.vimeo) {
        _vimeoInfo = await VimeoVideoApi.fetchVimeoVideoInfo(
          _sourceConfig.videoId!,
        );
        if (_vimeoInfo == null) throw Exception('Failed to fetch Vimeo info');
      }

      final initStrategy = await OmniVideoPlayerInitializerFactory.getStrategy(
        _sourceConfig.videoSourceType,
        _sourceConfig,
        widget.configuration,
        widget.callbacks,
        widget.globalController,
        startSize: _releasedSize,
      );

      // Load the thumbnail in parallel with controller init so a slow thumbnail
      // fetch (YouTube/Vimeo network image) never delays playback. It's only a
      // loading placeholder, so show it as soon as it's ready. (L2)
      unawaited(
        _loadThumbnail()
            .then((thumb) {
              // Set it whenever it resolves (not only while still loading): for
              // WebView sources init finishes before the network thumbnail
              // arrives, so gating on _isLoading dropped it entirely.
              if (mounted && thumb != null && _thumbnail == null) {
                setState(() => _thumbnail = thumb);
              }
            })
            // The thumbnail is a best-effort placeholder: a fetch failure must
            // not surface as an unhandled async error.
            .catchError((_) {}),
      );

      _controller = await initStrategy.initialize();
      if (!mounted) {
        await _controller?.dispose();
        _controller = null;
        return;
      }

      if (_controller != null) {
        _controller!.addListener(_onControllerStateChanged);
        _startReadyTimeout(_controller!);
        if (!_autoFullScreenDone &&
            widget
                .configuration
                .videoSourceConfiguration
                .autoFullScreenAtStart) {
          _autoFullScreenDone = true;
          _controller!.switchFullScreenMode(
            context,
            routeSettings: widget
                .configuration
                .playerUIVisibilityOptions
                .fullscreenRouteSettings,
            pageBuilder: fullscreenPageBuilder(
              _controller!,
              widget.configuration,
              widget.callbacks,
            ),
            onToggle: widget.callbacks.onFullScreenToggled,
          );
        }
      }
    } catch (e, st) {
      debugPrint('Video initialization error: $e\n$st');

      // Check for hardware decoder memory exhaustion (common on Android)
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('no_memory') ||
          errorStr.contains('codec') ||
          errorStr.contains('0xfffffff4')) {
        // A decoder error is this player's business: retry on its own
        // budget, then fall back to its own error placeholder.
        if (_decoderRetryCount < _maxDecoderRetries) {
          _decoderRetryCount++;
          debugPrint(
            'OmniVideoPlayer: decoder error, retrying initialization...',
          );
          return _initializePlayer();
        }
      }

      _isUnavailable = e is VideoUnavailableException;
      _hasError = true;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ⏱️ FAILSAFE: mark as error if controller not ready within timeout
  void _startReadyTimeout(OmniPlaybackController controller) {
    _readyTimeoutTimer?.cancel();
    _readyTimeoutTimer = Timer(_readyTimeoutForSource, () {
      // Refresh only a truly stuck load. If playback already advanced, recreating
      // the player would kill a working video, even when `isReady` lags.
      if (mounted &&
          !controller.isReady &&
          controller.currentPosition <= Duration.zero) {
        refresh();
      }
    });
  }

  // ♻️ PLAYBACK-ERROR RECOVERY
  /// Re-initializes at the last position when the controller flags `hasError` after a
  /// successful init (e.g. a range error during a seek), bounded by [_maxRetries].
  void _onControllerStateChanged() {
    if (!mounted) return;
    final controller = _controller;
    if (controller == null || controller.isDisposed) return;

    if (controller is YouTubeWebViewController && controller.isUnavailable) {
      _readyTimeoutTimer?.cancel();
      if (!_hasError) {
        setState(() {
          _isUnavailable = true;
          _hasError = true;
        });
      }
      return;
    }

    // Ready → cancel the failsafe timeout so it can't refresh a healthy player.
    if (controller.isReady) _readyTimeoutTimer?.cancel();

    // Restore the retry budgets only once playback advances past the last
    // failure: proof the source recovered. A server failing every seek never
    // advances, so [_maxRetries] still bounds the loop.
    if (controller.isReady &&
        !controller.hasError &&
        !_recovering &&
        (_errorRetryCount != 0 || _decoderRetryCount != 0) &&
        controller.currentPosition > _lastErrorPosition + _healthyProgress) {
      _errorRetryCount = 0;
      _decoderRetryCount = 0;
    }

    if (_isLoading || _hasError || _recovering || !controller.hasError) return;
    _recoverFromPlaybackError(controller);
  }

  Future<void> _recoverFromPlaybackError(
    OmniPlaybackController controller,
  ) async {
    _recovering = true;
    _lastErrorPosition = controller.currentPosition;
    // Resume where playback failed; falls back to Duration.zero if unknown.
    _sourceConfig = _sourceConfig.copyWith(
      initialPosition: controller.currentPosition,
    );
    await refresh();
    _recovering = false;
  }

  // 📴 OFF-VIEW RELEASE
  /// Frees the native decoder when the player scrolls fully out of view. Re-inits at the
  /// same position on return ([build]/[_reinitAfterOffView]); the error budget is not touched.
  void releaseForOffView() {
    if (!mounted || _isLoading || _recovering || _releasedOffView) return;
    // Covered by a fullscreen of ours, not scrolled away: releasing here tears
    // down every other player on the page, and they come back seconds later.
    if (widget.globalController?.hasFullScreenPlayer ?? false) return;
    final controller = _controller;
    if (controller == null || controller.isDisposed) return;
    // Resume where it left off; a finished video restarts from zero, not
    // from its end, which would report finished again on return.
    _sourceConfig = _sourceConfig.copyWith(
      initialPosition: controller.isFinished
          ? Duration.zero
          : controller.currentPosition,
    );
    if (!controller.size.isEmpty) _releasedSize = controller.size;
    setState(() {
      controller.removeListener(_onControllerStateChanged);
      _controller = null;
      _releasedOffView = true;
    });
  }

  Future<void> _reinitAfterOffView() async {
    if (!mounted || !_releasedOffView) return;
    _releasedOffView = false;
    await _reinit();
  }

  /// A release is not an error: re-inits without touching [_errorRetryCount].
  Future<void> _reinit() async {
    setState(_resetState);
    await _initializePlayer();
  }

  @override
  void dispose() {
    _readyTimeoutTimer?.cancel();
    _thumbnailStream?.removeListener(_thumbnailListener);
    widget.globalController?.removeListener(_onGlobalControllerChanged);
    _controller?.removeListener(_onControllerStateChanged);
    super.dispose();
  }

  // 🎨 UI BUILD
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = OmniVideoPlayerTheme.of(context)!;
    final aspectRatio = _calculateAspectRatio();

    if (_isLoading) return _buildLoadingView(theme, aspectRatio);

    // Released because scrolled off-screen: show the lightweight loading
    // placeholder (not the error view) and re-initialize on return. Its own
    // path so off-view cycles never consume the error retry budget.
    if (_releasedOffView) {
      return VisibilityDetector(
        key: Key('video_offview_${_sourceConfig.hashCode}'),
        onVisibilityChanged: (info) {
          if (info.visibleFraction > 0.1 && _releasedOffView && !_isLoading) {
            _reinitAfterOffView();
          }
        },
        child: _buildLoadingView(theme, aspectRatio),
      );
    }

    // A null or disposed controller (e.g. after a global release) is
    // re-initialized as soon as it is on screen.
    if (_hasError || _controller == null || _controller!.isDisposed) {
      return VisibilityDetector(
        key: Key('video_visibility_retry_${_sourceConfig.hashCode}'),
        onVisibilityChanged: (info) {
          if (info.visibleFraction > 0.1 &&
              !_isLoading &&
              !_isUnavailable &&
              (_controller == null || _controller!.isDisposed)) {
            debugPrint(
              'OmniVideoPlayer: Re-initializing disposed/error player on visibility',
            );
            // Disposed without an error: released from outside.
            if (!_hasError && _controller != null) {
              _reinit();
            } else {
              refresh();
            }
          }
        },
        child: _buildErrorView(theme),
      );
    }

    final player = widget.buildPlayer(context, _controller!, _thumbnail);
    return _buildWithVolumeSync(player);
  }

  Widget _buildWithVolumeSync(Widget child) {
    final source = widget.configuration.videoSourceConfiguration;

    if (!source.synchronizeMuteAcrossPlayers || _controller == null) {
      return child;
    }

    return GlobalVolumeSynchronizer(
      controller: _controller!,
      preserveInitialVolume: source.hasExplicitVolume,
      child: child,
    );
  }

  /// The normal-mode aspect ratio, or null while it is still unknown: no
  /// [PlayerUIVisibilityOptions.customAspectRatioNormal], no controller size
  /// and no [_releasedSize].
  double? _calculateAspectRatio() {
    final customRatio =
        widget.configuration.playerUIVisibilityOptions.customAspectRatioNormal;

    if (customRatio != null) return customRatio;

    final size = _controller?.size;
    if (size != null && !size.isEmpty) return size.aspectRatio;
    return _releasedSize?.aspectRatio;
  }

  // 🧩 UI COMPONENTS
  Widget _buildLoadingView(
    OmniVideoPlayerThemeData theme,
    double? aspectRatio,
  ) {
    final showThumbnail =
        widget.configuration.playerUIVisibilityOptions.showThumbnailAtStart;

    final hasThumb =
        widget.configuration.customPlayerWidgets.thumbnail != null ||
        _thumbnail != null;
    final guessedRatio = aspectRatio ?? _thumbnailRatio ?? 16 / 9;
    final loader = LoadingSemantics(
      child: widget.configuration.customPlayerWidgets.loadingWidget,
    );

    final placeholder = Stack(
      children: [
        if (showThumbnail && hasThumb)
          Align(
            alignment: Alignment.center,
            child: AspectRatio(
              // A thumbnail is an image: it needs a box even before the real
              // ratio is known.
              aspectRatio: guessedRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(theme.shapes.borderRadius),
                child: VideoPlayerThumbnail(
                  imageProvider:
                      widget.configuration.customPlayerWidgets.thumbnail ??
                      _thumbnail!,
                  fit: widget.configuration.customPlayerWidgets.thumbnailFit,
                  backgroundColor: theme.colors.backgroundThumbnail,
                ),
              ),
            ),
          ),
        if (widget.configuration.playerUIVisibilityOptions.showLoadingWidget)
          Align(
            alignment: Alignment.center,
            // Box the loader against the video only once the ratio is real.
            // Guessing 16/9 letterboxes a full-bleed custom loader on a
            // portrait video; a centred spinner looks the same either way.
            child: aspectRatio == null
                ? loader
                : AspectRatio(
                    aspectRatio: aspectRatio,
                    child: Center(child: loader),
                  ),
          ),
      ],
    );

    // An unbounded height (a ListView) has no space to fill: hold the video's
    // box, guessed until the ratio is real.
    return LayoutBuilder(
      builder: (_, constraints) => constraints.hasBoundedHeight
          ? placeholder
          : AspectRatio(aspectRatio: guessedRatio, child: placeholder),
    );
  }

  Widget _buildErrorView(OmniVideoPlayerThemeData theme) {
    final showError =
        widget.configuration.playerUIVisibilityOptions.showErrorPlaceholder;

    if (!showError) return const SizedBox.shrink();

    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(theme.shapes.borderRadius),
        child:
            widget.configuration.customPlayerWidgets.errorPlaceholder ??
            OmniVideoPlayerErrorView(isUnavailable: _isUnavailable),
      ),
    );
  }

  // 🖼️ THUMBNAIL HELPERS
  Future<ImageProvider<Object>?> _loadThumbnail() async {
    if (!widget.configuration.playerUIVisibilityOptions.showThumbnailAtStart) {
      return null;
    }

    switch (_sourceConfig.videoSourceType) {
      case VideoSourceType.youtube:
        return await YouTubeService().loadYoutubeThumbnail(
          _sourceConfig.videoUrl?.toString(),
        );
      case VideoSourceType.vimeo:
        return _vimeoInfo != null
            ? NetworkImage(_vimeoInfo!.thumbnailUrl)
            : null;
      case VideoSourceType.network:
      case VideoSourceType.asset:
      case VideoSourceType.file:
        return widget.configuration.customPlayerWidgets.thumbnail;
    }
  }
}
