import 'package:example/choices.dart';
import 'package:example/parameters.dart';
import 'package:example/sources.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';

void main() {
  test('empty choices give the first source with no other parameter', () {
    final configuration = const Choices().toConfiguration();

    expect(configuration.videoSourceConfiguration, sourceSamples.first.build());
  });

  test('the source choice picks that source', () {
    final choices = const Choices().withValue('source', sourceSamples[3].id);

    expect(
      choices.toConfiguration().videoSourceConfiguration,
      sourceSamples[3].build(),
    );
  });

  test('differencesFrom counts the keys that differ', () {
    const applied = Choices();
    final pending = applied.withValue('source', sourceSamples[3].id);

    expect(pending.differencesFrom(applied), 1);
    expect(pending.withValue('source', null).differencesFrom(applied), 0);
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

  test('the 12 sources have distinct ids', () {
    expect(sourceSamples.map((s) => s.id).toSet(), hasLength(12));
  });

  group('player UI switches', () {
    final defaults = _bools(const PlayerUIVisibilityOptions());
    final switches = parameters.whereType<BoolParameter>();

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

    test('a saved bool survives the JSON round trip', () {
      final saved = const Choices().withValue('showSeekBar', false);

      expect(Choices.fromJson(saved.toJson()), saved);
    });

    test('a value that is not a bool gives the default', () {
      expect(Choices.fromJson('{"showSeekBar":"no"}'), const Choices());
    });
  });
}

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
