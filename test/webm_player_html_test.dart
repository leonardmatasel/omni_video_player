import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/src/_webm/webm_webview_player_view.dart';

void main() {
  test('URL con virgolette e < entra nell\'attributo src con escape HTML', () {
    final html = webmPlayerHtml(
      '<source src="<<videoUrl>>" type="video/webm">',
      'https://x/a"b<c.webm',
    );

    expect(html, contains('src="https://x/a&quot;b&lt;c.webm"'));
  });

  test('file con # e ? entra come URI file:// percent-encodato', () {
    final html = webmPlayerHtml(
      '<source src="<<videoUrl>>" type="video/webm">',
      '/tmp/a#b?.webm',
      isFile: true,
    );

    expect(html, contains('src="file:///tmp/a%23b%3F.webm"'));
  });

  test('la pagina parla solo dal canale OmniPlayer', () {
    final html = File('assets/webm_video_player.html').readAsStringSync();

    expect(html, isNot(contains('flutter_inappwebview')));
    expect(html, contains('OmniPlayer.postMessage'));
  });
}
