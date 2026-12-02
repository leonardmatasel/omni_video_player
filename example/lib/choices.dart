import 'dart:convert';
import 'dart:io';

import 'package:example/parameters.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:example/sources.dart';
import 'package:example/strings/strings.dart';
import 'package:example/strings/strings_en.dart';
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
    })._withRejectedReset();
  }

  /// The valid value for [key], or `null` when the key or the value is unknown.
  static Object? _decode(String key, Object? value) => switch (key) {
    'source'
        when value != fileSource.id &&
            sourceSamples.any((sample) => sample.id == value) =>
      value,
    _ => parameterOf(key)?.decode(value),
  };

  final Map<String, Object> _values;

  Object? operator [](String key) => _values[key];

  /// A chosen [File] is left out: the default source is saved instead.
  String toJson() => jsonEncode({
    for (final MapEntry(:key, :value) in _values.entries)
      if (value is! File) key: parameterOf(key)?.toJson(value) ?? value,
  });

  /// The default of [key] for the chosen source; a YouTube voice may set its own.
  Object? defaultOf(String key) {
    if (!key.startsWith('youtubeWebView.')) {
      return parameterOf(key)?.defaultValue;
    }
    final webView = source.build().youtubeWebView;
    return switch (key) {
      'youtubeWebView.forceWebViewOnly' => webView.forceWebViewOnly,
      'youtubeWebView.enableFallback' => webView.enableFallback,
      'youtubeWebView.useNativeControls' => webView.useNativeControls,
      _ => null,
    };
  }

  /// With `null` or the parameter's default the key goes back to its default.
  Choices withValue(String key, Object? value) {
    final fallback = key == 'source' ? sourceSamples.first.id : defaultOf(key);
    final values = {..._values}..remove(key);
    if (value != null && !_same(value, fallback)) {
      values[key] = value;
    }
    return Choices(values);
  }

  int differencesFrom(Choices other) => {
    ..._values.keys,
    ...other._values.keys,
  }.where((key) => differsAt(key, other)).length;

  bool differsAt(String key, Choices other) =>
      !_same(_values[key], other._values[key]);

  // Lists by their elements, colors by ARGB: the theme's are MaterialAccentColor.
  static bool _same(Object? a, Object? b) => switch ((a, b)) {
    (final List a, final List b) => listEquals(a, b),
    (final Color a, final Color b) => a.toARGB32() == b.toARGB32(),
    (final File a, final File b) => a.path == b.path,
    _ => a == b,
  };

  @override
  bool operator ==(Object other) =>
      other is Choices && differencesFrom(other) == 0;

  @override
  int get hashCode => Object.hashAllUnordered(
    _values.entries.map(
      (entry) => Object.hash(entry.key, switch (entry.value) {
        final List<Object?> list => Object.hashAll(list),
        final File file => file.path,
        final value => value,
      }),
    ),
  );

  /// The source holds an id, or the [File] chosen on the phone.
  SourceSample get source => _values['source'] is File
      ? fileSource
      : sourceSamples.firstWhere(
          (sample) => sample.id == _values['source'],
          orElse: () => sourceSamples.first,
        );

  /// The keys whose value is out of their `within` limit: the package throws.
  /// With [platform], only those that reach it for the source there.
  List<String> rejected([AppPlatform? platform]) => [
    for (final p in parameters)
      if (p.within case final within?)
        if (platform == null || p.unavailableFor(source.kind, platform) == null)
          if (!_inside(
            _values[p.key] ?? p.defaultValue,
            (_values[within] ?? parameterOf(within)!.defaultValue) as List?,
          ))
            p.key,
  ];

  static bool _inside(Object? value, List? limit) =>
      limit == null ||
      switch (value) {
        null => true,
        final List values => values.every(limit.contains),
        _ => limit.contains(value),
      };

  /// Built from scratch: the entry's factory, then only the values set that
  /// apply to it on [platform]; the others stay in the choices.
  /// The player's texts come from [strings]; English is the package's own.
  VideoPlayerConfiguration toConfiguration({
    Strings strings = const StringsEn(),
    AppPlatform? platform,
  }) {
    final on = platform ?? currentPlatform();
    final kind = source.kind;
    return Choices({
      for (final MapEntry(:key, :value) in _values.entries)
        if (parameterOf(key)?.unavailableFor(kind, on) == null) key: value,
    })._build(strings);
  }

  /// The choices for the Dart code: a value stays if some platform takes it,
  /// and an out-of-limit pair goes back to its defaults.
  Choices forCode() {
    final kind = source.kind;
    return Choices({
      for (final MapEntry(:key, :value) in _values.entries)
        if (parameterOf(key)?.worksOnSomePlatform(kind) ?? true) key: value,
    })._withRejectedReset();
  }

  VideoPlayerConfiguration toCodeConfiguration() =>
      forCode()._build(const StringsEn());

  /// Both keys of an out-of-limit pair go back to their defaults.
  Choices _withRejectedReset() {
    var choices = this;
    for (final key in rejected()) {
      choices = choices
          .withValue(key, null)
          .withValue(parameterOf(key)!.within!, null);
    }
    return choices;
  }

  VideoPlayerConfiguration _build(Strings strings) {
    final built = switch (_values['source']) {
      final File file => VideoSourceConfiguration.file(videoFile: file),
      _ => source.build(),
    };
    return VideoPlayerConfiguration(
      liveLabel: strings.liveLabel,
      videoSourceConfiguration: built.copyWith(
        autoPlay: _value('autoPlay'),
        initialPosition: _value('initialPosition'),
        initialVolume: _value('initialVolume'),
        initialPlaybackSpeed: _value('initialPlaybackSpeed'),
        availablePlaybackSpeed: _value('availablePlaybackSpeed'),
        autoMuteOnStart: _value('autoMuteOnStart'),
        allowSeeking: _value('allowSeeking'),
        synchronizeMuteAcrossPlayers: _value('synchronizeMuteAcrossPlayers'),
        timeoutDuration: _value('timeoutDuration'),
        preferredQualities: _value('preferredQualities'),
        availableQualities: _value('availableQualities'),
        youtubeWebView: built.youtubeWebView.copyWith(
          forceWebViewOnly: _value('youtubeWebView.forceWebViewOnly'),
          enableFallback: _value('youtubeWebView.enableFallback'),
          useNativeControls: _value('youtubeWebView.useNativeControls'),
        ),
        keepAlive: _value('keepAlive'),
        pauseWhenOutOfView: _value('pauseWhenOutOfView'),
        mixWithOthers: _value('mixWithOthers'),
        autoFullScreenAtStart: _value('autoFullScreenAtStart'),
      ),
      customPlayerWidgets: const CustomPlayerWidgets().copyWith(
        thumbnailFit: _value('thumbnailFit'),
      ),
      playerUIVisibilityOptions: const PlayerUIVisibilityOptions().copyWith(
        showSeekBar: _value('showSeekBar'),
        showCurrentTime: _value('showCurrentTime'),
        showDurationTime: _value('showDurationTime'),
        showRemainingTime: _value('showRemainingTime'),
        showLiveIndicator: _value('showLiveIndicator'),
        showLoadingWidget: _value('showLoadingWidget'),
        showSeekingIndicator: _value('showSeekingIndicator'),
        showErrorPlaceholder: _value('showErrorPlaceholder'),
        showReplayButton: _value('showReplayButton'),
        showThumbnailAtStart: _value('showThumbnailAtStart'),
        showVideoBottomControlsBar: _value('showVideoBottomControlsBar'),
        showBottomControlsBarOnEndedFullscreen: _value(
          'showBottomControlsBarOnEndedFullscreen',
        ),
        alwaysShowBottomControlsBar: _value('alwaysShowBottomControlsBar'),
        showBottomControlsBarOnPause: _value('showBottomControlsBarOnPause'),
        showFullScreenButton: _value('showFullScreenButton'),
        showMuteUnMuteButton: _value('showMuteUnMuteButton'),
        showPlayPauseReplayButton: _value('showPlayPauseReplayButton'),
        showSwitchVideoQuality: _value('showSwitchVideoQuality'),
        showSwitchWhenOnlyAuto: _value('showSwitchWhenOnlyAuto'),
        showPlaybackSpeedButton: _value('showPlaybackSpeedButton'),
        showGradientBottomControl: _value('showGradientBottomControl'),
        useSafeAreaForBottomControls: _value('useSafeAreaForBottomControls'),
        showScrubbingThumbnailPreview: _value('showScrubbingThumbnailPreview'),
        enableForwardGesture: _value('enableForwardGesture'),
        enableBackwardGesture: _value('enableBackwardGesture'),
        enableZoom: _value('enableZoom'),
        enableExitFullscreenOnVerticalSwipe: _value(
          'enableExitFullscreenOnVerticalSwipe',
        ),
        enableOrientationLock: _value('enableOrientationLock'),
        fitVideoToBounds: _value('fitVideoToBounds'),
        videoFit: _value('videoFit'),
        customAspectRatioNormal: _value('customAspectRatioNormal'),
        customAspectRatioFullScreen: _value('customAspectRatioFullScreen'),
        controlsPersistenceDuration: _value('controlsPersistenceDuration'),
        fullscreenOrientation: _value('fullscreenOrientation'),
        restoreOrientationsAfterFullscreen: _value(
          'restoreOrientationsAfterFullscreen',
        ),
      ),
      playerTheme: const OmniVideoPlayerThemeData().copyWith(
        labels: strings.playerLabels,
        accessibility: strings.playerAccessibility,
        colors: const VideoPlayerColorScheme().copyWith(
          active: _value('colors.active'),
          thumb: _value('colors.thumb'),
          inactive: _value('colors.inactive'),
          backgroundThumbnail: _value('colors.backgroundThumbnail'),
          controlButtonIcon: _value('colors.controlButtonIcon'),
          controlButtonBackground: _value('colors.controlButtonBackground'),
          liveIndicator: _value('colors.liveIndicator'),
          icon: _value('colors.icon'),
          backgroundError: _value('colors.backgroundError'),
          textError: _value('colors.textError'),
          textDefault: _value('colors.textDefault'),
          menuBackground: _value('colors.menuBackground'),
          menuText: _value('colors.menuText'),
          menuTextSelected: _value('colors.menuTextSelected'),
          menuIconSelected: _value('colors.menuIconSelected'),
          volumeOverlayBackground: _value('colors.volumeOverlayBackground'),
          volumeColorActiveSlider: _value('colors.volumeColorActiveSlider'),
          volumeColorInactiveSlider: _value('colors.volumeColorInactiveSlider'),
        ),
        shapes: const VideoPlayerShapeTheme().copyWith(
          borderRadius: _value('shapes.borderRadius'),
          menuBorderRadius: _value('shapes.menuBorderRadius'),
        ),
        backdrop: const VideoPlayerBackdropTheme().copyWith(
          backgroundColor: _value('backdrop.backgroundColor'),
          alpha: _value('backdrop.alpha'),
        ),
      ),
    ).copyWith(
      enableBackgroundOverlayClip: _value('enableBackgroundOverlayClip'),
    );
  }

  // `null` when unset, so copyWith keeps the package default.
  T? _value<T>(String key) => _values[key] as T?;
}
