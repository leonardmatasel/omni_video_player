import 'package:flutter/foundation.dart';
import 'package:omni_video_player/omni_video_player/controllers/omni_playback_controller.dart';
import 'package:synchronized/synchronized.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:volume_controller/volume_controller.dart';

/// Manages global video-player behavior using Provider.
/// Ensures a single active playback, consistent audio, and wakelock control.
class GlobalPlaybackController extends ChangeNotifier {
  static final GlobalPlaybackController _instance =
      GlobalPlaybackController._internal();

  factory GlobalPlaybackController() => _instance;

  final Lock _lock = Lock();
  double _previousVolumeValue = 1.0;

  OmniPlaybackController? _currentVideoPlaying;
  double _currentVolume = 1.0;

  /// A list of all active controllers to manage resources globally.
  final List<OmniPlaybackController> _allControllers = [];

  OmniPlaybackController? get currentVideoPlaying => _currentVideoPlaying;
  double get currentVolume => _currentVolume;
  bool get isMute => _currentVolume == 0;

  GlobalPlaybackController._internal() {
    _initVolumeListener();
  }

  /// Registers a controller to be tracked globally.
  ///
  /// Also subscribes [_syncWakelock] to the controller's own
  /// `notifyListeners()`, which is what makes the wakelock react to state the
  /// global controller doesn't drive itself — a fullscreen toggle, or
  /// `isPlaying` flipping true later once a WebView backend's async `play()`
  /// call actually lands.
  void registerController(OmniPlaybackController controller) {
    if (!_allControllers.contains(controller)) {
      _allControllers.add(controller);
      controller.addListener(_syncWakelock);
    }
  }

  /// Unregisters a controller from global tracking.
  ///
  /// Re-evaluates the wakelock on the way out: a player is normally disposed
  /// directly by its widget, without passing through [requestPause], so this is
  /// the only chance to release a wakelock the departing player was the last one
  /// to deserve.
  void unregisterController(OmniPlaybackController controller) {
    controller.removeListener(_syncWakelock);
    _allControllers.remove(controller);
    _syncWakelock();
  }

  /// Whether one of the tracked players is showing fullscreen.
  ///
  /// A fullscreen covers the page, so the players behind it read as invisible:
  /// this tells them apart from a player actually scrolled off-screen.
  bool get hasFullScreenPlayer =>
      _allControllers.any((controller) => controller.isFullScreen);

  /// Releases all resources by disposing of all tracked controllers.
  /// Useful for handling "NO_MEMORY" or "CodecException" errors on Android.
  Future<void> releaseAllResources() async {
    // Clearing the current player inside the lock is what keeps dispose() away
    // from requestPause(), which takes this same non-reentrant lock.
    final controllersToDispose = await _lock.synchronized(() {
      final toDispose = List<OmniPlaybackController>.from(_allControllers);
      _allControllers.clear();
      _currentVideoPlaying = null;
      return toDispose;
    });

    // Awaited, and outside the lock: the native decoder only comes back when
    // dispose() completes, and callers release to hand it to something else.
    for (final controller in controllersToDispose) {
      try {
        await controller.dispose();
      } catch (e) {
        debugPrint('Error during forced dispose: $e');
      }
    }

    await _syncWakelock();
    notifyListeners();
  }

  Future<void> _initVolumeListener() async {
    _previousVolumeValue = await VolumeController.instance.getVolume();

    VolumeController.instance.addListener(handleSystemVolume);
  }

  /// Applies a change of the device volume to the shared volume.
  ///
  /// Public only for tests: the platform listener is the sole caller.
  @visibleForTesting
  Future<void> handleSystemVolume(double volume) async {
    if (volume == 0) {
      setCurrentVolume(0);
    } else if (volume > _previousVolumeValue) {
      final wasSilent = isMute;
      setCurrentVolume(1);
      if (wasSilent) await _keepLastStartedAudible();
    }
    _previousVolumeValue = volume;
  }

  /// Leaves audible only the last player started among those still playing;
  /// the others, which played muted while the volume was at zero, are paused.
  Future<void> _keepLastStartedAudible() async {
    await _lock.synchronized(() async {
      final playing = _allControllers
          .where((c) => c.isPlaying && !c.isDisposed && !c.isMuted)
          .toList();
      if (playing.isEmpty) return;

      final keeper = playing.last;
      for (final player in playing) {
        if (player == keeper) continue;
        await player
            .pause(useGlobalController: false)
            .catchError((e) => debugPrint('Failed to pause muted player: $e'));
      }
      _currentVideoPlaying = keeper;

      await _syncWakelock();
      notifyListeners();
    });
  }

  @override
  void dispose() {
    VolumeController.instance.removeListener();
    super.dispose();
  }

  /// Records the shared volume level, and — when [source] is given — lets that
  /// player enter or leave exclusivity according to its new volume.
  ///
  /// The exclusivity update runs unawaited, because this method is `void` and
  /// its callers are the synchronous `mute()`/`unMute()`. The cost is that while
  /// another operation holds the lock, [currentVideoPlaying] settles a moment
  /// after `mute()` returns rather than immediately.
  void setCurrentVolume(double volume, {OmniPlaybackController? source}) {
    _currentVolume = volume;
    notifyListeners();
    if (source != null) {
      handleVolumeChanged(source).catchError(
        (e) =>
            debugPrint('Failed to update exclusivity after volume change: $e'),
      );
    }
  }

  /// Plays a controller, pausing the current player first.
  ///
  /// Exclusivity protects the device's audio, so it applies only among audible
  /// players: a muted one starts without pausing anyone and never becomes
  /// [currentVideoPlaying], which is what lets a screen full of muted loops
  /// animate together.
  ///
  /// Except on Android, where it protects the hardware decoders too: they are
  /// few, shared with the camera and with every other app, and a wall of muted
  /// loops exhausts them. There one player plays at a time, muted or not.
  ///
  /// The volume is deliberately untouched here. Forcing an unmute on this path
  /// made a player created with `initialVolume: 0` audible; keeping the volume
  /// is [GlobalVolumeSynchronizer]'s job.
  Future<void> requestPlay(OmniPlaybackController controller) async {
    await _lock.synchronized(() async {
      _moveToLastStarted(controller);
      if (controller.isMuted && !_mutedPlayersAreExclusive) {
        await controller.play(useGlobalController: false);
        await _syncWakelock();
        return;
      }

      await _claimExclusivity(controller);
      await controller.play(useGlobalController: false);

      await _syncWakelock();
      notifyListeners();
    });
  }

  /// Moves [controller] last in [_allControllers], which is kept in start order.
  void _moveToLastStarted(OmniPlaybackController controller) {
    if (_allControllers.remove(controller)) _allControllers.add(controller);
  }

  /// Whether a muted player takes part in exclusivity: only on Android, where
  /// the scarce resource is the hardware decoder and not the audio.
  static bool get _mutedPlayersAreExclusive =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Hands exclusivity to [controller], pausing whoever held it.
  ///
  /// Caller must already hold [_lock].
  Future<void> _claimExclusivity(OmniPlaybackController controller) async {
    if (_currentVideoPlaying != null && _currentVideoPlaying != controller) {
      await _currentVideoPlaying!
          .pause(useGlobalController: false)
          .catchError((e) => debugPrint('Failed to pause previous player: $e'));
    }
    _currentVideoPlaying = controller;
  }

  /// Moves [controller] in or out of exclusivity after its volume changed.
  ///
  /// Audibility is evaluated when it matters, not fixed at construction: a
  /// player the user unmutes mid-playback joins exclusivity and pauses the
  /// current audible one, and muting the current player releases it without
  /// stopping it, except on Android where it keeps the slot.
  Future<void> handleVolumeChanged(OmniPlaybackController controller) async {
    await _lock.synchronized(() async {
      if (controller.isMuted) {
        if (_currentVideoPlaying != controller) return;
        if (!_mutedPlayersAreExclusive) _currentVideoPlaying = null;
      } else {
        if (_currentVideoPlaying == controller) return;
        await _claimExclusivity(controller);
      }

      await _syncWakelock();
      notifyListeners();
    });
  }

  /// Memoised so [_syncWakelock] only touches the platform channel on a real
  /// transition — every registered controller notifies on each position
  /// update, and without this the wakelock listener would hammer the channel
  /// on every frame instead of once per play/pause/mute/fullscreen change.
  bool _wakelockHeld = false;

  /// Keeps the wakelock on while some player deserves to hold the screen awake.
  ///
  /// Audible players do, and so do fullscreen ones — muting a video you are
  /// watching full screen should not let the display go to sleep. A wall of
  /// decorative muted loops does not.
  ///
  /// Best-effort: a platform that refuses the wakelock must not take playback
  /// down with it.
  Future<void> _syncWakelock() async {
    final shouldHold = _allControllers.any(
      (c) => !c.isDisposed && c.isPlaying && (!c.isMuted || c.isFullScreen),
    );
    if (shouldHold == _wakelockHeld) return;
    _wakelockHeld = shouldHold;
    await (shouldHold ? WakelockPlus.enable() : WakelockPlus.disable())
        .catchError((e) => debugPrint('Failed to update wakelock: $e'));
  }

  /// Pauses [controller], or the current player when omitted, and releases the
  /// wakelock if nobody else needs it.
  Future<void> requestPause({OmniPlaybackController? controller}) async {
    await _lock.synchronized(() async {
      final player = controller ?? _currentVideoPlaying;

      await player?.pause(useGlobalController: false);
      if (player == _currentVideoPlaying) _currentVideoPlaying = null;
      await _syncWakelock();
      notifyListeners();
    });
  }
}
