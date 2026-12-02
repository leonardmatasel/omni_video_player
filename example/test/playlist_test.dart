import 'package:example/pages/playlist.dart';
import 'package:example/strings/strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';

void main() {
  for (final MapEntry(key: code, value: strings) in Strings.all.entries) {
    test('the playlist player reads in $code', () {
      final theme = playlistTheme(strings);

      expect(theme.accessibility.previousTrackLabel, strings.previousSong);
      expect(theme.accessibility.nextTrackLabel, strings.nextSong);
      expect(
        theme.accessibility.playButtonLabel,
        strings.playerAccessibility.playButtonLabel,
      );
      expect(theme.labels.errorMessage, strings.playerLabels.errorMessage);
    });
  }

  test('the playlist track labels are in Italian', () {
    final theme = playlistTheme(Strings.of('it'));

    expect(theme.accessibility.previousTrackLabel, 'Brano precedente');
    expect(theme.accessibility.nextTrackLabel, 'Brano successivo');
  });

  testWidgets('the playlist live label is in Italian', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('it'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [for (final code in Strings.all.keys) Locale(code)],
        home: const Playlist(),
      ),
    );
    // Senza piattaforma video il player ritenta l'init un numero fisso di volte: si drenano.
    await tester.pump(const Duration(seconds: 2));

    final playlist = tester.widget<OmniVideoPlaylist>(
      find.byType(OmniVideoPlaylist),
    );
    expect(playlist.playerConfiguration.liveLabel, 'IN DIRETTA');

    // I tentativi di manifest di YouTube, senza rete nel test, si drenano prima di chiudere.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 60));
  });
}
