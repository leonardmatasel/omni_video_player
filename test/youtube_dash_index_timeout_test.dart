import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/src/api/youtube_video_api.dart';

void main() {
  test('readDashIndex skips a request that gets no answer in time', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    // Riceve le richieste e non risponde mai.
    server.listen((_) {});

    final url = Uri.parse('http://127.0.0.1:${server.port}/index');
    final watch = Stopwatch()..start();
    final ranges = await YouTubeService.readDashIndex(
      url,
      timeout: const Duration(milliseconds: 300),
    ).timeout(const Duration(seconds: 10));

    expect(ranges, isNull);
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
  });
}
