import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player/controllers/global_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/controllers/omni_playback_controller.dart';

/// Keeps an [OmniPlaybackController]'s volume in sync with the global volume of
/// [GlobalPlaybackController] (mute/unmute). Works on the singleton; no setup needed.
class GlobalVolumeSynchronizer extends StatefulWidget {
  final Widget child;
  final OmniPlaybackController controller;

  /// Whether the caller asked for a specific initial volume: when `true` the initial
  /// sync is skipped, so it survives, and later shared-volume changes are still followed.
  final bool preserveInitialVolume;

  const GlobalVolumeSynchronizer({
    super.key,
    required this.child,
    required this.controller,
    required this.preserveInitialVolume,
  });

  @override
  State<GlobalVolumeSynchronizer> createState() =>
      _GlobalVolumeSynchronizerState();
}

class _GlobalVolumeSynchronizerState extends State<GlobalVolumeSynchronizer> {
  late final GlobalPlaybackController _globalPlaybackController;
  VoidCallback? _listener;
  double? _lastVolume;

  @override
  void initState() {
    super.initState();
    _globalPlaybackController = GlobalPlaybackController();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _initGlobalVolumeSync(),
    );
  }

  @override
  void dispose() {
    _removeListener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;

  void _initGlobalVolumeSync() {
    // Applies the shared volume only when it changed: other notifications
    // (e.g. play) must not overwrite a volume the player set on its own.
    _listener = () {
      final volume = _globalPlaybackController.currentVolume;
      if (volume == _lastVolume) return;
      _lastVolume = volume;
      if (!widget.controller.isDisposed) widget.controller.volume = volume;
    };

    // Initial sync, skipped when the caller asked for a volume.
    if (widget.preserveInitialVolume) {
      _lastVolume = _globalPlaybackController.currentVolume;
    } else {
      _listener!();
    }

    _globalPlaybackController.addListener(_listener!);
  }

  void _removeListener() {
    if (_listener != null) {
      _globalPlaybackController.removeListener(_listener!);
    }
  }
}
