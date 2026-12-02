import 'package:example/pages/overlay_video.dart';
import 'package:example/strings/strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';

void main() {
  for (final MapEntry(key: code, value: strings) in Strings.all.entries) {
    test('the overlay player reads in $code', () {
      final configuration = overlayConfiguration(strings);

      expect(configuration.liveLabel, strings.liveLabel);
      expect(
        configuration.playerTheme.labels.errorMessage,
        strings.playerLabels.errorMessage,
      );
      expect(
        configuration.playerTheme.accessibility.playButtonLabel,
        strings.playerAccessibility.playButtonLabel,
      );
    });
  }

  test('the overlay player is in Italian', () {
    final configuration = overlayConfiguration(Strings.of('it'));

    expect(configuration.liveLabel, 'IN DIRETTA');
    expect(
      configuration.playerTheme.labels.errorMessage,
      'Si è verificato un errore nel caricamento del video.',
    );
  });

  testWidgets('popping the page removes the player overlay', (tester) async {
    final strings = Strings.of('en');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const OverlayVideo()),
            ),
            child: const Text('apri'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('apri'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(strings.openOverlay));
    await tester.pumpAndSettle();
    expect(find.byType(OmniVideoPlayer), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    // Senza piattaforma video il player ritenta l'init un numero fisso di volte: si drenano.
    await tester.pump(const Duration(seconds: 2));

    expect(find.byType(OmniVideoPlayer), findsNothing);
  });
}
