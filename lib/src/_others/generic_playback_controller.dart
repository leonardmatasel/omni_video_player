import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/utils/open_fullscreen.dart';
import 'package:video_player/video_player.dart';

import '../controllers/video_playback_controller.dart';

/// Controller for native video playback: global player coordination, mute handling,
/// fullscreen transitions and real-time state updates.
class GenericPlaybackController extends OmniPlaybackController {
  late VideoPlaybackController videoController;

  final VideoPlayerCallbacks callbacks;
  final GlobalKey<OmniVideoPlayerInitializerState> globalKeyPlayer;
  final Map<String, String>? httpHeaders;
  final bool mixWithOthers;

  @override
  final File? file;

  VideoSourceType type;
  Map<OmniVideoQuality, Uri>? qualityUrls;
  @override
  OmniVideoQuality? currentVideoQuality;

  @override
  late final Uri? videoUrl;

  @override
  late final String? videoDataSource;

  @override
  late final bool isLive;

  @override
  final VideoSourceType videoSourceType = VideoSourceType.youtube;

  @override
  final ValueNotifier<Widget?> sharedPlayerNotifier = ValueNotifier(null);

  @override
  final String? videoId = null;

  bool _wasPlayingBeforeSeek = false;
  bool _isFullyVisible = false;

  bool _isSeeking = false;
  // Posizione d'arrivo del seek, letta prima di play(): onSeekEnd la usa.
  Duration? _seekArrival;
  bool _isFullScreen = false;
  bool _hasStarted = false;
  bool _isDisposed = false;

  /// Monotonic token so a newer [seekTo] supersedes an older in-flight one
  /// instead of their async steps interleaving into incoherent state.
  int _seekGeneration = 0;

  /// Guards against re-entrant [switchQuality] while a swap is in flight.
  bool _swappingController = false;
  final GlobalPlaybackController? _globalController;
  double _previousVolume = 1.0;
  bool _isNotifyPending = false;

  Duration _duration = Duration.zero;

  /// The length given by the source, which wins over the native player's.
  final Duration? _knownDuration;

  Timer? _progressTimer;

  void _startProgressTimer() {
    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      // Aggiorna la posizione mostrata mentre il video va, o aspetta il buffer.
      if ((videoController.value.isPlaying || _wasPlayingBeforeSeek) &&
          !isSeeking) {
        notifyListeners();
      }
    });
  }

  void _stopProgressTimer() {
    _progressTimer?.cancel();
    _progressTimer = null;
  }

  // ---------------------------------------------------------------------------
  // CONSTRUCTORS
  // ---------------------------------------------------------------------------

  GenericPlaybackController._(
    this.videoController,
    this.videoUrl,
    this.videoDataSource,
    this.file,
    this.isLive,
    this._globalController,
    Duration initialPosition,
    double? initialVolume,
    double? initialPlaybackSpeed,
    this.callbacks,
    this.type,
    this.qualityUrls,
    this.currentVideoQuality,
    this.globalKeyPlayer,
    this.httpHeaders,
    this.mixWithOthers,
    this._knownDuration,
  ) {
    duration = _knownDuration ?? videoController.value.duration;

    if (initialPosition.inSeconds > 0) {
      seekTo(initialPosition, skipHasPlaybackStarted: true);
    }
    if (initialVolume != null) {
      volume = initialVolume;
    }
    if (initialPlaybackSpeed != null) {
      setPlaybackSpeed(initialPlaybackSpeed);
    }
    _globalController?.registerController(this);
    videoController.addListener(_onControllerUpdate);
  }

  static Future<GenericPlaybackController> create({
    required Uri? videoUrl,
    required String? dataSource,
    required File? file,
    bool isLive = false,
    GlobalPlaybackController? globalController,
    initialPosition = Duration.zero,
    double? initialVolume,
    required double? initialPlaybackSpeed,
    required VideoPlayerCallbacks callbacks,
    required VideoSourceType type,
    Map<OmniVideoQuality, Uri>? qualityUrls,
    OmniVideoQuality? currentVideoQuality,
    required GlobalKey<OmniVideoPlayerInitializerState> globalKeyPlayer,
    Map<String, String>? httpHeaders,
    bool mixWithOthers = false,
    Duration? knownDuration,
  }) async {
    final videoController =
        (type == VideoSourceType.asset && dataSource != null)
        ? VideoPlaybackController.asset(
            dataSource,
            mixWithOthers: mixWithOthers,
          )
        : (type == VideoSourceType.file && file != null)
        ? VideoPlaybackController.file(file, mixWithOthers: mixWithOthers)
        : VideoPlaybackController.uri(
            videoUrl!,
            isLive: isLive,
            mixWithOthers: mixWithOthers,
            httpHeaders: httpHeaders ?? const <String, String>{},
          );

    await videoController.initialize().timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        throw TimeoutException(
          'videoController initialization timed out after 30 seconds',
        );
      },
    );

    return GenericPlaybackController._(
      videoController,
      videoUrl,
      dataSource,
      file,
      isLive,
      globalController,
      initialPosition,
      initialVolume,
      initialPlaybackSpeed,
      callbacks,
      type,
      qualityUrls,
      currentVideoQuality,
      globalKeyPlayer,
      httpHeaders,
      mixWithOthers,
      knownDuration,
    );
  }

  @override
  Future<void> switchQuality(OmniVideoQuality newQuality) async {
    if (currentVideoQuality == null ||
        qualityUrls == null ||
        newQuality == currentVideoQuality) {
      return;
    }

    final newUrl = qualityUrls![newQuality];
    if (newUrl == null) return;

    // Guard against a re-entrant switch racing on [videoController].
    if (_swappingController) return;
    _swappingController = true;
    try {
      final wasPlaying = isPlaying;
      final currentPos = currentPosition;
      // The current volume, not _previousVolume (the unmute-restore value):
      // the new player must keep isMuted and the mute button as they are.
      final currentVolume = videoController.value.volume;

      await pause(useGlobalController: false);

      if (!await _swapVideoController(newUrl, volume: currentVolume)) {
        if (wasPlaying && !_isDisposed) {
          await play(useGlobalController: false);
        }

        return;
      }
      currentVideoQuality = newQuality;

      await seekTo(currentPos);
      if (wasPlaying) await play(useGlobalController: false);

      notifyListeners();
    } finally {
      _swappingController = false;
    }
  }

  /// Replaces the native player with a fresh one on the same [url], at zero.
  /// Returns false if disposed meanwhile or the new player fails to initialize; the old one stays.
  Future<bool> _swapVideoController(Uri url, {required double volume}) async {
    final newController = VideoPlaybackController.uri(
      url,
      isLive: isLive,
      mixWithOthers: mixWithOthers,
      httpHeaders: httpHeaders ?? const <String, String>{},
    );
    try {
      await newController.initialize().timeout(const Duration(seconds: 30));
    } catch (error) {
      unawaited(newController.dispose());
      debugPrint('Player rebuild failed, keeping the current one: $error');

      return false;
    }
    if (_isDisposed) {
      await newController.dispose();

      return false;
    }

    // Swap atomically: detach old, point [videoController] at the new one,
    // then attach — so [_onControllerUpdate] never reads a half-swapped or
    // already-disposed controller.
    final old = videoController;
    final speed = old.value.playbackSpeed;
    old.removeListener(_onControllerUpdate);
    videoController = newController;
    videoController.addListener(_onControllerUpdate);

    sharedPlayerNotifier.value = VideoPlayer(key: GlobalKey(), newController);

    videoController.setVolume(volume);
    // A fresh player starts at 1.0.
    if (speed != 1.0) await newController.setPlaybackSpeed(speed);
    await old.dispose();

    return true;
  }

  /// Whether a replay rebuilds the player instead of seeking to zero.
  /// On Android a seek flush can take tens of seconds on heavy streams; a fresh player skips it.
  static bool get _replayRebuildsPlayer =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void _onControllerUpdate() {
    if (_isDisposed) return;

    if (_isReplaying && videoController.value.isPlaying) _isReplaying = false;

    final effectiveDuration = _knownDuration ?? videoController.value.duration;
    if (duration != effectiveDuration) duration = effectiveDuration;

    if (_isNotifyPending) return;
    _isNotifyPending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed) return;
      _isNotifyPending = false;
      notifyListeners();
    });
  }

  @override
  Future<void> seekTo(Duration position, {skipHasPlaybackStarted = false}) =>
      _seek(
        position,
        skipHasPlaybackStarted: skipHasPlaybackStarted,
        askApp: true,
      );

  /// [askApp] false skips onSeekRequest: the caller already asked the app.
  Future<void> _seek(
    Duration position, {
    required bool skipHasPlaybackStarted,
    required bool askApp,
  }) async {
    // Latest-wins: a newer seekTo supersedes this one so their async steps
    // can't interleave into an incoherent pause/resume.
    final int seekGen = ++_seekGeneration;
    bool superseded() => _isDisposed || seekGen != _seekGeneration;
    _seekArrival = null;

    // Clamp, not return: a target past the end must still clear [isSeeking],
    // or the controls stay frozen.
    if (duration > Duration.zero && position > duration) {
      position = duration;
    }

    if (askApp &&
        callbacks.onSeekRequest != null &&
        !callbacks.onSeekRequest!(position)) {
      isSeeking = false;
      return;
    }

    if (!_isSeeking) {
      wasPlayingBeforeSeek = isPlaying;
    }
    isSeeking = true;

    if (position.inMicroseconds != 0 && !skipHasPlaybackStarted) {
      _hasStarted = true;
    }

    // 1. STOP
    await videoController.pause();
    if (superseded()) return;

    // 2. SEEK
    await videoController.seekTo(position);
    if (superseded()) return;

    // 3. Wait for the seek to land (a condition, not a fixed delay).
    await _waitUntil(
      () =>
          (videoController.value.position - position).abs() <=
              const Duration(milliseconds: 400) &&
          !videoController.value.isBuffering,
      timeout: const Duration(milliseconds: 500),
      step: const Duration(milliseconds: 20),
    );
    if (superseded()) return;

    // 4. RESUME through play() so it honors the single-active-player rule via
    //    the global controller instead of racing it.
    _seekArrival = videoController.value.position;
    if (wasPlayingBeforeSeek && !isFinished) {
      await play();
    } else {
      isSeeking = false;
      notifyListeners();
    }
  }

  /// Waits for the video buffer, then starts playback.
  Future<void> _resume() async {
    if (videoController.value.isBuffering) {
      await _waitForBuffer(videoController);
    }

    await videoController.play();

    isSeeking = false;
    notifyListeners();
    _startProgressTimer();
  }

  /// Polls [condition] every [step] until it holds or [timeout] elapses.
  Future<void> _waitUntil(
    bool Function() condition, {
    Duration timeout = const Duration(seconds: 10),
    Duration step = const Duration(milliseconds: 50),
  }) async {
    var elapsed = Duration.zero;
    while (elapsed < timeout && !condition() && !_isDisposed) {
      await Future.delayed(step);
      elapsed += step;
    }
  }

  /// How long a resume waits for the buffer before starting anyway. Kept short because
  /// [isSeeking] stays true for all of it; ExoPlayer buffers on its own regardless.
  static const _bufferWait = Duration(seconds: 2);

  Future<void> _waitForBuffer(VideoPlayerController controller) => _waitUntil(
    () => !controller.value.isBuffering && controller.value.isInitialized,
    timeout: _bufferWait,
    step: const Duration(milliseconds: 100),
  );

  @override
  Future<void> play({bool useGlobalController = true}) async {
    _hasStarted = true;
    // User intent = playing. This is the source of truth for whether a seek
    // should resume, instead of the momentary (and buffering-unreliable)
    // [isPlaying] read taken at drag start.
    _wasPlayingBeforeSeek = true;

    if (useGlobalController && _globalController != null) {
      return await _globalController.requestPlay(this);
    }

    await _resume();
  }

  @override
  Future<void> pause({bool useGlobalController = true}) async {
    // User intent = paused (see [play]).
    _wasPlayingBeforeSeek = false;

    if (useGlobalController && _globalController != null) {
      return await _globalController.requestPause(controller: this);
    } else {
      await videoController.pause();
    }
    _stopProgressTimer();
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    if (speed <= 0) {
      throw ArgumentError('Playback speed must be greater than 0');
    }

    final bool wasPlaying = isPlaying;

    await videoController.setPlaybackSpeed(speed);

    // Alcuni backend nativi mettono in pausa al cambio di velocita'.
    if (wasPlaying && !videoController.value.isPlaying) {
      await videoController.play();
    }

    notifyListeners();
  }

  bool _isReplaying = false;

  @override
  bool get isReplaying => _isReplaying;

  @override
  Future<void> replay({bool useGlobalController = true}) async {
    _isReplaying = true;
    notifyListeners();

    await pause(useGlobalController: useGlobalController);

    // Same contract as the seek path: a refused zero is no replay, on every
    // platform.
    if (callbacks.onSeekRequest != null &&
        !callbacks.onSeekRequest!(Duration.zero)) {
      _isReplaying = false;
      notifyListeners();

      return;
    }

    final url = qualityUrls?[currentVideoQuality] ?? videoUrl;
    if (_replayRebuildsPlayer && url != null && !_swappingController) {
      _swappingController = true;
      // Rebuilding means an initialize: without this the UI sits on the
      // replay button, frozen, until playback comes back.
      isSeeking = true;
      try {
        if (!await _swapVideoController(
          url,
          volume: videoController.value.volume,
        )) {
          // The rebuild failed: close the window here, or it stays open
          // forever on a player that will never resume.
          _isReplaying = false;

          return;
        }
      } finally {
        _swappingController = false;
        isSeeking = false;
      }
    } else {
      await _seek(Duration.zero, skipHasPlaybackStarted: false, askApp: false);
    }

    await play(useGlobalController: useGlobalController);

    // If the play already landed the window closes here; otherwise
    // [_onControllerUpdate] closes it as soon as the platform reports it.
    if (isPlaying) {
      _isReplaying = false;
      notifyListeners();
    }
  }

  @override
  bool get isDisposed => _isDisposed;

  @override
  Future<void> dispose() async {
    _isReplaying = false;
    _globalController?.unregisterController(this);
    _stopProgressTimer();
    _isDisposed = true;
    super.dispose();

    videoController.removeListener(_onControllerUpdate);

    if (_globalController?.currentVideoPlaying == this) {
      _globalController?.requestPause(controller: this);
    }

    await videoController.dispose();
  }

  // ---------------------------------------------------------------------------
  // GETTERS & SETTERS
  // ---------------------------------------------------------------------------

  @override
  bool get wasPlayingBeforeSeek => _wasPlayingBeforeSeek;

  @override
  set wasPlayingBeforeSeek(bool value) {
    if (isSeeking) return;
    _wasPlayingBeforeSeek = value;
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  /// Returns true if the video is initialized.
  @override
  bool get isReady => videoController.value.isInitialized;

  /// Returns true if the video is currently playing.
  @override
  bool get isPlaying => videoController.value.isPlaying;

  /// Returns true if the video is buffering.
  @override
  bool get isBuffering => videoController.value.isBuffering;

  /// Returns true if an error occurred during video playback.
  @override
  bool get hasError => videoController.value.hasError;

  /// Returns true if the video is muted.
  @override
  bool get isMuted => videoController.value.volume == 0;

  /// Whether a seek operation is currently in progress.
  @override
  bool get isSeeking => _isSeeking;

  /// Whether playback has started at least once.
  @override
  bool get hasStarted => _hasStarted;

  @override
  set isSeeking(bool value) {
    final bool ended = _isSeeking && !value;
    _isSeeking = value;
    final Duration? arrival = _seekArrival;
    _seekArrival = null;
    if (ended) callbacks.onSeekEnd?.call(arrival ?? currentPosition);
    notifyListeners();
  }

  /// Whether the video is currently in fullscreen mode.
  @override
  bool get isFullScreen => _isFullScreen;

  /// Returns the current playback position of the video.
  @override
  Duration get currentPosition => videoController.value.position;

  /// Returns the total duration of the video.
  @override
  Duration get duration => _duration;

  set duration(Duration value) {
    if (isDisposed) return;
    _duration = value;
    notifyListeners();
  }

  /// Returns the rotation correction to be applied to the video.
  @override
  int get rotationCorrection => videoController.value.rotationCorrection;

  /// Returns the resolution size of the video.
  @override
  Size get size => videoController.value.size;

  /// Returns the buffered ranges of the video.
  @override
  List<DurationRange> get buffered => videoController.value.buffered;

  @override
  double get volume => videoController.value.volume;

  @override
  set volume(double value) {
    if (isDisposed) return;
    videoController.setVolume(value);
  }

  /// Toggles mute on or off based on current state.
  @override
  void toggleMute() => isMuted ? unMute() : mute();

  /// Mutes the playback
  @override
  void mute() {
    _previousVolume = videoController.value.volume;
    videoController.setVolume(0);
    _globalController?.setCurrentVolume(0, source: this);
  }

  /// Restores the previous volume level.
  @override
  void unMute() {
    double tmpVolume = _previousVolume == 0 ? 1 : _previousVolume;
    videoController.setVolume(tmpVolume);
    _globalController?.setCurrentVolume(tmpVolume, source: this);
  }

  /// Opens or closes fullscreen playback. Requires a [BuildContext] and a [pageBuilder];
  /// [onToggle] reacts to fullscreen state changes.
  @override
  Future<void> switchFullScreenMode(
    BuildContext context, {
    required Widget Function(BuildContext)? pageBuilder,
    Widget? playerAlreadyBuilt,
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

      // The controller may have been disposed while fullscreen was open (e.g. a
      // playlist advanced to the next video); don't touch its state then.
      if (_isDisposed) return;
      _isFullScreen = false;
      notifyListeners();
      onToggle?.call(false);
    }
  }

  @override
  Map<OmniVideoQuality, Uri>? get videoQualityUrls => qualityUrls;

  @override
  List<OmniVideoQuality>? get availableVideoQualities =>
      qualityUrls?.keys.toList();

  @override
  double get playbackSpeed => videoController.value.playbackSpeed;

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
}
