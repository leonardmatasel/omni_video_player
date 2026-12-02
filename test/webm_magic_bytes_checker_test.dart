import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omni_video_player/src/_webm/webm_magic_bytes_checker.dart';

// URL senza estensione: il controllo deve sniffare i byte.
final _url = 'https://cdn.example.com/stream/abc123';
const _ebml = [0x1A, 0x45, 0xDF, 0xA3];

// Come una sorgente protetta: 401 senza Authorization, i 4 byte EBML con.
MockClient _protected(List<http.Request> seen) => MockClient((request) async {
  seen.add(request);
  if (request.headers['Authorization'] != 'Bearer t') {
    return http.Response('', 401);
  }
  return http.Response.bytes(_ebml, 206);
});

void main() {
  test('senza httpHeaders una sorgente protetta non è WebM', () async {
    final result = await http.runWithClient(
      () => WebmMagicBytesChecker.isNetworkWebm(_url),
      () => _protected([]),
    );
    expect(result, isFalse);
  });

  test(
    'con httpHeaders la GET manda Authorization e Range, ed è WebM',
    () async {
      final seen = <http.Request>[];
      final result = await http.runWithClient(
        () => WebmMagicBytesChecker.isNetworkWebm(
          _url,
          httpHeaders: {'Authorization': 'Bearer t'},
        ),
        () => _protected(seen),
      );
      expect(result, isTrue);
      expect(seen.single.headers['Authorization'], 'Bearer t');
      expect(seen.single.headers['Range'], 'bytes=0-3');
    },
  );

  test(
    'con Range ignorato si legge solo il primo pezzo, non il corpo',
    () async {
      var pulled = 0;
      Stream<List<int>> body() async* {
        for (var i = 0; i < 100; i++) {
          await Future<void>.delayed(Duration.zero);
          pulled++;
          yield i == 0 ? [..._ebml, 0, 0] : List.filled(1024, 0);
        }
      }

      final result = await http.runWithClient(
        () => WebmMagicBytesChecker.isNetworkWebm(_url),
        () => MockClient.streaming((_, _) async {
          return http.StreamedResponse(body(), 200);
        }),
      );
      expect(result, isTrue);
      expect(pulled, lessThan(10));
    },
  );

  testWidgets('una GET che non risponde dà false dopo 3 secondi', (
    tester,
  ) async {
    bool? result;
    unawaited(
      http.runWithClient(
        () => WebmMagicBytesChecker.isNetworkWebm(_url).then((v) => result = v),
        () => MockClient.streaming(
          (_, _) => Completer<http.StreamedResponse>().future,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2999));
    expect(result, isNull);
    await tester.pump(const Duration(milliseconds: 1));
    expect(result, isFalse);
  });
}
