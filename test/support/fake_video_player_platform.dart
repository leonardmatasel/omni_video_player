import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

/// A stand-in for the `video_player` backend that records every platform call,
/// so a test can assert the order the player really issues them in.
class FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  FakeVideoPlayerPlatform({
    this.seekLatency = const Duration(milliseconds: 30),
    this.size = const Size(640, 360),
  });

  /// The video size the players report once initialized.
  final Size size;

  /// Leaves the next players loading: `initialized` never arrives.
  bool holdInitialized = false;

  /// How long a seek takes to answer. This is the command Android drops a
  /// `play` behind, so nothing interesting happens when it is instant.
  final Duration seekLatency;

  /// Makes the next `play` fail, the way a dead platform side would.
  bool failPlay = false;

  /// Makes the next players fail `initialize()` with a platform error.
  bool failInit = false;

  /// Calls in completion order: `create`, `play`, `pause`, `seek:<ms>`,
  /// `dispose`.
  final List<String> calls = <String>[];

  /// Speeds set on any player, in order.
  final List<double> speeds = <double>[];

  /// The `formatHint` of each player created, in creation order.
  final List<VideoFormat?> formats = <VideoFormat?>[];

  final List<StreamController<VideoEvent>> _events =
      <StreamController<VideoEvent>>[];
  final List<StreamController<VideoEvent>> _held =
      <StreamController<VideoEvent>>[];
  final Map<int, StreamController<VideoEvent>> _eventsById =
      <int, StreamController<VideoEvent>>{};
  final Map<int, Duration> _positionById = <int, Duration>{};
  int _nextPlayerId = 0;

  static const _duration = Duration(seconds: 10);

  /// Reports that [playerId] started buffering; it never reports the end.
  void sendBufferingStart(int playerId) {
    _eventsById[playerId]!.add(
      VideoEvent(eventType: VideoEventType.bufferingStart),
    );
  }

  /// Lets the held players finish their `initialize()`.
  void releaseInitialized() {
    for (final events in _held) {
      events.add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: _duration,
          size: size,
        ),
      );
    }
    _held.clear();
  }

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    calls.add('create');
    formats.add(options.dataSource.formatHint);

    return _nextPlayerId++;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    // `initialized` has to be emitted from onListen: sent any earlier there is
    // nobody subscribed yet, and initialize() waits forever.
    late StreamController<VideoEvent> events;
    events = StreamController<VideoEvent>(
      onListen: () {
        if (holdInitialized) {
          _held.add(events);
          return;
        }
        if (failInit) {
          events.addError(
            PlatformException(code: 'init-failed', message: 'boom'),
          );
          return;
        }
        events.add(
          VideoEvent(
            eventType: VideoEventType.initialized,
            duration: _duration,
            size: size,
          ),
        );
      },
    );
    _events.add(events);
    _eventsById[playerId] = events;

    return events.stream;
  }

  @override
  Future<void> play(int playerId) async {
    if (failPlay) throw StateError('play failed');
    calls.add('play');
    // Playing from the end reports completion, as the platform does.
    if ((_positionById[playerId] ?? Duration.zero) >= _duration) {
      _eventsById[playerId]!.add(
        VideoEvent(eventType: VideoEventType.completed),
      );
    }
  }

  @override
  Future<void> pause(int playerId) async => calls.add('pause');

  @override
  Future<void> seekTo(int playerId, Duration position) async {
    await Future<void>.delayed(seekLatency);
    calls.add('seek:${position.inMilliseconds}');
    _positionById[playerId] = position;
  }

  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;

  @override
  Future<void> dispose(int playerId) async => calls.add('dispose');

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async =>
      speeds.add(speed);

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Widget buildView(int playerId) => const SizedBox.shrink();

  /// Closes the event streams handed out to the players.
  void close() {
    for (final events in _events) {
      events.close();
    }
    _events.clear();
    _eventsById.clear();
  }
}
