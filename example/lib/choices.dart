import 'dart:convert';

import 'package:example/parameters.dart';
import 'package:example/sources.dart';
import 'package:omni_video_player/omni_video_player.dart';

/// The configurator's choices, key → value; a missing key is the default.
class Choices {
  const Choices([this._values = const {}]);

  /// Never throws: an unreadable value takes its default.
  static Choices fromJson(String? json) {
    final Object? decoded;
    try {
      decoded = json == null ? null : jsonDecode(json);
    } on FormatException {
      return const Choices();
    }
    if (decoded is! Map<String, Object?>) return const Choices();
    return Choices({
      for (final MapEntry(:key, :value) in decoded.entries)
        if (_decode(key, value) case final valid?) key: valid,
    });
  }

  /// The valid value for [key], or `null` when the key or the value is unknown.
  static Object? _decode(String key, Object? value) => switch (key) {
    'source' when sourceSamples.any((sample) => sample.id == value) => value,
    _ => parameterOf(key)?.decode(value),
  };

  final Map<String, Object> _values;

  Object? operator [](String key) => _values[key];

  String toJson() => jsonEncode(_values);

  /// With `null` or the parameter's default the key goes back to its default.
  Choices withValue(String key, Object? value) {
    final values = {..._values}..remove(key);
    if (value != null && value != parameterOf(key)?.defaultValue) {
      values[key] = value;
    }
    return Choices(values);
  }

  int differencesFrom(Choices other) => {
    ..._values.keys,
    ...other._values.keys,
  }.where((key) => _values[key] != other._values[key]).length;

  @override
  bool operator ==(Object other) =>
      other is Choices && differencesFrom(other) == 0;

  @override
  int get hashCode => Object.hashAllUnordered(
    _values.entries.map((entry) => Object.hash(entry.key, entry.value)),
  );

  SourceSample get source => sourceSamples.firstWhere(
    (sample) => sample.id == _values['source'],
    orElse: () => sourceSamples.first,
  );

  VideoPlayerConfiguration toConfiguration() => VideoPlayerConfiguration(
    videoSourceConfiguration: source.build(),
    playerUIVisibilityOptions: const PlayerUIVisibilityOptions().copyWith(
      showSeekBar: _bool('showSeekBar'),
      showCurrentTime: _bool('showCurrentTime'),
      showDurationTime: _bool('showDurationTime'),
      showRemainingTime: _bool('showRemainingTime'),
      showLiveIndicator: _bool('showLiveIndicator'),
      showLoadingWidget: _bool('showLoadingWidget'),
      showSeekingIndicator: _bool('showSeekingIndicator'),
      showErrorPlaceholder: _bool('showErrorPlaceholder'),
      showReplayButton: _bool('showReplayButton'),
      showThumbnailAtStart: _bool('showThumbnailAtStart'),
      showVideoBottomControlsBar: _bool('showVideoBottomControlsBar'),
      showBottomControlsBarOnEndedFullscreen: _bool(
        'showBottomControlsBarOnEndedFullscreen',
      ),
      alwaysShowBottomControlsBar: _bool('alwaysShowBottomControlsBar'),
      showBottomControlsBarOnPause: _bool('showBottomControlsBarOnPause'),
      showFullScreenButton: _bool('showFullScreenButton'),
      showMuteUnMuteButton: _bool('showMuteUnMuteButton'),
      showPlayPauseReplayButton: _bool('showPlayPauseReplayButton'),
      showSwitchVideoQuality: _bool('showSwitchVideoQuality'),
      showSwitchWhenOnlyAuto: _bool('showSwitchWhenOnlyAuto'),
      showPlaybackSpeedButton: _bool('showPlaybackSpeedButton'),
      showGradientBottomControl: _bool('showGradientBottomControl'),
      useSafeAreaForBottomControls: _bool('useSafeAreaForBottomControls'),
      showScrubbingThumbnailPreview: _bool('showScrubbingThumbnailPreview'),
      enableForwardGesture: _bool('enableForwardGesture'),
      enableBackwardGesture: _bool('enableBackwardGesture'),
      enableZoom: _bool('enableZoom'),
      enableExitFullscreenOnVerticalSwipe: _bool(
        'enableExitFullscreenOnVerticalSwipe',
      ),
      enableOrientationLock: _bool('enableOrientationLock'),
      fitVideoToBounds: _bool('fitVideoToBounds'),
    ),
  );

  // `null` when unset, so copyWith keeps the package default.
  bool? _bool(String key) => _values[key] as bool?;
}
