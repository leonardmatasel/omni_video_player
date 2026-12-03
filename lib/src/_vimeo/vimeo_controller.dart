import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player.dart'
    show OmniVideoPlayerInitializerState;
import 'package:omni_video_player/omni_video_player/controllers/global_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/controllers/omni_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/models/omni_video_quality.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_callbacks.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_configuration.dart';
import 'package:omni_video_player/omni_video_player/models/video_source_configuration.dart';
import 'package:omni_video_player/omni_video_player/models/video_source_type.dart';
import 'package:omni_video_player/src/utils/player_web_view_controller.dart';
import 'package:omni_video_player/src/_core/utils/open_fullscreen.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

class VimeoController extends OmniPlaybackController {
  @override
  final String videoId;
  @override
  final ValueNotifier<Widget?> sharedPlayerNotifier = ValueNotifier(null);
  final VideoPlayerCallbacks callbacks;

  @override
  final String? videoDataSource = null;

  WebViewController? _webViewController;

  bool _isPlaying = false;
  bool _isReady = false;
  Duration _currentPosition = Duration.zero;

  @override
  final Duration duration;
  Timer? _positionTimer;

  /// Failsafe so a dropped `seeked` event can't leave the seek stuck.
  Timer? _seekFallbackTimer;
  @override
  final Size size;

  bool _wasPlayingBeforeSeek = false;

  double _volume = 1;

  bool _isSeeking = false;
  bool _isFullScreen = false;
  bool _hasStarted = false;
  bool _isBuffering = true;
  bool _hasError = false;
  final GlobalPlaybackController? _globalController;
  double _previousVolume = 1.0;

  /// Actions waiting for ready. `cancel` completes them unrun when disposed first.
  final List<({VoidCallback run, VoidCallback cancel})> _onReadyQueue = [];
  GlobalKey<OmniVideoPlayerInitializerState> globalKeyPlayer;
  double _playbackSpeed = 1.0;

  final VideoPlayerConfiguration options;

  /// Runs [action] now, or once the player is ready; completes with it.
  Future<void> _executeOrQueue(FutureOr<void> Function() action) {
    if (_isReady) return Future.sync(action);
    final done = Completer<void>();
    _onReadyQueue.add((
      run: () {
        Future.sync(action)
            .then((_) => done.complete(), onError: done.completeError);
      },
      cancel: () => done.complete(),
    ));
    return done.future;
  }

  VimeoController._(
    this.videoId,
    this._globalController,
    Duration initialPosition,
    double? initialVolume,
    this.duration,
    this.size,
    this.callbacks,
    this.globalKeyPlayer,
    this.options,
  ) {
    _globalController?.registerController(this);
    _executeOrQueue(() {
      seekTo(initialPosition, skipHasPlaybackStarted: true);
      if (initialVolume != null) {
        volume = initialVolume;
      }
    });
  }

  /// Creates and initializes a new [OmniPlaybackController] instance.
  static VimeoController create({
    required String videoId,
    required GlobalPlaybackController? globalController,
    required Duration initialPosition,
    required double? initialVolume,
    required Duration duration,
    required Size size,
    required VideoPlayerCallbacks callbacks,
    required GlobalKey<OmniVideoPlayerInitializerState> globalKeyPlayer,
    required VideoPlayerConfiguration options,
  }) {
    return VimeoController._(
      videoId,
      globalController,
      initialPosition,
      initialVolume,
      duration,
      size,
      callbacks,
      globalKeyPlayer,
      options,
    );
  }

  @override
  bool get wasPlayingBeforeSeek => _wasPlayingBeforeSeek;

  @override
  set wasPlayingBeforeSeek(bool value) {
    if (isSeeking) return;
    _wasPlayingBeforeSeek = value;
    notifyListeners();
  }

  @override
  bool get isLive => false; // doesn't exist on vimeo

  @override
  Uri? get videoUrl => null;

  @override
  VideoSourceType get videoSourceType => VideoSourceType.vimeo;

  @override
  bool get isReady => _isReady;

  set isReady(bool value) {
    _isReady = value;
    if (value) {
      for (final queued in _onReadyQueue) {
        queued.run();
      }
      _onReadyQueue.clear();
    }
    if (value) callbacks.onControllerCreated?.call(this);
    notifyListeners();
  }

  @override
  bool get isPlaying => _isPlaying;

  set isPlaying(bool value) {
    _isPlaying = value;
    notifyListeners();
  }

  @override
  bool get isBuffering => _isBuffering;

  set isBuffering(bool value) {
    _isBuffering = value;
    notifyListeners();
  }

  @override
  bool get hasError => _hasError;

  set hasError(bool value) {
    _hasError = value;
    notifyListeners();
  }

  @override
  bool get isMuted => volume == 0;

  @override
  bool get isSeeking => _isSeeking;

  @override
  set isSeeking(bool value) {
    final bool ended = _isSeeking && !value;
    _isSeeking = value;
    if (!value) _seekFallbackTimer?.cancel();
    if (ended) callbacks.onSeekEnd?.call(currentPosition);
    notifyListeners();
  }

  @override
  bool get hasStarted => _hasStarted;
  set hasStarted(bool value) {
    _hasStarted = value;
    notifyListeners();
  }

  @override
  bool get isFullScreen => _isFullScreen;

  @override
  Duration get currentPosition => _currentPosition;

  set currentPosition(Duration value) {
    _currentPosition = value;
    notifyListeners();
  }

  @override
  int get rotationCorrection => 0;

  @override
  List<DurationRange> get buffered => [];

  @override
  Future<void> play({bool useGlobalController = true}) async {
    hasStarted = true;
    await _executeOrQueue(() {
      if (useGlobalController && _globalController != null) {
        return _globalController.requestPlay(this);
      }
      return _evaluate("player.play();");
    });
  }

  @override
  Future<void> pause({bool useGlobalController = true}) async {
    if (useGlobalController && _globalController != null) {
      return await _globalController.requestPause(controller: this);
    } else {
      await _evaluate("player.pause();");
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
    // Vimeo's setVolume() throws outside 0..1, and a 0-100 level can leak in from
    // the shared global volume. Clamp so a stray value can't spin the onError loop.
    final clamped = value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble();
    _volume = clamped;
    _executeOrQueue(() => _evaluate("player.setVolume($clamped);"));
    notifyListeners();
  }

  @override
  void toggleMute() => isMuted ? unMute() : mute();

  @override
  void mute() {
    _previousVolume = _volume;
    _volume = 0;
    _globalController?.setCurrentVolume(0, source: this);
    _executeOrQueue(() => _evaluate("player.setVolume(0);"));
  }

  @override
  void unMute() {
    final restoredVolume = _previousVolume == 0 ? 1.0 : _previousVolume;
    _volume = restoredVolume;
    _globalController?.setCurrentVolume(restoredVolume, source: this);
    _executeOrQueue(() => _evaluate("player.setVolume($restoredVolume);"));
  }

  @override
  Future<void> seekTo(
    Duration position, {
    skipHasPlaybackStarted = false,
  }) async {
    // Clamp to the known duration so a seek past the end still completes.
    if (duration > Duration.zero && position > duration) {
      position = duration;
    }

    // Write the field directly: the public setter no-ops while `isSeeking` is
    // already true (set by the seek bar's onChangeStart), which would leave the
    // resume-after-seek decision stuck at a stale value and the video paused.
    _wasPlayingBeforeSeek = isPlaying;

    if (!skipHasPlaybackStarted) {
      isSeeking = true;
      pause();
    }

    if (position.inMicroseconds != 0 && !skipHasPlaybackStarted) {
      hasStarted = true;
    }

    await _evaluate("player.setCurrentTime(${position.inSeconds});");
    currentPosition = position;

    // Failsafe: if the 'seeked' event never arrives, complete the seek anyway
    // so controls don't stay frozen. Cancelled by the isSeeking setter.
    if (isSeeking) {
      _seekFallbackTimer?.cancel();
      _seekFallbackTimer = Timer(const Duration(seconds: 3), () {
        if (_isDisposed || !isSeeking) return;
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
    required Widget Function(BuildContext)? pageBuilder,
    void Function(bool)? onToggle,
    RouteSettings? routeSettings,
  }) async {
    if (_isFullScreen) {
      Navigator.of(context).maybePop();
    } else {
      _isFullScreen = true;
      notifyListeners();
      onToggle?.call(true);

      await openFullscreen(context, pageBuilder!, routeSettings: routeSettings);

      // Reset only once the route is gone, so system back takes this path too.
      if (_isDisposed) return;
      _isFullScreen = false;
      notifyListeners();
      onToggle?.call(false);
    }
  }

  Future<void> _evaluate(String js) async {
    if (_webViewController == null) return;
    try {
      await _webViewController!.runJavaScript(js);
    } catch (e) {
      debugPrint('Error evaluating JS: $js\n$e');
    }
  }

  DateTime? _lastTickTime;

  void startPositionTimer() {
    _positionTimer?.cancel();
    _lastTickTime = DateTime.now();

    _positionTimer = Timer.periodic(Duration(milliseconds: 500), (_) {
      if (_isPlaying) {
        final now = DateTime.now();
        final elapsed = now.difference(_lastTickTime!);
        _lastTickTime = now;

        // Only smooth the gaps BETWEEN real `timeupdate` events, scaled by the
        // playback speed. [updatePositionFromPlayer] re-anchors to the real
        // player position so this estimate can't drift.
        final newPosition = _currentPosition + elapsed * _playbackSpeed;

        if (newPosition > duration) {
          _currentPosition = duration;
          _positionTimer?.cancel();
          pause();
        } else {
          _currentPosition = newPosition;
        }

        notifyListeners();
      }
    });
  }

  /// Anchors [currentPosition] to the real position reported by Vimeo's
  /// `timeupdate` event, correcting any drift from the between-updates
  /// estimator in [startPositionTimer].
  void updatePositionFromPlayer(double seconds) {
    if (_isDisposed) return;
    _lastTickTime = DateTime.now();
    final pos = Duration(milliseconds: (seconds * 1000).round());
    _currentPosition = pos > duration ? duration : pos;
    notifyListeners();
  }

  void stopPositionTimer() {
    _positionTimer?.cancel();
  }

  /// Handles a `{key, data}` event sent by the embedded Vimeo player.
  void handleBridgeMessage(String message) {
    debugPrint('Vimeo event: $message');
    final event = jsonDecode(message) as Map<String, dynamic>;
    switch (event['key']) {
      // Real playback position from the `timeupdate` event, not a wall-clock estimate.
      case 'onTime':
        final seconds = event['data'];
        if (seconds is num) {
          updatePositionFromPlayer(seconds.toDouble());
        }
        break;
      case 'onReady':
        // Setting isReady=true drains the action queue, which executes any
        // mute/play calls that were made before the WebView was ready
        // (e.g. from autoMuteOnStart + autoPlay via _handleVisibilityChanged).
        isReady = true;
        break;
      case 'onPlay':
        isPlaying = true;
        startPositionTimer();
        break;
      case 'onPause':
        isPlaying = false;
        stopPositionTimer();
        break;
      case 'onFinish':
        isPlaying = false;
        isSeeking = false;
        // Snap to the exact end so isFinished is reliably true even though
        // timeupdate anchors position to ~duration-ε.
        currentPosition = duration;
        stopPositionTimer();
        break;
      case 'onSeek':
        isSeeking = false;
        if (wasPlayingBeforeSeek && !isFinished) {
          isPlaying = true;
          play();
        }
        break;
      case 'onError':
        options.globalKeyInitializer.currentState?.refresh();
        hasError = true;
        break;
    }
  }

  void setWebViewController(WebViewController? controller) {
    _webViewController = controller;
  }

  @override
  bool get isDisposed => _isDisposed;

  bool _isDisposed = false;

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    // Queued actions never run on a disposed player; their futures still complete.
    for (final queued in _onReadyQueue) {
      queued.cancel();
    }
    _onReadyQueue.clear();
    _globalController?.unregisterController(this);
    _positionTimer?.cancel();
    _seekFallbackTimer?.cancel();
    super.dispose();
    await unloadPlayerWebView(_webViewController);
  }

  @override
  Map<OmniVideoQuality, Uri>? get videoQualityUrls => null;

  @override
  OmniVideoQuality? get currentVideoQuality => null;

  @override
  Future<void> switchQuality(OmniVideoQuality quality) {
    throw UnimplementedError();
  }

  @override
  List<OmniVideoQuality>? get availableVideoQualities => null;

  @override
  void loadVideoSource(VideoSourceConfiguration videoSourceConfiguration) {
    globalKeyPlayer.currentState?.refresh(
      videoSourceConfiguration: videoSourceConfiguration,
    );
  }

  @override
  double get playbackSpeed => _playbackSpeed;

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    if (speed <= 0) {
      throw ArgumentError('Playback speed must be greater than 0');
    }
    _playbackSpeed = speed;
    _evaluate("player.setPlaybackRate($speed);");
    notifyListeners();
  }

  @override
  File? get file => null;
}
