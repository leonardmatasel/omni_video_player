import 'dart:io';

import 'package:example/choices.dart';
import 'package:example/parameters.dart';
import 'package:example/sources.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';

void main() {
  test('each source with no other choice is its factory as is', () {
    for (final sample in sourceSamples) {
      final choices = const Choices().withValue('source', sample.id);

      expect(
        choices.toConfiguration().videoSourceConfiguration,
        sample.build(),
        reason: sample.id,
      );
    }
  });

  test('a WebView voice can switch forceWebViewOnly off', () {
    final choices = const Choices()
        .withValue('source', 'youtube-webview')
        .withValue('youtubeWebView.forceWebViewOnly', false);

    expect(
      choices
          .toConfiguration(platform: AppPlatform.android)
          .videoSourceConfiguration
          .youtubeWebView
          .forceWebViewOnly,
      isFalse,
    );
  });

  test('differencesFrom counts the keys that differ', () {
    const applied = Choices();
    final pending = applied.withValue('source', sourceSamples[3].id);

    expect(pending.differencesFrom(applied), 1);
    expect(pending.withValue('source', null).differencesFrom(applied), 0);
  });

  test('the default source chosen again is no change', () {
    final chosen = const Choices().withValue('source', sourceSamples.first.id);

    expect(chosen, const Choices());
    expect(chosen.toJson(), '{}');
    expect(
      const Choices().withValue('source', sourceSamples[1].id).toJson(),
      '{"source":"${sourceSamples[1].id}"}',
    );
  });

  group('JSON', () {
    final saved = const Choices().withValue('source', sourceSamples[3].id);

    test('choices survive the round trip', () {
      expect(Choices.fromJson(saved.toJson()), saved);
    });

    test('null, broken JSON or not an object give the defaults', () {
      expect(Choices.fromJson(null), const Choices());
      expect(Choices.fromJson('{'), const Choices());
      expect(Choices.fromJson('[]'), const Choices());
    });

    test('an invalid source falls back to the default', () {
      expect(Choices.fromJson('{"source":"nope"}'), const Choices());
      expect(Choices.fromJson('{"source":3}'), const Choices());
    });

    test('an unknown key is ignored', () {
      final json = '{"source":"${sourceSamples[3].id}","x":1}';

      expect(Choices.fromJson(json), saved);
    });
  });

  group('what applies where', () {
    SourceSample sample(String id) =>
        sourceSamples.firstWhere((s) => s.id == id);

    test('the asset drops the preferred qualities, HLS takes them back', () {
      final choices = const Choices()
          .withValue('source', 'asset-9-16')
          .withValue('preferredQualities', const [OmniVideoQuality.high720]);

      expect(
        choices
            .toConfiguration(platform: AppPlatform.android)
            .videoSourceConfiguration
            .preferredQualities,
        const [OmniVideoQuality.medium480],
      );
      expect(
        choices
            .withValue('source', 'hls-4-3')
            .toConfiguration(platform: AppPlatform.android)
            .videoSourceConfiguration
            .preferredQualities,
        const [OmniVideoQuality.high720],
      );
    });

    test('on the web YouTube keeps only fit and normal ratio of the UI', () {
      var choices = const Choices()
          .withValue('videoFit', BoxFit.cover)
          .withValue('customAspectRatioNormal', 1.0)
          .withValue('customAspectRatioFullScreen', 1.0)
          .withValue('controlsPersistenceDuration', const Duration(seconds: 5))
          .withValue('fullscreenOrientation', Orientation.portrait);
      final defaults = _bools(const PlayerUIVisibilityOptions());
      for (final MapEntry(:key, :value) in defaults.entries) {
        choices = choices.withValue(key, !value);
      }

      final options = choices
          .toConfiguration(platform: AppPlatform.web)
          .playerUIVisibilityOptions;

      expect(_bools(options), defaults);
      expect(options.videoFit, BoxFit.cover);
      expect(options.customAspectRatioNormal, 1.0);
      expect(options.customAspectRatioFullScreen, isNull);
      expect(options.controlsPersistenceDuration, const Duration(seconds: 3));
      expect(options.fullscreenOrientation, isNull);
    });

    test('mixWithOthers does nothing on Android, works on iOS for HLS', () {
      final choices = const Choices()
          .withValue('source', 'hls-4-3')
          .withValue('mixWithOthers', true);

      expect(
        choices
            .toConfiguration(platform: AppPlatform.android)
            .videoSourceConfiguration
            .mixWithOthers,
        isFalse,
      );
      expect(
        choices
            .toConfiguration(platform: AppPlatform.ios)
            .videoSourceConfiguration
            .mixWithOthers,
        isTrue,
      );
    });

    test('each rule has its reason', () {
      Unavailable? rule(String key, String id, AppPlatform platform) =>
          parameterOf(key)!.unavailableFor(sample(id).kind, platform);

      expect(
        rule('preferredQualities', 'mp4-16-9', AppPlatform.android),
        Unavailable.noQualities,
      );
      expect(rule('preferredQualities', 'youtube', AppPlatform.ios), isNull);
      expect(rule('preferredQualities', 'vimeo', AppPlatform.android), isNull);
      expect(
        rule('availableQualities', 'vimeo', AppPlatform.android),
        Unavailable.vimeoPreferredOnly,
      );
      expect(
        rule('youtubeWebView.useNativeControls', 'hls-4-3', AppPlatform.ios),
        Unavailable.onlyYoutube,
      );
      expect(
        rule('showSeekBar', 'vimeo', AppPlatform.web),
        Unavailable.webEmbed,
      );
      expect(rule('autoPlay', 'vimeo', AppPlatform.web), isNull);
      expect(
        rule('mixWithOthers', 'asset-9-16', AppPlatform.ios),
        Unavailable.onlyLinks,
      );
      expect(
        rule('enableOrientationLock', 'mp4-16-9', AppPlatform.web),
        Unavailable.webDoesNotTurn,
      );
    });

    test('preferred qualities out of the available are rejected', () {
      final choices = const Choices().withValue('availableQualities', const [
        OmniVideoQuality.high720,
      ]);

      expect(choices.rejected(), ['preferredQualities']);
      expect(
        choices.withValue('preferredQualities', const [
          OmniVideoQuality.high720,
        ]).rejected(),
        isEmpty,
      );
    });

    test('qualities are rejected only where they reach the package', () {
      final choices = const Choices().withValue('availableQualities', const [
        OmniVideoQuality.high720,
      ]);
      List<String> on(String id, AppPlatform platform) =>
          choices.withValue('source', id).rejected(platform);

      expect(on('hls-4-3', AppPlatform.android), ['preferredQualities']);
      expect(on('asset-9-16', AppPlatform.android), isEmpty);
      expect(on('youtube', AppPlatform.ios), ['preferredQualities']);
      expect(
        choices
            .withValue('source', 'asset-9-16')
            .toConfiguration(platform: AppPlatform.android)
            .videoSourceConfiguration
            .availableQualities,
        isNull,
      );
    });

    test('a starting speed out of the available is rejected', () {
      final choices = const Choices().withValue('availablePlaybackSpeed', [
        0.5,
        2.0,
      ]);

      expect(choices.rejected(AppPlatform.android), ['initialPlaybackSpeed']);
      expect(
        choices.withValue('initialPlaybackSpeed', 2.0).rejected(),
        isEmpty,
      );
    });

    test('saved starting speed out of the available gives both defaults', () {
      expect(
        Choices.fromJson(
          '{"availablePlaybackSpeed":[0.5,2.0],'
          '"initialPlaybackSpeed":0.25,"autoPlay":true}',
        ),
        const Choices().withValue('autoPlay', true),
      );
    });

    test('saved preferred out of the available gives both defaults', () {
      expect(
        Choices.fromJson(
          '{"availableQualities":["high720"],'
          '"preferredQualities":["low144"],"autoPlay":true}',
        ),
        const Choices().withValue('autoPlay', true),
      );
    });
  });

  test('the 13 sources have distinct ids', () {
    expect(sourceSamples.map((s) => s.id).toSet(), hasLength(13));
  });

  test('a phone file plays but is saved as the default source', () {
    final choices = const Choices()
        .withValue('source', File('/tmp/clip.mp4'))
        .withValue('autoPlay', true);

    expect(
      choices.toConfiguration().videoSourceConfiguration.videoFile!.path,
      '/tmp/clip.mp4',
    );
    expect(
      Choices.fromJson(choices.toJson()),
      const Choices().withValue('autoPlay', true),
    );
    expect(Choices.fromJson('{"source":"${fileSource.id}"}'), const Choices());
  });

  group('player UI switches', () {
    final defaults = _bools(const PlayerUIVisibilityOptions());
    final switches = parameters.where(
      (p) => p.group == ParameterGroup.controls,
    );

    test('the catalog has every bool of PlayerUIVisibilityOptions', () {
      expect(switches.map((p) => p.key).toSet(), defaults.keys.toSet());
    });

    test('empty choices give the package defaults', () {
      final options = const Choices()
          .toConfiguration()
          .playerUIVisibilityOptions;

      expect(_bools(options), defaults);
    });

    test('each switch reaches its own field, and only that one', () {
      for (final p in switches) {
        final choices = const Choices().withValue(p.key, !defaults[p.key]!);
        final options = choices.toConfiguration().playerUIVisibilityOptions;

        expect(_bools(options), {...defaults, p.key: !defaults[p.key]!});
      }
    });

    test('a switch set back to its default leaves the choices', () {
      final choices = const Choices()
          .withValue('showSeekBar', false)
          .withValue('showSeekBar', true);

      expect(choices, const Choices());
    });

    test('a value that is not a bool gives the default', () {
      expect(Choices.fromJson('{"showSeekBar":"no"}'), const Choices());
    });
  });

  group('video and playback', () {
    // A non-default value for each parameter, and where it lands.
    final changed =
        <String, (Object, Object? Function(VideoPlayerConfiguration))>{
          'autoPlay': (true, (c) => c.videoSourceConfiguration.autoPlay),
          'initialPosition': (
            const Duration(seconds: 5),
            (c) => c.videoSourceConfiguration.initialPosition,
          ),
          'initialVolume': (
            0.5,
            (c) => c.videoSourceConfiguration.initialVolume,
          ),
          'initialPlaybackSpeed': (
            1.5,
            (c) => c.videoSourceConfiguration.initialPlaybackSpeed,
          ),
          'availablePlaybackSpeed': (
            const [1.0, 2.0],
            (c) => c.videoSourceConfiguration.availablePlaybackSpeed,
          ),
          'autoMuteOnStart': (
            true,
            (c) => c.videoSourceConfiguration.autoMuteOnStart,
          ),
          'preferredQualities': (
            const [OmniVideoQuality.high720],
            (c) => c.videoSourceConfiguration.preferredQualities,
          ),
          'availableQualities': (
            const [OmniVideoQuality.medium480, OmniVideoQuality.high720],
            (c) => c.videoSourceConfiguration.availableQualities,
          ),
          'allowSeeking': (
            false,
            (c) => c.videoSourceConfiguration.allowSeeking,
          ),
          'timeoutDuration': (
            const Duration(seconds: 10),
            (c) => c.videoSourceConfiguration.timeoutDuration,
          ),
          'synchronizeMuteAcrossPlayers': (
            false,
            (c) => c.videoSourceConfiguration.synchronizeMuteAcrossPlayers,
          ),
          'keepAlive': (true, (c) => c.videoSourceConfiguration.keepAlive),
          'pauseWhenOutOfView': (
            false,
            (c) => c.videoSourceConfiguration.pauseWhenOutOfView,
          ),
          'autoFullScreenAtStart': (
            true,
            (c) => c.videoSourceConfiguration.autoFullScreenAtStart,
          ),
          'mixWithOthers': (
            true,
            (c) => c.videoSourceConfiguration.mixWithOthers,
          ),
          'youtubeWebView.forceWebViewOnly': (
            true,
            (c) => c.videoSourceConfiguration.youtubeWebView.forceWebViewOnly,
          ),
          'youtubeWebView.enableFallback': (
            false,
            (c) => c.videoSourceConfiguration.youtubeWebView.enableFallback,
          ),
          'youtubeWebView.useNativeControls': (
            false,
            (c) => c.videoSourceConfiguration.youtubeWebView.useNativeControls,
          ),
          'enableBackgroundOverlayClip': (
            false,
            (c) => c.enableBackgroundOverlayClip,
          ),
          'thumbnailFit': (
            BoxFit.fill,
            (c) => c.customPlayerWidgets.thumbnailFit,
          ),
        };

    test('the group holds exactly these parameters', () {
      final keys = parameters
          .where((p) => p.group == ParameterGroup.video)
          .map((p) => p.key);

      expect(keys.toSet(), changed.keys.toSet());
    });

    test('each value reaches its own field where it applies', () {
      for (final MapEntry(:key, value: (value, read)) in changed.entries) {
        // The first source and platform where the parameter does something.
        final (
          sample,
          platform,
        ) = [
          for (final platform in AppPlatform.values)
            for (final sample in sourceSamples) (sample, platform),
        ].firstWhere(
          (pair) =>
              parameterOf(key)!.unavailableFor(pair.$1.kind, pair.$2) == null,
        );
        final configuration = const Choices()
            .withValue('source', sample.id)
            .withValue(key, value)
            .toConfiguration(platform: platform);

        expect(read(configuration), value, reason: key);
      }
    });

    test('a WebView source keeps its own flags beside the chosen one', () {
      final configuration = const Choices()
          .withValue('source', 'youtube-webview')
          .withValue('youtubeWebView.useNativeControls', false)
          .toConfiguration();

      expect(
        configuration.videoSourceConfiguration.youtubeWebView,
        const YoutubeWebViewConfiguration(
          forceWebViewOnly: true,
          useNativeControls: false,
        ),
      );
    });

    test('a duration is read in milliseconds', () {
      final configuration = Choices.fromJson('{"timeoutDuration":10000}')
          .toConfiguration();

      expect(
        configuration.videoSourceConfiguration.timeoutDuration,
        const Duration(seconds: 10),
      );
    });

    test('a duration, an enum and a list survive the JSON round trip', () {
      final saved = const Choices()
          .withValue('timeoutDuration', const Duration(seconds: 10))
          .withValue('thumbnailFit', BoxFit.fill)
          .withValue('availableQualities', const [
            OmniVideoQuality.medium480,
            OmniVideoQuality.high720,
          ]);

      expect(
        saved.toJson(),
        '{"timeoutDuration":10000,"thumbnailFit":"fill",'
        '"availableQualities":["medium480","high720"]}',
      );
      expect(Choices.fromJson(saved.toJson()), saved);
    });

    test('out of range, unknown enum or one bad element give the default', () {
      expect(Choices.fromJson('{"timeoutDuration":999999}'), const Choices());
      expect(Choices.fromJson('{"initialVolume":1.5}'), const Choices());
      expect(Choices.fromJson('{"thumbnailFit":"nope"}'), const Choices());
      expect(
        Choices.fromJson('{"availableQualities":["high720","nope"]}'),
        const Choices(),
      );
      expect(
        Choices.fromJson('{"availablePlaybackSpeed":[]}'),
        const Choices(),
      );
    });

    test('a list equal to the default leaves the choices', () {
      final speeds = parameterOf('availablePlaybackSpeed')!.defaultValue;
      final choices = const Choices().withValue('availablePlaybackSpeed', [
        ...speeds! as List<double>,
      ]);

      expect(choices, const Choices());
    });

    test('an unset volume follows the package, a set one is explicit', () {
      final unset = const Choices().toConfiguration().videoSourceConfiguration;
      final set = const Choices()
          .withValue('initialVolume', 1.0)
          .toConfiguration()
          .videoSourceConfiguration;

      expect(unset.hasExplicitVolume, isFalse);
      expect(set.hasExplicitVolume, isTrue);
    });
  });

  group('screen and format', () {
    test('empty choices leave the ratios unset and the fit to contain', () {
      final options = const Choices()
          .toConfiguration()
          .playerUIVisibilityOptions;

      expect(options.customAspectRatioNormal, isNull);
      expect(options.customAspectRatioFullScreen, isNull);
      expect(options.fullscreenOrientation, isNull);
      expect(options.restoreOrientationsAfterFullscreen, isNull);
      expect(options.videoFit, BoxFit.contain);
    });

    test('each value reaches its own field', () {
      final options = const Choices()
          .withValue('customAspectRatioNormal', 1.0)
          .withValue('customAspectRatioFullScreen', 16 / 9)
          .withValue('videoFit', BoxFit.cover)
          .withValue('controlsPersistenceDuration', const Duration(seconds: 5))
          .withValue('fullscreenOrientation', Orientation.portrait)
          .withValue('restoreOrientationsAfterFullscreen', const [
            DeviceOrientation.portraitUp,
          ])
          .toConfiguration()
          .playerUIVisibilityOptions;

      expect(options.customAspectRatioNormal, 1.0);
      expect(options.customAspectRatioFullScreen, 16 / 9);
      expect(options.videoFit, BoxFit.cover);
      expect(options.controlsPersistenceDuration, const Duration(seconds: 5));
      expect(options.fullscreenOrientation, Orientation.portrait);
      expect(options.restoreOrientationsAfterFullscreen, const [
        DeviceOrientation.portraitUp,
      ]);
    });

    test('a ratio and an orientation survive the JSON round trip', () {
      final saved = const Choices()
          .withValue('customAspectRatioNormal', 4 / 3)
          .withValue('restoreOrientationsAfterFullscreen', const [
            DeviceOrientation.landscapeLeft,
          ]);

      expect(
        saved.toJson(),
        '{"customAspectRatioNormal":${4 / 3},'
        '"restoreOrientationsAfterFullscreen":["landscapeLeft"]}',
      );
      expect(Choices.fromJson(saved.toJson()), saved);
    });

    test('a ratio not on offer or an unknown orientation give the default', () {
      expect(
        Choices.fromJson('{"customAspectRatioNormal":2.5}'),
        const Choices(),
      );
      expect(
        Choices.fromJson('{"fullscreenOrientation":"sideways"}'),
        const Choices(),
      );
    });
  });

  group('colors and shapes', () {
    test('empty choices give the package theme, color by color', () {
      final theme = const Choices().toConfiguration().playerTheme;

      expect(_argb(theme.colors), _argb(const VideoPlayerColorScheme()));
      expect(theme.colors.thumb, isNull);
      expect(theme.backdrop.backgroundColor, isNull);
      expect(theme.backdrop.alpha, 150);
      expect(theme.shapes.borderRadius, 0);
      expect(theme.shapes.menuBorderRadius, 8);
    });

    test('the catalog has the 18 colors of the scheme, by path', () {
      final keys = parameters
          .where((p) => p.key.startsWith('colors.'))
          .map((p) => p.key.substring('colors.'.length));

      expect(keys.toSet(), _argb(const VideoPlayerColorScheme()).keys.toSet());
    });

    test('each color reaches its own field, and only that one', () {
      final defaults = _argb(const VideoPlayerColorScheme());
      for (final name in defaults.keys) {
        final colors = const Choices()
            .withValue('colors.$name', palette[2])
            .toConfiguration()
            .playerTheme
            .colors;

        expect(_argb(colors), {
          ...defaults,
          name: palette[2].toARGB32(),
        }, reason: name);
      }
    });

    test('radii and backdrop reach the theme', () {
      final theme = const Choices()
          .withValue('shapes.borderRadius', 12.0)
          .withValue('shapes.menuBorderRadius', 4.0)
          .withValue('backdrop.backgroundColor', palette[0])
          .withValue('backdrop.alpha', 80)
          .toConfiguration()
          .playerTheme;

      expect(theme.shapes.borderRadius, 12);
      expect(theme.shapes.menuBorderRadius, 4);
      expect(theme.backdrop.backgroundColor, palette[0]);
      expect(theme.backdrop.alpha, 80);
    });

    test('a palette color equal by ARGB to the default leaves the choices', () {
      // The default is Colors.white, a different object with the same ARGB.
      final white = palette.firstWhere(
        (c) => c.toARGB32() == Colors.white.toARGB32(),
      );

      expect(
        const Choices().withValue('colors.controlButtonIcon', white),
        const Choices(),
      );
    });

    test('a color is saved as its ARGB integer and read back', () {
      final saved = const Choices().withValue('colors.active', palette[2]);

      expect(saved.toJson(), '{"colors.active":${palette[2].toARGB32()}}');
      expect(Choices.fromJson(saved.toJson()), saved);
    });

    test('a color off the palette or not an integer gives the default', () {
      expect(Choices.fromJson('{"colors.active":123}'), const Choices());
      expect(Choices.fromJson('{"colors.active":"red"}'), const Choices());
      expect(Choices.fromJson('{"backdrop.alpha":300}'), const Choices());
    });
  });
}

// By hand from the model, as `_bools`; colors compared by ARGB.
Map<String, int?> _argb(VideoPlayerColorScheme c) => {
  'active': c.active.toARGB32(),
  'thumb': c.thumb?.toARGB32(),
  'inactive': c.inactive.toARGB32(),
  'backgroundThumbnail': c.backgroundThumbnail.toARGB32(),
  'controlButtonIcon': c.controlButtonIcon?.toARGB32(),
  'controlButtonBackground': c.controlButtonBackground.toARGB32(),
  'liveIndicator': c.liveIndicator?.toARGB32(),
  'icon': c.icon?.toARGB32(),
  'backgroundError': c.backgroundError.toARGB32(),
  'textError': c.textError.toARGB32(),
  'textDefault': c.textDefault?.toARGB32(),
  'menuBackground': c.menuBackground.toARGB32(),
  'menuText': c.menuText.toARGB32(),
  'menuTextSelected': c.menuTextSelected.toARGB32(),
  'menuIconSelected': c.menuIconSelected.toARGB32(),
  'volumeOverlayBackground': c.volumeOverlayBackground.toARGB32(),
  'volumeColorActiveSlider': c.volumeColorActiveSlider.toARGB32(),
  'volumeColorInactiveSlider': c.volumeColorInactiveSlider.toARGB32(),
};

// Written from the model by hand: the oracle for the catalog and the wiring.
Map<String, bool> _bools(PlayerUIVisibilityOptions o) => {
  'showSeekBar': o.showSeekBar,
  'showCurrentTime': o.showCurrentTime,
  'showDurationTime': o.showDurationTime,
  'showRemainingTime': o.showRemainingTime,
  'showLiveIndicator': o.showLiveIndicator,
  'showLoadingWidget': o.showLoadingWidget,
  'showSeekingIndicator': o.showSeekingIndicator,
  'showErrorPlaceholder': o.showErrorPlaceholder,
  'showReplayButton': o.showReplayButton,
  'showThumbnailAtStart': o.showThumbnailAtStart,
  'showVideoBottomControlsBar': o.showVideoBottomControlsBar,
  'showBottomControlsBarOnEndedFullscreen':
      o.showBottomControlsBarOnEndedFullscreen,
  'showFullScreenButton': o.showFullScreenButton,
  'showSwitchVideoQuality': o.showSwitchVideoQuality,
  'showSwitchWhenOnlyAuto': o.showSwitchWhenOnlyAuto,
  'showPlaybackSpeedButton': o.showPlaybackSpeedButton,
  'showMuteUnMuteButton': o.showMuteUnMuteButton,
  'useSafeAreaForBottomControls': o.useSafeAreaForBottomControls,
  'showGradientBottomControl': o.showGradientBottomControl,
  'showPlayPauseReplayButton': o.showPlayPauseReplayButton,
  'enableForwardGesture': o.enableForwardGesture,
  'enableBackwardGesture': o.enableBackwardGesture,
  'enableExitFullscreenOnVerticalSwipe': o.enableExitFullscreenOnVerticalSwipe,
  'enableOrientationLock': o.enableOrientationLock,
  'alwaysShowBottomControlsBar': o.alwaysShowBottomControlsBar,
  'showBottomControlsBarOnPause': o.showBottomControlsBarOnPause,
  'showScrubbingThumbnailPreview': o.showScrubbingThumbnailPreview,
  'fitVideoToBounds': o.fitVideoToBounds,
  'enableZoom': o.enableZoom,
};
