import 'package:example/choices.dart';
import 'package:example/choices_store.dart';
import 'package:example/configurator_page.dart';
import 'package:example/dart_code.dart';
import 'package:example/main.dart';
import 'package:example/parameters.dart';
import 'package:example/sources.dart';
import 'package:example/strings/strings_ar.dart';
import 'package:example/strings/strings_it.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _FakePlayer {
  final configurations = <VideoPlayerConfiguration>[];
  final keys = <Key>[];

  Widget call({
    required Key key,
    required VideoPlayerConfiguration configuration,
  }) {
    configurations.add(configuration);
    keys.add(key);
    return SizedBox(key: key, height: 100);
  }
}

void main() {
  late _FakePlayer fake;
  late ChoicesStore store;

  Future<void> openPage(
    WidgetTester tester, {
    Map<String, Object> saved = const {},
  }) async {
    fake = _FakePlayer();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(saved);
    store = ChoicesStore();
    await tester.pumpWidget(
      ConfiguratorApp(
        store: store,
        initialChoices: await store.loadChoices(),
        language: resolveLanguage(
          saved: await store.loadLanguage(),
          system: const Locale('en'),
        ),
        playerBuilder: fake.call,
      ),
    );
  }

  Future<void> chooseSource(WidgetTester tester, SourceSample sample) async {
    for (final entry in [
      find.text(sourceSamples.first.label),
      find.text(sample.label).last,
    ]) {
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pumpAndSettle();
    }
  }

  Future<void> openVideoGroup(WidgetTester tester) async {
    await tester.tap(find.text('Video and playback'));
    await tester.pumpAndSettle();
  }

  Future<void> toggleAutoPlay(WidgetTester tester) async {
    await openVideoGroup(tester);
    final autoPlay = find.descendant(
      of: find.byKey(const ValueKey('autoPlay')),
      matching: find.byType(Switch),
    );
    await tester.ensureVisible(autoPlay);
    await tester.pumpAndSettle();
    await tester.tap(autoPlay);
    await tester.pumpAndSettle();
  }

  testWidgets('a new source plays at once and is saved', (tester) async {
    await openPage(tester);
    await chooseSource(tester, sourceSamples[3]);

    expect(find.text('Apply'), findsNothing);
    expect(
      fake.configurations.last.videoSourceConfiguration,
      sourceSamples[3].build(),
    );
    expect(fake.keys.last, isNot(fake.keys.first));
    expect((await store.loadChoices()).source.id, sourceSamples[3].id);
  });

  testWidgets('a new source keeps the settings pending', (tester) async {
    await openPage(tester);
    await toggleAutoPlay(tester);
    // Back to the top, where the source menu is.
    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pumpAndSettle();
    await chooseSource(tester, sourceSamples[3]);

    expect(find.text('1 change to apply: the video restarts'), findsOneWidget);
    expect(
      fake.configurations.last.videoSourceConfiguration,
      sourceSamples[3].build(),
    );
    expect(fake.configurations.last.videoSourceConfiguration.autoPlay, isFalse);
  });

  testWidgets('the saved source opens applied, with no bar', (tester) async {
    final saved = const Choices().withValue('source', sourceSamples[3].id);
    await openPage(tester, saved: {'choices': saved.toJson()});

    expect(
      fake.configurations.first.videoSourceConfiguration,
      sourceSamples[3].build(),
    );
    expect(find.text('Apply'), findsNothing);
  });

  testWidgets(
    'Dart code shows the applied code, Copy puts it on the clipboard',
    (tester) async {
      final copied = <Object?>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text']);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final saved = const Choices().withValue('autoPlay', true);
      await openPage(tester, saved: {'choices': saved.toJson()});
      final code = dartCode(saved);

      await tester.tap(find.byTooltip('Dart code'));
      await tester.pumpAndSettle();
      expect(find.text(code), findsOneWidget);

      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(copied, [code]);
      expect(find.text('Code copied'), findsOneWidget);
    },
  );

  testWidgets('Discard hides the bar and keeps the player', (tester) async {
    await openPage(tester);
    await toggleAutoPlay(tester);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.text('Apply'), findsNothing);
    expect(fake.keys.toSet(), hasLength(1));
  });

  group('switches', () {
    final seekBar = find.widgetWithText(SwitchListTile, 'Seek bar');

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    Future<void> turnOffSeekBar(WidgetTester tester) async {
      await tapText(tester, 'Controls');
      // Closing the video group moves the rows: the seek bar may be off.
      await tester.ensureVisible(seekBar);
      await tester.pumpAndSettle();
      await tester.tap(seekBar);
      await tester.pumpAndSettle();
    }

    testWidgets('a switch waits for Apply, then reaches the player', (
      tester,
    ) async {
      await openPage(tester);
      await turnOffSeekBar(tester);

      expect(
        find.text('1 change to apply: the video restarts'),
        findsOneWidget,
      );
      expect(tester.widget<SwitchListTile>(seekBar).value, isFalse);

      await tapText(tester, 'Apply');
      expect(
        fake.configurations.last.playerUIVisibilityOptions.showSeekBar,
        isFalse,
      );
    });

    testWidgets('Default: Yes takes the switch back', (tester) async {
      await openPage(tester);
      await turnOffSeekBar(tester);
      await tapText(tester, 'Default: Yes');

      expect(find.text('Apply'), findsNothing);
      expect(find.text('Default: Yes'), findsNothing);
      expect(tester.widget<SwitchListTile>(seekBar).value, isTrue);
    });

    testWidgets('a closed group counts its changes', (tester) async {
      await openPage(tester);
      expect(find.text('1 changed'), findsNothing);

      await turnOffSeekBar(tester);
      await tapText(tester, 'Controls');

      expect(find.text('1 changed'), findsOneWidget);
    });

    testWidgets('switch and Default have a name for screen readers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await openPage(tester);
      await turnOffSeekBar(tester);

      expect(
        tester.getSemantics(seekBar),
        isSemantics(
          label:
              'Seek bar\npending'
              '\nThe bar that shows how far the video has played.'
              '\nshowSeekBar',
          hasToggledState: true,
          isToggled: false,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Default: Yes')),
        isSemantics(label: 'Default: Yes', isButton: true),
      );
      semantics.dispose();
    });
  });

  group('video and playback', () {
    Finder inRow(String key, Finder finder) =>
        find.descendant(of: find.byKey(ValueKey(key)), matching: finder);

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    FilledButton applyButton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Apply'));

    testWidgets('the group opens on video and playback, each with its icon', (
      tester,
    ) async {
      await openPage(tester);
      await openVideoGroup(tester);

      expect(find.byKey(const ValueKey('autoPlay')), findsOneWidget);
      for (final icon in [
        Icons.play_circle,
        Icons.tune,
        Icons.aspect_ratio,
        Icons.palette,
      ]) {
        expect(find.byIcon(icon), findsOneWidget);
      }
    });

    testWidgets('the default source chosen again shows no bar', (tester) async {
      await openPage(tester);
      await openVideoGroup(tester);
      await chooseSource(tester, sourceSamples.first);

      expect(find.text('Apply'), findsNothing);
    });

    testWidgets('a WebView voice shows forceWebViewOnly on, and it turns off', (
      tester,
    ) async {
      await openPage(tester);
      await openVideoGroup(tester);
      await chooseSource(tester, sourceSamples[1]);
      final forced = inRow(
        'youtubeWebView.forceWebViewOnly',
        find.byType(SwitchListTile),
      );

      expect(tester.widget<SwitchListTile>(forced).value, isTrue);
      await tap(tester, forced);
      expect(tester.widget<SwitchListTile>(forced).value, isFalse);
    });

    testWidgets('a change shows pending on its row until Apply', (
      tester,
    ) async {
      await openPage(tester);
      await openVideoGroup(tester);
      await tap(tester, inRow('autoPlay', find.byType(Switch)));

      expect(find.text('pending'), findsOneWidget);
      expect(inRow('autoPlay', find.text('pending')), findsOneWidget);

      await tap(tester, find.text('Apply'));
      expect(find.text('pending'), findsNothing);
      expect(inRow('autoPlay', find.byIcon(Icons.circle)), findsOneWidget);

      await tap(tester, inRow('autoPlay', find.byType(Switch)));
      await tap(tester, find.text('Discard'));
      expect(find.text('pending'), findsNothing);
    });

    testWidgets('a starting speed out of the available turns Apply off', (
      tester,
    ) async {
      final saved = const Choices().withValue('availablePlaybackSpeed', [
        0.5,
        1.0,
        2.0,
      ]);
      await openPage(tester, saved: {'choices': saved.toJson()});
      await openVideoGroup(tester);
      await tap(
        tester,
        inRow('availablePlaybackSpeed', find.widgetWithText(FilterChip, '1')),
      );

      expect(
        inRow(
          'initialPlaybackSpeed',
          find.text('Not among the available speeds'),
        ),
        findsOneWidget,
      );
      expect(applyButton(tester).onPressed, isNull);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Discard'))
            .onPressed,
        isNotNull,
      );
      final backToDefault = inRow(
        'availablePlaybackSpeed',
        find.widgetWithText(TextButton, 'Default: 0.5, 1, 1.25, 1.5, 2'),
      );
      expect(tester.widget<TextButton>(backToDefault).onPressed, isNotNull);
    });

    testWidgets('the asset ignores qualities out of the available', (
      tester,
    ) async {
      await openPage(tester);
      await openVideoGroup(tester);
      await tap(
        tester,
        inRow('availableQualities', find.widgetWithText(FilterChip, '720p')),
      );
      expect(find.text('Not among the available qualities'), findsOneWidget);

      await tester.dragUntilVisible(
        find.text(sourceSamples.first.label),
        find.byType(ListView),
        const Offset(0, 300),
      );
      await chooseSource(
        tester,
        sourceSamples.firstWhere((s) => s.id == 'asset-9-16'),
      );
      expect(find.text('Not among the available qualities'), findsNothing);
      expect(applyButton(tester).onPressed, isNotNull);

      await tap(tester, find.text('Apply'));
      expect(
        fake.configurations.last.videoSourceConfiguration.availableQualities,
        isNull,
      );
    });

    testWidgets('controls below a row are read with its name', (tester) async {
      final semantics = tester.ensureSemantics();
      // The asset turns the qualities off: they must still say so.
      await openPage(tester, saved: {'choices': '{"source":"asset-9-16"}'});
      await openVideoGroup(tester);
      SemanticsNode named(String key, String label) => tester.getSemantics(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == label,
          ),
        ),
      );
      // The node with the parameter's name and the nodes below it.
      Future<List<SemanticsNode>> control(String key, String name) async {
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        final parent = named(key, name);
        // The name, then the texts inside: the value beside the slider.
        expect(parent.label, startsWith(name));
        final nodes = [parent];
        for (var i = 0; i < nodes.length; i++) {
          nodes[i].visitChildren((child) {
            nodes.add(child);
            return true;
          });
        }
        return nodes;
      }

      expect(
        await control('initialVolume', 'Starting volume'),
        contains(isSemantics(isSlider: true, value: '100%', isEnabled: true)),
      );
      expect(
        await control('initialPlaybackSpeed', 'Starting speed'),
        contains(isSemantics(label: 'Starting speed\n1', isButton: true)),
      );
      expect(
        await control('preferredQualities', 'Preferred qualities'),
        contains(
          isSemantics(
            label: '144p',
            hasSelectedState: true,
            isSelected: false,
            hasEnabledState: true,
            isEnabled: false,
          ),
        ),
      );
      semantics.dispose();
    });

    testWidgets('the language menu is read as Language, with a tick', (
      tester,
    ) async {
      await openPage(tester);
      await tester.tap(find.byTooltip('Language'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CheckedPopupMenuItem<String>>(
              find.widgetWithText(CheckedPopupMenuItem<String>, 'English'),
            )
            .checked,
        isTrue,
      );

      await tester.tap(find.text('Italiano').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Lingua'), findsOneWidget);
    });

    testWidgets('moving the volume slider shows the bar', (tester) async {
      await openPage(tester);
      await openVideoGroup(tester);
      final slider = inRow('initialVolume', find.byType(Slider));
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getCenter(slider));
      await tester.pumpAndSettle();

      expect(
        find.text('1 change to apply: the video restarts'),
        findsOneWidget,
      );
      expect(inRow('initialVolume', find.text('0.5')), findsOneWidget);

      await tap(tester, find.text('Apply'));
      expect(
        fake.configurations.last.videoSourceConfiguration.initialVolume,
        0.5,
      );
    });

    testWidgets('Default on the volume takes the key out of the choices', (
      tester,
    ) async {
      final saved = const Choices().withValue('initialVolume', 0.5);
      await openPage(tester, saved: {'choices': saved.toJson()});
      await openVideoGroup(tester);
      await tap(tester, inRow('initialVolume', find.text('Default')));
      await tap(tester, find.text('Apply'));

      expect((await store.loadChoices())['initialVolume'], isNull);
      expect(
        fake.configurations.last.videoSourceConfiguration.hasExplicitVolume,
        isFalse,
      );
    });

    testWidgets('the last available speed cannot be turned off', (
      tester,
    ) async {
      await openPage(tester);
      await openVideoGroup(tester);
      Finder speed(String label) => inRow(
        'availablePlaybackSpeed',
        find.widgetWithText(FilterChip, label),
      );
      for (final label in ['0.5', '1', '1.25', '1.5']) {
        await tap(tester, speed(label));
      }

      expect(tester.widget<FilterChip>(speed('2')).onSelected, isNull);
      expect(tester.widget<FilterChip>(speed('2')).selected, isTrue);
    });

    testWidgets('the starting speed offers only the available speeds', (
      tester,
    ) async {
      final saved = const Choices().withValue('availablePlaybackSpeed', [
        1.0,
        2.0,
      ]);
      await openPage(tester, saved: {'choices': saved.toJson()});
      await openVideoGroup(tester);
      final menu = inRow(
        'initialPlaybackSpeed',
        find.byType(DropdownButton<Object>),
      );

      final items = tester.widget<DropdownButton<Object>>(menu).items!;
      expect(items.map((item) => item.value), [1.0, 2.0]);
    });

    testWidgets('the asset shows the qualities off, with the reason', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final saved = const Choices().withValue('source', 'asset-9-16');
      await openPage(tester, saved: {'choices': saved.toJson()});
      await openVideoGroup(tester);
      final chip = inRow('preferredQualities', find.byType(FilterChip)).first;
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();

      expect(
        inRow(
          'preferredQualities',
          find.text('This video has no qualities to choose from'),
        ),
        findsOneWidget,
      );
      expect(tester.widget<FilterChip>(chip).onSelected, isNull);
      expect(
        tester.getSemantics(chip),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      handle.dispose();
    });

    testWidgets('preferred out of the available turns Apply off', (
      tester,
    ) async {
      final saved = const Choices().withValue('availableQualities', const [
        OmniVideoQuality.medium480,
        OmniVideoQuality.high720,
      ]);
      await openPage(tester, saved: {'choices': saved.toJson()});
      await openVideoGroup(tester);
      await tap(tester, inRow('availableQualities', find.text('480p')));

      expect(find.text('Not among the available qualities'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Apply'))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Discard'))
            .onPressed,
        isNotNull,
      );

      // Choosing 720p as preferred makes it valid again.
      await tap(tester, inRow('preferredQualities', find.text('720p')));
      expect(find.text('Not among the available qualities'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Apply'))
            .onPressed,
        isNotNull,
      );
    });
  });

  group('screen, colors and shapes', () {
    Finder inRow(String key, Finder finder) =>
        find.descendant(of: find.byKey(ValueKey(key)), matching: finder);

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('a dot of the progress color reaches the player on Apply', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await openPage(tester);
      await tap(tester, find.text('Colors and shapes'));
      final blue = inRow('colors.active', find.byTooltip('Blue'));

      expect(
        tester.getSemantics(blue),
        isSemantics(tooltip: 'Blue', isSelected: false, isButton: true),
      );
      await tap(tester, blue);

      expect(
        find.text('1 change to apply: the video restarts'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(blue),
        isSemantics(tooltip: 'Blue', isSelected: true, isButton: true),
      );

      await tap(tester, find.text('Apply'));
      expect(
        fake.configurations.last.playerTheme.colors.active.toARGB32(),
        palette[2].toARGB32(),
      );
      semantics.dispose();
    });

    testWidgets('a null default or one off the palette starts on Default', (
      tester,
    ) async {
      await openPage(tester);
      await tap(tester, find.text('Colors and shapes'));
      bool defaultOn(String key) => tester
          .widget<ChoiceChip>(inRow(key, find.byType(ChoiceChip)))
          .selected;

      expect(defaultOn('colors.thumb'), isTrue);
      expect(defaultOn('colors.active'), isTrue);
      expect(defaultOn('colors.controlButtonIcon'), isFalse);
    });

    testWidgets('a ratio button reaches the player on Apply', (tester) async {
      await openPage(tester);
      await tap(tester, find.text('Screen and format'));
      await tap(tester, inRow('customAspectRatioNormal', find.text('1:1')));
      await tap(tester, find.text('Apply'));

      expect(
        fake
            .configurations
            .last
            .playerUIVisibilityOptions
            .customAspectRatioNormal,
        1.0,
      );
    });
  });

  group('language', () {
    const it = StringsIt();

    testWidgets('Italiano translates page and player, keeps what is pending', (
      tester,
    ) async {
      await openPage(tester);
      await toggleAutoPlay(tester);

      await tester.tap(find.byTooltip('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Italiano').last);
      await tester.pumpAndSettle();

      expect(find.text(it.title), findsOneWidget);
      expect(find.text(it.pendingChanges(1)), findsOneWidget);
      expect(fake.keys.toSet(), hasLength(2));
      final configuration = fake.configurations.last;
      expect(
        configuration.videoSourceConfiguration,
        sourceSamples.first.build(),
      );
      expect(configuration.liveLabel, it.liveLabel);
      expect(
        configuration.playerTheme.labels.errorMessage,
        it.playerLabels.errorMessage,
      );
      expect(
        configuration.playerTheme.accessibility.playButtonLabel,
        it.playerAccessibility.playButtonLabel,
      );
      expect(await SharedPreferencesAsync().getString('language'), 'it');
    });

    testWidgets('العربية turns the page right to left', (tester) async {
      await openPage(tester);

      await tester.tap(find.byTooltip('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('العربية').last);
      await tester.pumpAndSettle();

      expect(find.text(const StringsAr().title), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(ConfiguratorPage))),
        TextDirection.rtl,
      );
    });

    testWidgets('the saved language opens the page in it', (tester) async {
      await openPage(tester, saved: {'language': 'it'});

      expect(find.text(it.title), findsOneWidget);
      expect(fake.configurations.last.liveLabel, it.liveLabel);
    });

    testWidgets('the overlay page reads in English', (tester) async {
      await openPage(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Overlay'));
      await tester.pumpAndSettle();
      expect(find.text('Open video in overlay'), findsOneWidget);
    });

    testWidgets('the overlay page reads in Italian', (tester) async {
      await openPage(tester, saved: {'language': 'it'});

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text(it.overlay));
      await tester.pumpAndSettle();
      expect(find.text('Apri il video in overlay'), findsOneWidget);
    });
  });

  // Playlist goes through the same route, but its real player needs a WebView.
  testWidgets('Overlay opens in its own page with back', (tester) async {
    await openPage(tester);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Overlay'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Configurator'), findsOneWidget);
  });

  testWidgets('a 9:16 player stays within 40% of the screen height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    final store = ChoicesStore();
    await tester.pumpWidget(
      ConfiguratorApp(
        store: store,
        initialChoices: await store.loadChoices(),
        language: resolveLanguage(
          saved: await store.loadLanguage(),
          system: const Locale('en'),
        ),
        playerBuilder: ({required key, required configuration}) => AspectRatio(
          key: key,
          aspectRatio: 9 / 16,
          child: const ColoredBox(color: Color(0xFF000000)),
        ),
      ),
    );

    final player = find.byWidgetPredicate((w) => w is AspectRatio);
    expect(tester.getSize(player).height, lessThanOrEqualTo(320));
    expect(tester.getSize(find.byType(ListView)).height, greaterThan(200));
  });
}
