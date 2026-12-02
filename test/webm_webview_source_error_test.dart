import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _templateAsset =
    'packages/omni_video_player/assets/webm_video_player.html';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String html;

  setUpAll(() async {
    html = await rootBundle.loadString(_templateAsset);
  });

  test('un <source> che fallisce manda PlayerError, non solo il <video>', () {
    expect(html, contains("var source = player.querySelector('source');"));
    expect(html, contains("source.addEventListener('error'"));
    expect(html, contains("'Source failed to load'"));
  });

  test('play() rifiutato manda PlayerError solo per NotSupportedError', () {
    expect(html, contains('var p = player.play();'));
    expect(html, contains('.catch('));
    expect(html, contains("e.name === 'NotSupportedError'"));
    expect(html, contains("e.name !== 'AbortError'"));
  });
}
