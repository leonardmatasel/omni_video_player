import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/widgets/controls/video_quality_menu_button.dart';

final _icons = OmniVideoPlayerThemeData().icons;

Widget _button(
  List<OmniVideoQuality>? qualities, {
  OmniVideoQuality? current,
}) => MaterialApp(
  home: Scaffold(
    body: OmniVideoPlayerTheme(
      data: OmniVideoPlayerThemeData(),
      child: Center(
        child: VideoQualityMenuButton(
          qualityList: qualities,
          currentQuality: current,
          onQualitySelected: (_) {},
          onStartInteraction: () {},
          onEndInteraction: () {},
        ),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byIcon(_icons.qualityChangeButton));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('without a quality list the menu opens and Esc closes it', (
    tester,
  ) async {
    await tester.pumpWidget(_button(null));

    await _open(tester);
    expect(find.text('auto'), findsOne);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('auto'), findsNothing);
  });

  testWidgets(
    'an empty quality list opens the auto row, focused, Esc closes it',
    (tester) async {
      await tester.pumpWidget(_button([]));

      await _open(tester);
      expect(find.text('auto'), findsOne);
      expect(
        Focus.of(tester.element(find.text('auto'))).hasPrimaryFocus,
        isTrue,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('auto'), findsNothing);
    },
  );

  testWidgets('without a quality list Tab stays in the menu', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OmniVideoPlayerTheme(
            data: OmniVideoPlayerThemeData(),
            child: Row(
              children: [
                TextButton(onPressed: () {}, child: const Text('behind')),
                VideoQualityMenuButton(
                  qualityList: null,
                  currentQuality: null,
                  onQualitySelected: (_) {},
                  onStartInteraction: () {},
                  onEndInteraction: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(
      Focus.of(tester.element(find.text('behind'))).hasPrimaryFocus,
      isFalse,
    );
    expect(Focus.of(tester.element(find.text('auto'))).hasPrimaryFocus, isTrue);
  });

  testWidgets('with a current quality the menu opens and Esc closes it', (
    tester,
  ) async {
    await tester.pumpWidget(
      _button([
        OmniVideoQuality.medium360,
        OmniVideoQuality.high720,
      ], current: OmniVideoQuality.medium360),
    );

    await _open(tester);
    expect(find.text('360p'), findsOne);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('360p'), findsNothing);
  });

  testWidgets('with qualities but no current one Esc closes it too', (
    tester,
  ) async {
    await tester.pumpWidget(
      _button([OmniVideoQuality.medium360, OmniVideoQuality.high720]),
    );

    await _open(tester);
    expect(find.text('360p'), findsOne);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('360p'), findsNothing);
  });
}
