import 'package:omni_video_player/omni_video_player.dart';

enum ParameterGroup { controls }

/// A parameter of the package the configurator lets you change.
sealed class Parameter {
  const Parameter(this.key, this.group);

  /// The parameter's name in the package code.
  final String key;
  final ParameterGroup group;

  Object get defaultValue;

  /// The value saved in JSON, or `null` when it isn't valid.
  Object? decode(Object? json);
}

final class BoolParameter extends Parameter {
  const BoolParameter(super.key, super.group, this.defaultValue);

  @override
  final bool defaultValue;

  @override
  bool? decode(Object? json) => json is bool ? json : null;
}

// Defaults come from the package constructor, never copied by hand.
const _ui = PlayerUIVisibilityOptions();

BoolParameter _control(String key, bool defaultValue) =>
    BoolParameter(key, ParameterGroup.controls, defaultValue);

final List<Parameter> parameters = [
  _control('showSeekBar', _ui.showSeekBar),
  _control('showCurrentTime', _ui.showCurrentTime),
  _control('showDurationTime', _ui.showDurationTime),
  _control('showRemainingTime', _ui.showRemainingTime),
  _control('showLiveIndicator', _ui.showLiveIndicator),
  _control('showLoadingWidget', _ui.showLoadingWidget),
  _control('showSeekingIndicator', _ui.showSeekingIndicator),
  _control('showErrorPlaceholder', _ui.showErrorPlaceholder),
  _control('showReplayButton', _ui.showReplayButton),
  _control('showThumbnailAtStart', _ui.showThumbnailAtStart),
  _control('showVideoBottomControlsBar', _ui.showVideoBottomControlsBar),
  _control(
    'showBottomControlsBarOnEndedFullscreen',
    _ui.showBottomControlsBarOnEndedFullscreen,
  ),
  _control('alwaysShowBottomControlsBar', _ui.alwaysShowBottomControlsBar),
  _control('showBottomControlsBarOnPause', _ui.showBottomControlsBarOnPause),
  _control('showFullScreenButton', _ui.showFullScreenButton),
  _control('showMuteUnMuteButton', _ui.showMuteUnMuteButton),
  _control('showPlayPauseReplayButton', _ui.showPlayPauseReplayButton),
  _control('showSwitchVideoQuality', _ui.showSwitchVideoQuality),
  _control('showSwitchWhenOnlyAuto', _ui.showSwitchWhenOnlyAuto),
  _control('showPlaybackSpeedButton', _ui.showPlaybackSpeedButton),
  _control('showGradientBottomControl', _ui.showGradientBottomControl),
  _control('useSafeAreaForBottomControls', _ui.useSafeAreaForBottomControls),
  _control('showScrubbingThumbnailPreview', _ui.showScrubbingThumbnailPreview),
  _control('enableForwardGesture', _ui.enableForwardGesture),
  _control('enableBackwardGesture', _ui.enableBackwardGesture),
  _control('enableZoom', _ui.enableZoom),
  _control(
    'enableExitFullscreenOnVerticalSwipe',
    _ui.enableExitFullscreenOnVerticalSwipe,
  ),
  _control('enableOrientationLock', _ui.enableOrientationLock),
  _control('fitVideoToBounds', _ui.fitVideoToBounds),
];

Parameter? parameterOf(String key) =>
    parameters.where((p) => p.key == key).firstOrNull;
