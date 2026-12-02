import 'package:example/sources.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player.dart';

enum ParameterGroup { video, controls, screen, colors }

enum AppPlatform { android, ios, web }

AppPlatform currentPlatform() => kIsWeb
    ? AppPlatform.web
    : defaultTargetPlatform == TargetPlatform.iOS
    ? AppPlatform.ios
    : AppPlatform.android;

/// Why a parameter does nothing for a source on a platform.
enum Unavailable {
  noQualities,
  vimeoPreferredOnly,
  onlyYoutube,
  webEmbed,
  noEffectOnAndroid,
  onlyLinks,
  webDoesNotTurn,
}

// On the web YouTube and Vimeo are iframes (omni_video_player_manager.dart):
// only these reach them, the rest needs the package's own player.
const _webEmbedKeys = {
  'autoPlay',
  'autoMuteOnStart',
  'videoFit',
  'customAspectRatioNormal',
  'enableBackgroundOverlayClip',
  'shapes.borderRadius',
  'backdrop.backgroundColor',
  'backdrop.alpha',
};

/// A parameter of the package the configurator lets you change.
sealed class Parameter {
  const Parameter(this.key, this.group);

  /// The parameter's name in the package code.
  final String key;
  final ParameterGroup group;

  /// `null` when the package leaves the field unset: the UI shows «Default».
  Object? get defaultValue;

  /// The value saved in JSON, or `null` when it isn't valid.
  Object? decode(Object? json);

  Object toJson(Object value) => value;

  /// The key of the list parameter whose chosen values limit this one's.
  String? get within => null;

  /// [value] as Dart source; a list's elements one by one.
  String dart(Object value) => switch (value) {
    Duration(inMilliseconds: final ms) =>
      ms % 1000 == 0
          ? 'Duration(seconds: ${ms ~/ 1000})'
          : 'Duration(milliseconds: $ms)',
    final Color color => 'Color(0x${argbHex(color)})',
    // Type names by hand: runtimeType is minified on the web.
    final BoxFit fit => 'BoxFit.${fit.name}',
    final Orientation orientation => 'Orientation.${orientation.name}',
    final DeviceOrientation orientation =>
      'DeviceOrientation.${orientation.name}',
    final OmniVideoQuality quality => 'OmniVideoQuality.${quality.name}',
    _ => '$value',
  };

  /// Whether it works for the source on at least one platform.
  bool worksOnSomePlatform(SourceKind source) =>
      AppPlatform.values.any((on) => unavailableFor(source, on) == null);

  /// `null` where the parameter works, else why it does nothing.
  Unavailable? unavailableFor(SourceKind source, AppPlatform platform) {
    final web = platform == AppPlatform.web;
    final embedded = web && (source.isYoutube || source == SourceKind.vimeo);
    // The web YouTube player also takes the start position.
    final reachesEmbed =
        _webEmbedKeys.contains(key) ||
        (key == 'initialPosition' && source.isYoutube);
    return switch (key) {
      _ when embedded && !reachesEmbed => Unavailable.webEmbed,
      'availableQualities' when source == SourceKind.vimeo =>
        Unavailable.vimeoPreferredOnly,
      'availableQualities' || 'preferredQualities' => switch (source) {
        SourceKind.hls || SourceKind.vimeo || SourceKind.youtube => null,
        _ => Unavailable.noQualities,
      },
      _ when key.startsWith('youtubeWebView.') && !source.isYoutube =>
        Unavailable.onlyYoutube,
      // Android always mixes; only the network player passes the flag.
      'mixWithOthers' when platform == AppPlatform.android =>
        Unavailable.noEffectOnAndroid,
      'mixWithOthers'
          when source != SourceKind.network && source != SourceKind.hls =>
        Unavailable.onlyLinks,
      'enableOrientationLock' ||
      'fullscreenOrientation' ||
      'restoreOrientationsAfterFullscreen' when web =>
        Unavailable.webDoesNotTurn,
      _ => null,
    };
  }
}

final class BoolParameter extends Parameter {
  const BoolParameter(super.key, super.group, this.defaultValue);

  @override
  final bool defaultValue;

  @override
  bool? decode(Object? json) => json is bool ? json : null;
}

/// A number on a slider from [min] to [max] in [divisions] steps.
final class DoubleParameter extends Parameter {
  const DoubleParameter(
    super.key,
    super.group,
    this.defaultValue, {
    required this.unsetValue,
    required this.min,
    required this.max,
    required this.divisions,
  });

  @override
  final double? defaultValue;

  /// Where the slider stands while the value is unset.
  final double unsetValue;
  final double min;
  final double max;
  final int divisions;

  /// The slider value on its nearest step, without float noise.
  double snap(double value) {
    final step = ((value - min) / (max - min) * divisions).round();
    return min + (max - min) * step / divisions;
  }

  @override
  double? decode(Object? json) =>
      json is num && json >= min && json <= max ? json.toDouble() : null;
}

/// A duration on a slider of whole seconds; milliseconds in JSON.
final class DurationParameter extends Parameter {
  const DurationParameter(
    super.key,
    super.group,
    this.defaultValue, {
    required this.minSeconds,
    required this.maxSeconds,
  });

  @override
  final Duration defaultValue;
  final int minSeconds;
  final int maxSeconds;

  @override
  Duration? decode(Object? json) =>
      json is int && json >= minSeconds * 1000 && json <= maxSeconds * 1000
      ? Duration(milliseconds: json)
      : null;

  @override
  Object toJson(Object value) => (value as Duration).inMilliseconds;
}

/// A whole number on a slider from [min] to [max].
final class IntParameter extends Parameter {
  const IntParameter(
    super.key,
    super.group,
    this.defaultValue, {
    required this.min,
    required this.max,
  });

  @override
  final int defaultValue;
  final int min;
  final int max;

  @override
  int? decode(Object? json) =>
      json is int && json >= min && json <= max ? json : null;
}

/// An aspect ratio among [ratios], or unset; a `double` in JSON.
final class RatioParameter extends Parameter {
  const RatioParameter(super.key, super.group);

  static const ratios = {
    '16:9': 16 / 9,
    '4:3': 4 / 3,
    '1:1': 1.0,
    '9:16': 9 / 16,
  };

  @override
  double? get defaultValue => null;

  @override
  double? decode(Object? json) =>
      ratios.values.where((r) => r == json).firstOrNull;

  @override
  String dart(Object value) => ratios.entries
      .firstWhere((ratio) => ratio.value == value)
      .key
      .replaceFirst(':', ' / ');
}

String argbHex(Color color) =>
    color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();

/// The fixed colors the dots offer; the names are in `Strings.colorNames`.
const palette = [
  Color(0xFFFFFFFF),
  Color(0xFF000000),
  Color(0xFF2196F3),
  Color(0xFFF44336),
  Color(0xFFFF9800),
  Color(0xFFFFEB3B),
  Color(0xFF4CAF50),
  Color(0xFF9C27B0),
];

/// A color of the [palette]; an ARGB integer in JSON.
final class ColorParameter extends Parameter {
  const ColorParameter(String key, this.defaultValue)
    : super(key, ParameterGroup.colors);

  @override
  final Color? defaultValue;

  @override
  Color? decode(Object? json) =>
      palette.where((c) => c.toARGB32() == json).firstOrNull;

  @override
  Object toJson(Object value) => (value as Color).toARGB32();
}

/// One of [options], from a menu; an enum is saved by its `name`.
final class OptionParameter<T extends Object> extends Parameter {
  const OptionParameter(
    super.key,
    super.group,
    this.defaultValue,
    this.options, {
    this.within,
  });

  /// `null` when the package leaves it unset: the menu offers «Default».
  @override
  final T? defaultValue;
  final List<T> options;

  @override
  final String? within;

  @override
  T? decode(Object? json) => _option(options, json);

  @override
  Object toJson(Object value) => _optionJson(value);
}

/// Some of [options], never none, kept in the order of [options].
final class ListParameter<T extends Object> extends Parameter {
  const ListParameter(
    super.key,
    super.group,
    this.defaultValue,
    this.options, {
    this.within,
  });

  @override
  final List<T>? defaultValue;
  final List<T> options;

  @override
  final String? within;

  /// [current] with [option] added or taken out; built here to keep `List<T>`.
  List<T> toggle(List<Object> current, Object option) => [
    for (final o in options)
      if (o == option ? !current.contains(o) : current.contains(o)) o,
  ];

  @override
  List<T>? decode(Object? json) {
    if (json is! List || json.isEmpty) return null;
    final values = <T>[];
    for (final element in json) {
      final value = _option(options, element);
      if (value == null) return null;
      values.add(value);
    }
    return values;
  }

  @override
  Object toJson(Object value) => [
    for (final o in value as List) _optionJson(o),
  ];
}

Object _optionJson(Object option) => option is Enum ? option.name : option;

T? _option<T extends Object>(List<T> options, Object? json) =>
    options.where((o) => _optionJson(o) == json).firstOrNull;

// Defaults come from the package constructors, never copied by hand.
const _ui = PlayerUIVisibilityOptions();
const _webView = YoutubeWebViewConfiguration();
final _source = VideoSourceConfiguration.asset(videoDataSource: '');
final _player = VideoPlayerConfiguration(videoSourceConfiguration: _source);

const _speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
final _qualities = OmniVideoQuality.values
    .where((q) => q != OmniVideoQuality.unknown)
    .toList();

BoolParameter _video(String key, bool defaultValue) =>
    BoolParameter(key, ParameterGroup.video, defaultValue);

BoolParameter _control(String key, bool defaultValue) =>
    BoolParameter(key, ParameterGroup.controls, defaultValue);

const _colors = VideoPlayerColorScheme();
const _shapes = VideoPlayerShapeTheme();
const _backdrop = VideoPlayerBackdropTheme();

DoubleParameter _radius(String key, double defaultValue) => DoubleParameter(
  key,
  ParameterGroup.colors,
  defaultValue,
  unsetValue: defaultValue,
  min: 0,
  max: 24,
  divisions: 24,
);

final List<Parameter> parameters = [
  _video('autoPlay', _source.autoPlay),
  _video('autoMuteOnStart', _source.autoMuteOnStart),
  DoubleParameter(
    'initialVolume',
    ParameterGroup.video,
    null,
    unsetValue: _source.initialVolume,
    min: 0,
    max: 1,
    divisions: 20,
  ),
  DurationParameter(
    'initialPosition',
    ParameterGroup.video,
    _source.initialPosition,
    minSeconds: 0,
    maxSeconds: 60,
  ),
  ListParameter(
    'availablePlaybackSpeed',
    ParameterGroup.video,
    _source.availablePlaybackSpeed,
    _speeds,
  ),
  OptionParameter(
    'initialPlaybackSpeed',
    ParameterGroup.video,
    _source.initialPlaybackSpeed,
    _speeds,
    within: 'availablePlaybackSpeed',
  ),
  ListParameter(
    'availableQualities',
    ParameterGroup.video,
    _source.availableQualities,
    _qualities,
  ),
  ListParameter(
    'preferredQualities',
    ParameterGroup.video,
    _source.preferredQualities,
    _qualities,
    within: 'availableQualities',
  ),
  _video('allowSeeking', _source.allowSeeking),
  DurationParameter(
    'timeoutDuration',
    ParameterGroup.video,
    _source.timeoutDuration,
    minSeconds: 2,
    maxSeconds: 60,
  ),
  _video('synchronizeMuteAcrossPlayers', _source.synchronizeMuteAcrossPlayers),
  _video('mixWithOthers', _source.mixWithOthers),
  _video('pauseWhenOutOfView', _source.pauseWhenOutOfView),
  _video('keepAlive', _source.keepAlive),
  _video('autoFullScreenAtStart', _source.autoFullScreenAtStart),
  _video('youtubeWebView.forceWebViewOnly', _webView.forceWebViewOnly),
  _video('youtubeWebView.enableFallback', _webView.enableFallback),
  _video('youtubeWebView.useNativeControls', _webView.useNativeControls),
  _video('enableBackgroundOverlayClip', _player.enableBackgroundOverlayClip!),
  OptionParameter(
    'thumbnailFit',
    ParameterGroup.video,
    const CustomPlayerWidgets().thumbnailFit,
    BoxFit.values,
  ),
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
  OptionParameter(
    'videoFit',
    ParameterGroup.screen,
    _ui.videoFit,
    BoxFit.values,
  ),
  const RatioParameter('customAspectRatioNormal', ParameterGroup.screen),
  const RatioParameter('customAspectRatioFullScreen', ParameterGroup.screen),
  DurationParameter(
    'controlsPersistenceDuration',
    ParameterGroup.screen,
    _ui.controlsPersistenceDuration,
    minSeconds: 1,
    maxSeconds: 10,
  ),
  OptionParameter(
    'fullscreenOrientation',
    ParameterGroup.screen,
    _ui.fullscreenOrientation,
    Orientation.values,
  ),
  ListParameter(
    'restoreOrientationsAfterFullscreen',
    ParameterGroup.screen,
    _ui.restoreOrientationsAfterFullscreen,
    DeviceOrientation.values,
  ),
  ColorParameter('colors.active', _colors.active),
  ColorParameter('colors.thumb', _colors.thumb),
  ColorParameter('colors.inactive', _colors.inactive),
  ColorParameter('colors.backgroundThumbnail', _colors.backgroundThumbnail),
  ColorParameter('colors.controlButtonIcon', _colors.controlButtonIcon),
  ColorParameter(
    'colors.controlButtonBackground',
    _colors.controlButtonBackground,
  ),
  ColorParameter('colors.liveIndicator', _colors.liveIndicator),
  ColorParameter('colors.icon', _colors.icon),
  ColorParameter('colors.backgroundError', _colors.backgroundError),
  ColorParameter('colors.textError', _colors.textError),
  ColorParameter('colors.textDefault', _colors.textDefault),
  ColorParameter('colors.menuBackground', _colors.menuBackground),
  ColorParameter('colors.menuText', _colors.menuText),
  ColorParameter('colors.menuTextSelected', _colors.menuTextSelected),
  ColorParameter('colors.menuIconSelected', _colors.menuIconSelected),
  ColorParameter(
    'colors.volumeOverlayBackground',
    _colors.volumeOverlayBackground,
  ),
  ColorParameter(
    'colors.volumeColorActiveSlider',
    _colors.volumeColorActiveSlider,
  ),
  ColorParameter(
    'colors.volumeColorInactiveSlider',
    _colors.volumeColorInactiveSlider,
  ),
  _radius('shapes.borderRadius', _shapes.borderRadius),
  _radius('shapes.menuBorderRadius', _shapes.menuBorderRadius),
  ColorParameter('backdrop.backgroundColor', _backdrop.backgroundColor),
  IntParameter(
    'backdrop.alpha',
    ParameterGroup.colors,
    _backdrop.alpha!,
    min: 0,
    max: 255,
  ),
];

Parameter? parameterOf(String key) =>
    parameters.where((p) => p.key == key).firstOrNull;
