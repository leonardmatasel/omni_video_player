import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player/controllers/global_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_callbacks.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_configuration.dart';
import 'package:omni_video_player/omni_video_player/models/video_source_configuration.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';

class WebmVideoWebViewEventHandler {
  final WebmVideoWebViewController controller;
  final VideoPlayerConfiguration configuration;
  final VideoPlayerCallbacks callbacks;

  WebmVideoWebViewEventHandler(
    this.controller,
    this.configuration,
    this.callbacks,
  );

  /// Flips on the first `Ready`: later ones come from `restart()` (`load()`).
  bool _initialized = false;

  // -------------------------------------
  // 🏁 READY / LOADED METADATA
  // -------------------------------------
  Future<void> handleReady(Object? data) async {
    controller.isReady = true;

    // Parsa la durata se arriva dal JS. Per i WebM a loadedmetadata è spesso
    // 0/Infinity/NaN (la durata reale arriva dopo, via PlaybackProgress):
    // non sovrascrivere con un valore non valido, o seek bar/replay impazziscono.
    if (data != null && data is Map<String, dynamic>) {
      final durationSec = data['duration'];
      if (durationSec is num && durationSec.isFinite && durationSec > 0) {
        controller.duration = Duration(
          milliseconds: (durationSec * 1000).toInt(),
        );
      }
    }
    handleVideoSize(data);

    if (_initialized) {
      // load() azzera la velocita': si riapplica quella corrente.
      controller.setPlaybackSpeed(controller.playbackSpeed);
      return;
    }
    _initialized = true;

    // Impostazioni iniziali
    final sourceConfig = configuration.videoSourceConfiguration;
    await _applyInitialSettings(sourceConfig);

    callbacks.onControllerCreated?.call(controller);
  }

  Future<void> _applyInitialSettings(
    VideoSourceConfiguration sourceConfig,
  ) async {
    // Seek iniziale
    if (sourceConfig.initialPosition.inSeconds > 0) {
      await controller.seekTo(
        sourceConfig.initialPosition,
        skipHasPlaybackStarted: true,
      );
    }

    // Volume
    if (sourceConfig.autoMuteOnStart) {
      controller.mute();
    } else {
      // Il volume condiviso vale solo con synchronizeMuteAcrossPlayers e senza initialVolume.
      controller.volume =
          sourceConfig.hasExplicitVolume ||
              !sourceConfig.synchronizeMuteAcrossPlayers
          ? sourceConfig.initialVolume
          : GlobalPlaybackController().currentVolume;
    }

    // Speed
    controller.setPlaybackSpeed(sourceConfig.initialPlaybackSpeed);

    // Autoplay
    // Nota: Su Web/Mobile browser autoplay con audio spesso è bloccato.
    // Il video deve essere mutato o richiedere gesto utente.
    // InAppWebView "mediaPlaybackRequiresUserGesture: false" aiuta molto qui.
    // Fuori schermo parte alla visibilita, come nella vista.
    if (sourceConfig.autoPlay &&
        (controller.isFullyVisible || controller.hasStarted)) {
      controller.play();
    }
  }

  /// Real `videoWidth/videoHeight` from the `Ready` payload; zero or missing
  /// values are ignored.
  void handleVideoSize(Object? data) {
    if (data is! Map) return;
    final width = data['width'];
    final height = data['height'];
    if (width is num && height is num && width > 0 && height > 0) {
      controller.size = Size(width.toDouble(), height.toDouble());
    }
  }

  // -------------------------------------
  // 🎬 STATE CHANGE
  // -------------------------------------

  Future<void> handleStateChange(Object? data) async {
    final status = data.toString();

    switch (status) {
      case 'playing':
        controller.isBuffering = false;
        controller.isPlaying = true;
        controller.hasStarted = true;
        break;

      case 'paused':
        controller.isBuffering = false;
        controller.isPlaying = false;
        break;

      case 'buffering':
        controller.isBuffering = true;
        break;

      case 'ended':
        controller.pause(useGlobalController: false);
        break;
    }
  }

  // -------------------------------------
  // 🕒 PROGRESS UPDATES
  // -------------------------------------

  void handleSeeked() {
    if (controller.isSeeking) {
      controller.isSeeking = false;

      // Ripristina la riproduzione se necessario
      if (controller.wasPlayingBeforeSeek) {
        controller.play(useGlobalController: false);
      }
    }
  }

  void handlePlaybackProgress(Object? data) {
    if (data == null || data is! Map<String, dynamic>) return;

    // Durata prima della posizione: il setter della posizione scarta i valori
    // oltre la durata, e finche' c'e' il segnaposto perderebbe il primo tick.
    final durationSec = data['duration'];
    if (durationSec is num && durationSec.isFinite && durationSec > 0) {
      // Assegna sempre: il setter dedup, e una durata identica al placeholder
      // (un video reale da un secondo) va comunque marcata come nota.
      controller.duration = Duration(
        milliseconds: (durationSec * 1000).toInt(),
      );
    }

    final currentSec = data['currentTime'];
    if (currentSec is num) {
      controller.currentPosition = Duration(
        milliseconds: (currentSec * 1000).toInt(),
      );
    }
  }

  // -------------------------------------
  // ❌ ERROR HANDLING
  // -------------------------------------

  void handleError(Object? data) {
    debugPrint("WebVideo Error: $data");
    controller.hasError = true;
  }
}
