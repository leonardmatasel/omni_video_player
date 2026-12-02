import 'package:example/choices.dart';
import 'package:example/choices_store.dart';
import 'package:example/configurator_page.dart';
import 'package:example/sources.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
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
    final choices = await store.loadChoices();
    await tester.pumpWidget(
      MaterialApp(
        home: ConfiguratorPage(
          store: store,
          initialChoices: choices,
          playerBuilder: fake.call,
        ),
      ),
    );
  }

  Future<void> chooseSource(WidgetTester tester, SourceSample sample) async {
    await tester.tap(find.text(sourceSamples.first.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(sample.label).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a new source waits for Apply', (tester) async {
    await openPage(tester);
    await chooseSource(tester, sourceSamples[3]);

    expect(find.text('1 change to apply: the video restarts'), findsOneWidget);
    expect(
      fake.configurations.last.videoSourceConfiguration,
      sourceSamples.first.build(),
    );
    expect(fake.keys.toSet(), hasLength(1));
  });

  testWidgets('Apply recreates the player with the new source', (tester) async {
    await openPage(tester);
    await chooseSource(tester, sourceSamples[3]);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(
      fake.configurations.last.videoSourceConfiguration,
      sourceSamples[3].build(),
    );
    expect(fake.keys.last, isNot(fake.keys.first));
    expect(find.text('Apply'), findsNothing);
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

  testWidgets('Apply saves the new source', (tester) async {
    await openPage(tester);
    await chooseSource(tester, sourceSamples[3]);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect((await store.loadChoices()).source.id, sourceSamples[3].id);
  });

  testWidgets('Discard hides the bar and keeps the player', (tester) async {
    await openPage(tester);
    await chooseSource(tester, sourceSamples[3]);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.text('Apply'), findsNothing);
    expect(find.text(sourceSamples.first.label), findsOneWidget);
    expect(fake.keys.toSet(), hasLength(1));
    expect(
      fake.configurations.last.videoSourceConfiguration,
      sourceSamples.first.build(),
    );
  });

  group('switches', () {
    final seekBar = find.widgetWithText(SwitchListTile, 'Seek bar');

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    Future<void> turnOffSeekBar(WidgetTester tester) async {
      await tapText(tester, 'Controls');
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
              'Seek bar\nThe bar that shows how far the video has played.'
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

  // Playlist goes through the same route, but its real player needs a WebView.
  testWidgets('Overlay opens in its own page with back', (tester) async {
    await openPage(tester);

    await tester.tap(find.text('Overlay'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Configurator'), findsOneWidget);
  });
}
