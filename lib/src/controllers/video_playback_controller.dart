import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

/// [VideoPlayerController] subclass that queues commands to the platform and
/// guards against dispose.
class VideoPlaybackController extends VideoPlayerController {
  /// Android is the platform this class bends for: it never takes audio focus,
  /// and its commands have to be spaced out.
  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Whether the controller is still mounted (not yet disposed).
  bool _mounted = true;

  /// Creates a controller from a network [url].
  VideoPlaybackController.uri(
    super.url, {
    bool isLive = false,
    bool mixWithOthers = false,
    super.httpHeaders,
  }) : super.networkUrl(
         // Live HLS and our DASH `data:` manifests carry no extension for
         // ExoPlayer/AVPlayer to infer the format from; progressive mp4 is
         // auto-detected.
         formatHint: isLive
             ? VideoFormat.hls
             : url.data?.mimeType == 'application/dash+xml'
             ? VideoFormat.dash
             : null,
         videoPlayerOptions: _options(mixWithOthers: mixWithOthers),
       );

  /// Creates a controller for an asset video.
  VideoPlaybackController.asset(super.dataSource, {bool mixWithOthers = false})
    : super.asset(videoPlayerOptions: _options(mixWithOthers: mixWithOthers));

  /// Creates a controller for an file video.
  VideoPlaybackController.file(super.file, {bool mixWithOthers = false})
    : super.file(videoPlayerOptions: _options(mixWithOthers: mixWithOthers));

  /// Audio focus is exclusive on Android: whoever takes it makes ExoPlayer
  /// pause every other player, muted or not.
  static VideoPlayerOptions _options({bool mixWithOthers = false}) =>
      VideoPlayerOptions(mixWithOthers: mixWithOthers || _isAndroid);

  /// Breathing room between two platform commands. ExoPlayer drops a `play`
  /// issued on the heels of a `seekTo` — the video rewinds and never resumes.
  /// AVPlayer and the web element don't, so they pay nothing for it.
  static Duration get _commandGap =>
      _isAndroid ? const Duration(milliseconds: 20) : Duration.zero;

  Future<void> _commands = Future<void>.value();

  /// Runs [command] after the queued ones, then waits [_commandGap]. The mounted guard
  /// sits inside the closure, so a command queued on a since-disposed controller does nothing.
  /// No timeout: a platform call that never answers blocks those behind it; only a rebuild recovers.
  Future<void> _enqueue(Future<void> Function() command) {
    final next = _commands.then((_) async {
      if (!_mounted) return;
      await command();
      final gap = _commandGap;
      if (_mounted && gap > Duration.zero) await Future<void>.delayed(gap);
    });
    // A failed command must not wedge the queue for everyone behind it.
    _commands = next.catchError((_) {});

    return next;
  }

  @override
  Future<void> play() => _enqueue(super.play);

  @override
  Future<void> pause() => _enqueue(super.pause);

  /// The seek still waiting its turn, and the future its callers hold.
  Duration? _queuedSeek;
  Future<void>? _queuedSeekResult;

  @override
  Future<void> seekTo(Duration position) {
    // A drag on the progress bar fires a burst of seeks: the one still waiting
    // is replaced rather than queued behind, or playback walks through every
    // intermediate position, always trailing the finger.
    _queuedSeek = position;

    return _queuedSeekResult ??= _enqueue(() {
      final target = _queuedSeek ?? position;
      _queuedSeek = null;
      _queuedSeekResult = null;

      return super.seekTo(target);
    });
  }

  @override
  Future<void> dispose() {
    _mounted = false;
    _queuedSeek = null;
    _queuedSeekResult = null;
    return super.dispose();
  }
}
