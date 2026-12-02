import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_event_handler.dart';
import 'package:omni_video_player/src/_core/utils/open_fullscreen.dart';
import 'package:video_player/video_player.dart' show DurationRange;

class YouTubeWebViewController extends OmniPlaybackController {
  late final VideoPlayerCallbacks callbacks;
  late final VideoPlayerConfiguration options;

  @override
  final ValueNotifier<Widget?> sharedPlayerNotifier = ValueNotifier(null);

  late final YouTubeWebViewEventHandler _eventHandler;

  // STATES
  bool _hasError = false;
  bool _isReady = false;
  bool _isPlaying = false;
  bool _hasStarted = false;
  bool _isLive = false;
  bool _isSeeking = false;
  bool _isBuffering = false;
  bool _isFullyVisible = false;
  bool _isLoadedVideo = false;

  /// The iframe answered error 100: private, removed or missing video.
  bool isUnavailable = false;
  bool? wasPlayingBeforeGoOnFullScreen;
  Timer? _resizeWindow;

  /// Failsafe so a dropped JS state-change event can't leave the seek stuck. (B4)
  Timer? _seekFallbackTimer;
  // Volume is tracked on a normalised 0.0-1.0 scale (the setter converts to
  // YouTube's 0-100 API). A 0-100 initial here would leak into the shared
  // GlobalPlaybackController and break other players (e.g. Vimeo's
  // player.setVolume() which only accepts 0-1).
  double _volume = 1.0;
  double _previousVolume = 1.0;
  Duration _duration = Duration.zero;
  bool _hasKnownDuration = false;
  double _playbackSpeed = 1.0;
  Duration _currentPosition = Duration.zero;
  OmniVideoQuality? _currentVideoQuality;
  List<OmniVideoQuality>? _availableVideoQualities;
  bool _isFullScreen = false;
  late final String _videoId;
  late final GlobalPlaybackController? _globalController;
  GlobalKey<OmniVideoPlayerInitializerState> globalKeyPlayer;

  InAppWebViewController? _webViewController;
  InAppWebViewController? get webViewController => _webViewController;

  void setWebViewController(InAppWebViewController controller) {
    _webViewController = controller;
    _initJavaScriptHandlers();
  }

  Size _size;

  /// A screen reader can't use YouTube's embed: our controls instead. Read
  /// once, when the view loads: a reader turned on later counts from the next video.
  @override
  late final bool usesNativeCenterControls =
      options.videoSourceConfiguration.youtubeWebView.useNativeControls &&
      !WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .accessibleNavigation;

  @override
  Size get size => _size;

  /// Updated when the real size arrives (oEmbed), so the viewport refits.
  set size(Size value) {
    if (value == _size) return;
    _size = value;
    notifyListeners();
  }

  YouTubeWebViewController({
    required Duration duration,
    required bool isLive,
    required this._size,
    required this.callbacks,
    required this.options,
    required String videoId,
    required GlobalPlaybackController? globalController,
    required this.globalKeyPlayer,
  }) {
    _duration = duration;
    _isLive = isLive;
    _videoId = videoId;
    _globalController = globalController;
    _globalController?.registerController(this);
    _eventHandler = YouTubeWebViewEventHandler(this, options, callbacks);
  }

  factory YouTubeWebViewController.fromVideoId({
    required String videoId,
    required Duration duration,
    required bool isLive,
    required Size size,
    required VideoPlayerCallbacks callbacks,
    required VideoPlayerConfiguration options,
    required GlobalPlaybackController? globalController,
    required GlobalKey<OmniVideoPlayerInitializerState> globalKeyPlayer,
    bool autoPlay = false,
  }) {
    final controller = YouTubeWebViewController(
      callbacks: callbacks,
      options: options,
      duration: duration,
      isLive: isLive,
      size: size,
      videoId: videoId,
      globalController: globalController,
      globalKeyPlayer: globalKeyPlayer,
    );

    return controller;
  }

  Future<void> loadVideoById({required String videoId}) async {
    final loadData = {
      'videoId': videoId,
      'startSeconds': 0,
      'endSeconds': null,
    };
    await webViewController?.evaluateJavascript(
      source: 'loadById(${jsonEncode(loadData)});',
    );
  }

  String get playerId => 'Youtube$hashCode';

  void _initJavaScriptHandlers() {
    webViewController?.addJavaScriptHandler(
      handlerName: 'Ready',
      callback: (_) async {
        if (!_isLoadedVideo) {
          await loadVideoById(videoId: videoId!);
          _isLoadedVideo = true;
          play(useGlobalController: false);
        }
      },
    );
    webViewController?.addJavaScriptHandler(
      handlerName: 'StateChange',
      callback: (args) {
        return _eventHandler.handleStateChange(args.first);
      },
    );
    webViewController?.addJavaScriptHandler(
      handlerName: 'PlayerError',
      callback: (args) => _eventHandler.handleError(args.first),
    );
    webViewController?.addJavaScriptHandler(
      handlerName: 'PlaybackProgress',
      callback: (args) {
        _eventHandler.handlePlaybackProgress(args.first);
      },
    );
    webViewController?.addJavaScriptHandler(
      handlerName: 'PlaybackRateChange',
      callback: (args) {
        _eventHandler.handlePlaybackRateChange(args.first);
      },
    );
    webViewController?.addJavaScriptHandler(
      handlerName: 'PlaybackQualityChange',
      callback: (args) {
        _eventHandler.handlePlaybackQualityChange(args.first);
      },
    );
  }

  @override
  bool get isDisposed => _isDisposed;

  bool _isDisposed = false;

  /// Disposes the resources created by [YoutubePlayerController].
  @override
  Future<void> dispose() async {
    _isDisposed = true;
    _seekFallbackTimer?.cancel();
    _resizeWindow?.cancel();
    _globalController?.unregisterController(this);
    super.dispose();
  }

  Future<void> run(String functionName, {Map<String, dynamic>? data}) async {
    final varArgs = await _prepareData(data);

    if (isDisposed) return;
    return webViewController?.evaluateJavascript(
      source: 'player.$functionName($varArgs);',
    );
  }

  Future<String> runWithResult(
    String functionName, {
    Map<String, dynamic>? data,
  }) async {
    final varArgs = await _prepareData(data);

    // Coerce the JS result to a String: WKWebView's evaluateJavaScript can't
    // bridge a bare number and returns "unsupported type" (result null) on some
    // iOS/simulator builds, which left getDuration unparsed and the player
    // stuck "not ready". A String always bridges.
    final result = await webViewController?.evaluateJavascript(
      source: 'String(player.$functionName($varArgs));',
    );
    return result?.toString() ?? '';
  }

  /// Come [runWithResult], ma per i metodi che tornano un oggetto: il JSON.
  Future<String> runJsonWithResult(String functionName) async {
    final result = await webViewController?.evaluateJavascript(
      source:
          "(function(){try{return JSON.stringify(player.$functionName());}"
          "catch(e){return '';}})();",
    );
    return result?.toString() ?? '';
  }

  Future<void> _evaluate(String js) async {
    if (_webViewController == null) return;
    try {
      await _webViewController!.evaluateJavascript(source: js);
    } catch (e) {
      debugPrint('Error evaluating JS: $js\n$e');
    }
  }

  Future<String> _prepareData(Map<String, dynamic>? data) async {
    return data == null ? '' : jsonEncode(data);
  }

  @override
  Map<OmniVideoQuality, Uri>? get videoQualityUrls => null;

  @override
  List<OmniVideoQuality>? get availableVideoQualities =>
      _availableVideoQualities;

  set availableVideoQualities(List<OmniVideoQuality>? value) {
    _availableVideoQualities = value;
    notifyListeners();
  }

  @override
  OmniVideoQuality? get currentVideoQuality => _currentVideoQuality;
  set currentVideoQuality(OmniVideoQuality? value) {
    _currentVideoQuality = value;
    notifyListeners();
  }

  @override
  Future<void> switchQuality(OmniVideoQuality quality) async {
    debugPrint(
      "Switching quality to $quality: is not available because of the Youtube API. Doc: https://developers.google.com/youtube/iframe_api_reference",
    );
  }

  @override
  bool get isSeeking => _isSeeking;

  @override
  set isSeeking(bool value) {
    _isSeeking = value;
    if (!value) {
      _seekFallbackTimer?.cancel();
      callbacks.onSeekEnd?.call(currentPosition);
    }
    notifyListeners();
  }

  @override
  bool wasPlayingBeforeSeek = false;

  @override
  List<DurationRange> get buffered => [];

  @override
  Duration get currentPosition => _currentPosition;

  set currentPosition(Duration value) {
    if (value > duration) return;
    _currentPosition = value;
    notifyListeners();
  }

  @override
  Duration get duration => _duration;

  /// Assigning marks the duration as known; the constructor's placeholder
  /// bypasses this by writing `_duration` directly.
  set duration(Duration value) {
    _hasKnownDuration = true;
    _duration = value;
    notifyListeners();
  }

  /// `YouTubeWebViewInitializer` seeds a one-second placeholder while the
  /// duration poll runs, and the handler's `play()` sets `hasStarted` before it
  /// resolves. A value-based check cannot tell that placeholder from a real
  /// duration — and it would have to, because the handler stores
  /// `getDuration() - 2`, so a genuine 3s video also measures exactly one
  /// second. Only the assignment knows. (GitHub #84)
  @override
  bool get hasKnownDuration => _hasKnownDuration;

  @override
  bool get hasError => _hasError;

  set hasError(bool value) {
    _hasError = value;
    notifyListeners();
  }

  @override
  bool get hasStarted => _hasStarted;
  set hasStarted(bool value) {
    _hasStarted = value;
    notifyListeners();
  }

  @override
  bool get isBuffering => _isBuffering;
  set isBuffering(bool value) {
    _isBuffering = value;
    notifyListeners();
  }

  @override
  bool get isFullScreen => _isFullScreen;

  set isFullScreen(bool value) {
    _isFullScreen = value;
    notifyListeners();
  }

  @override
  bool get isLive => _isLive;

  set isLive(bool value) {
    _isLive = value;
    notifyListeners();
  }

  @override
  bool get isPlaying => _isPlaying;
  set isPlaying(bool value) {
    _isPlaying = value;
    notifyListeners();
  }

  @override
  bool get isReady => _isReady;
  set isReady(bool value) {
    _isReady = value;
    notifyListeners();
  }

  /// Opaque control surfaces are only needed when WE draw the center
  /// play/pause over the iframe (omni-custom mode), to mask YouTube's paused
  /// branding underneath. In native-controls mode YouTube owns the center, so
  /// our play/replay (shown only at start/end) keeps the normal translucency
  /// like every other player.
  @override
  bool get requiresOpaqueControlButtons => !usesNativeCenterControls;

  @override
  Future<void> pause({bool useGlobalController = true}) async {
    wasPlayingBeforeGoOnFullScreen = null;
    if (useGlobalController && _globalController != null) {
      return await _globalController.requestPause(controller: this);
    } else {
      return run('pauseVideo');
    }
  }

  @override
  Future<void> play({bool useGlobalController = true}) async {
    _hasStarted = true;
    if (useGlobalController && _globalController != null) {
      return await _globalController.requestPlay(this);
    } else {
      return await webViewController?.evaluateJavascript(source: 'play();');
    }
  }

  @override
  int get rotationCorrection => 0;

  @override
  Future<void> seekTo(
    Duration position, {
    skipHasPlaybackStarted = false,
  }) async {
    if (isLive) {
      isSeeking = false;
      return;
    }

    // Clamp instead of bailing out (B5): the old `else` branch left [isSeeking]
    // stuck true (only a later JS event could clear it) and the optimistic
    // [currentPosition] below could exceed the duration.
    if (duration > Duration.zero && position > duration) {
      position = duration;
    }

    wasPlayingBeforeSeek = isPlaying;

    if (!skipHasPlaybackStarted) {
      isSeeking = true;
    }

    if (position.inMicroseconds != 0 && !skipHasPlaybackStarted) {
      hasStarted = true;
    }

    await webViewController?.evaluateJavascript(
      source: 'seekTo(${position.inSeconds}, true);',
    );
    currentPosition = position;

    // Failsafe: if the state-change event that clears the seek never arrives,
    // complete it anyway so controls don't stay frozen. Cancelled by the
    // isSeeking setter. (B4)
    if (isSeeking) {
      _seekFallbackTimer?.cancel();
      _seekFallbackTimer = Timer(const Duration(seconds: 3), () {
        if (isDisposed || !isSeeking) return;
        isSeeking = false;
        if (wasPlayingBeforeSeek && !isFinished) {
          play(useGlobalController: false);
        }
      });
    }
  }

  @override
  Future<void> switchFullScreenMode(
    BuildContext context, {
    required Widget Function(BuildContext p1)? pageBuilder,
    void Function(bool p1)? onToggle,
    RouteSettings? routeSettings,
  }) async {
    if (isFullScreen) {
      Navigator.of(context).maybePop();
    } else {
      ignorePausesWhileResizing();
      isFullScreen = true;
      onToggle?.call(true);

      // FIX LIVE: entering fullscreen can freeze a live stream on the route
      // change. Instead of one blind 500ms play, retry until it actually
      // resumes (bounded) so it self-corrects however long the freeze lasts. (A4)
      if (isLive && wasPlayingBeforeGoOnFullScreen == true) {
        _ensureLivePlayingAfterRouteChange();
      }

      await openFullscreen(
        context,
        pageBuilder!,
        routeSettings: routeSettings,
        onShrink: ignorePausesWhileResizing,
      );

      // Reset only once the route is gone, so system back takes this path too.
      if (isDisposed) return;
      isFullScreen = false;
      onToggle?.call(false);
    }
  }

  /// For 600 ms from the start of a fullscreen growth, a pause YouTube reports
  /// while the WebView resizes doesn't stop a video that was playing.
  void ignorePausesWhileResizing() {
    wasPlayingBeforeGoOnFullScreen = isPlaying;
    _resizeWindow?.cancel();
    _resizeWindow = Timer(
      const Duration(milliseconds: 600),
      () => wasPlayingBeforeGoOnFullScreen = null,
    );
  }

  /// Retries play until a live stream actually resumes after the fullscreen
  /// route change froze it (bounded, condition-checked). (A4)
  Future<void> _ensureLivePlayingAfterRouteChange() async {
    for (var attempt = 0; attempt < 6; attempt++) {
      await Future.delayed(const Duration(milliseconds: 250));
      if (isDisposed || !isFullScreen || isPlaying) return;
      await play(useGlobalController: false);
    }
  }

  @override
  Future<void> replay({bool useGlobalController = true}) async {
    await pause(useGlobalController: useGlobalController);
    await seekTo(Duration.zero);
    await play(useGlobalController: useGlobalController);
  }

  @override
  double get volume => _volume;

  @override
  set volume(double value) {
    if (isDisposed) return;
    final clamped = value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble();
    if (kIsWeb || Platform.isAndroid) {
      _evaluate('player.setVolume(${clamped * 100})');
    }
    // The IFrame boots muted — `'mute': 1` in youtube_webview_player_view.dart,
    // which the autoplay policy requires — and keeps mute as a flag independent
    // of the level, so `setVolume` alone leaves the player silent. Reconciling
    // it here covers every writer at once: initial settings, the volume slider
    // and GlobalVolumeSynchronizer all route through this setter.
    _evaluate(clamped > 0 ? 'player.unMute()' : 'player.mute()');
    _volume = clamped;
    notifyListeners();
  }

  @override
  void toggleMute() => isMuted ? unMute() : mute();

  @override
  bool get isMuted => _volume == 0;

  @override
  void mute() {
    _previousVolume = _volume;
    volume = 0;
    run('mute');
    _globalController?.setCurrentVolume(volume, source: this);
  }

  @override
  void unMute() {
    volume = _previousVolume == 0 ? 1 : _previousVolume;
    run('unMute');
    _globalController?.setCurrentVolume(volume, source: this);
  }

  @override
  String? get videoDataSource => null;

  @override
  String? get videoId => _videoId;

  @override
  VideoSourceType get videoSourceType => VideoSourceType.youtube;

  @override
  Uri? get videoUrl => null;

  @override
  double get playbackSpeed => _playbackSpeed;

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    if (speed <= 0) {
      throw ArgumentError('Playback speed must be greater than 0');
    }
    _playbackSpeed = speed;
    _evaluate('player.setPlaybackRate($speed);');
    notifyListeners();
  }

  @override
  void loadVideoSource(VideoSourceConfiguration videoSourceConfiguration) {
    globalKeyPlayer.currentState?.refresh(
      videoSourceConfiguration: videoSourceConfiguration,
    );
  }

  @override
  bool get isFullyVisible => _isFullyVisible;

  @override
  set isFullyVisible(bool value) {
    _isFullyVisible = value;
    notifyListeners();
  }

  @override
  File? get file => null;
}
