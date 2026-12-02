import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:http_parser/http_parser.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_others/generic_playback_controller.dart';
import 'package:omni_video_player/src/_youtube/_utils/youtube_initializer.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_controller.dart';
import 'package:omni_video_player/src/api/youtube_video_api.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:youtube_explode_dart/src/videos/streams/models/audio_track.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'support/fake_video_player_platform.dart';

final _id = VideoId('Cp4RRAEgpeU');

Uri _url(int itag, {bool dur = true}) => Uri.parse(
  'https://rr1.googlevideo.com/videoplayback?itag=$itag&a=1${dur ? '&dur=212.500' : ''}',
);

VideoOnlyStreamInfo _video(int itag, int height, {bool dur = true}) =>
    VideoOnlyStreamInfo(
      _id,
      itag,
      _url(itag, dur: dur),
      StreamContainer.mp4,
      FileSize(height * 1000),
      Bitrate(height * 2000),
      'avc1.4d401f',
      '${height}p',
      VideoQuality.values.byName(switch (height) {
        1080 => 'high1080',
        720 => 'high720',
        _ => 'medium480',
      }),
      VideoResolution(height * 16 ~/ 9, height),
      const Framerate(30),
      const [],
      MediaType.parse('video/mp4; codecs="avc1.4d401f"'),
    );

final _audio = AudioOnlyStreamInfo(
  _id,
  140,
  _url(140),
  StreamContainer.mp4,
  const FileSize(5000),
  const Bitrate(128000),
  'mp4a.40.2',
  'medium',
  const [],
  MediaType.parse('audio/mp4; codecs="mp4a.40.2"'),
  null,
);

AudioOnlyStreamInfo _dub(
  int itag,
  String lang, {
  required bool isDefault,
  required int size,
}) => AudioOnlyStreamInfo(
  _id,
  itag,
  _url(itag),
  StreamContainer.mp4,
  FileSize(size),
  const Bitrate(128000),
  'mp4a.40.2',
  'medium',
  const [],
  MediaType.parse('audio/mp4; codecs="mp4a.40.2"'),
  AudioTrack(displayName: lang, id: lang, audioIsDefault: isDefault),
);

final _muxed = MuxedStreamInfo(
  _id,
  18,
  _url(18),
  StreamContainer.mp4,
  const FileSize(9000),
  const Bitrate(500000),
  'mp4a.40.2',
  'avc1.42001E',
  '360p',
  VideoQuality.medium360,
  const VideoResolution(640, 360),
  const Framerate(30),
  MediaType.parse('video/mp4; codecs="avc1.42001E, mp4a.40.2"'),
);

VideoOnlyStreamInfo _vp9(int height) => VideoOnlyStreamInfo(
  _id,
  248,
  _url(248),
  StreamContainer.webM,
  FileSize(height * 1000),
  Bitrate(height * 2000),
  'vp09.00.40.08',
  '${height}p',
  VideoQuality.medium480,
  VideoResolution(height * 16 ~/ 9, height),
  const Framerate(30),
  const [],
  MediaType.parse('video/webm; codecs="vp9"'),
);

/// Manifest VISIONOS con 1080/720/480 avc e audio mp4a; ai client di default
/// il solo muxed 360p.
List<StreamInfo> Function(List<YoutubeApiClient>?) _manifest({
  bool dur = true,
}) =>
    (clients) => clients == null
    ? [_muxed]
    : [
        _video(137, 1080, dur: dur),
        _video(136, 720),
        _video(135, 480),
        _audio,
        _muxed,
      ];

List<int> _box(int size, String type) => [
  size >> 24 & 0xff,
  size >> 16 & 0xff,
  size >> 8 & 0xff,
  size & 0xff,
  ...type.codeUnits,
  ...List.filled(size - 8, 0),
];

/// I primi 2 KB misurati: `ftyp@0+28 moov@28+714 sidx@742+536`.
final _index = [
  ..._box(28, 'ftyp'),
  ..._box(714, 'moov'),
  ..._box(536, 'sidx'),
  ...List.filled(2048 - 1278, 0),
];

/// Serve i 2 KB di ogni stream; `serve` sostituisce la risposta per itag.
final List<http.BaseRequest> _requests = [];
MockClient _cdn([http.Response? Function(int itag)? serve]) =>
    MockClient((request) async {
      _requests.add(request);
      final itag = int.parse(request.url.queryParameters['itag']!);
      return serve?.call(itag) ?? http.Response.bytes(_index, 206);
    });

Future<YouTubeStreamUrls> _fetch(MockClient cdn) => http.runWithClient(
  () => YouTubeService.fetchVideoAndAudioUrls(
    _id,
    timeout: const Duration(seconds: 10),
    preferredQualities: [OmniVideoQuality.high1080],
  ),
  () => cdn,
);

String _mpd(Object uri) => Uri.parse(uri.toString()).data!.contentAsString();

List<int> _u32(int v) => [
  v >> 24 & 0xff,
  v >> 16 & 0xff,
  v >> 8 & 0xff,
  v & 0xff,
];

/// Testa di uno stream di [total] byte: `ftyp`, `moov`, poi a 742 un `sidx`
/// v0 con [entries] voci da 5 s che finiscono a [total].
List<int> _head(int total, {int entries = 2}) {
  final sidxSize = 32 + entries * 12;
  final first = 742 + sidxSize;
  final each = (total - first) ~/ entries;
  return [
    ..._box(28, 'ftyp'),
    ..._box(714, 'moov'),
    ..._u32(sidxSize),
    ...'sidx'.codeUnits,
    ..._u32(0), // versione 0, flag
    ..._u32(1), // reference_ID
    ..._u32(1000), // timescale
    ..._u32(0), // earliest_presentation_time
    ..._u32(0), // first_offset
    0, 0, entries >> 8, entries & 0xff,
    for (var i = 0; i < entries; i++) ...[
      ..._u32(i == entries - 1 ? total - first - each * i : each),
      ..._u32(5000),
      ..._u32(0x90000000),
    ],
  ];
}

/// `FileSize` degli stream di `_manifest()`, per itag.
const _sizes = {137: 1080000, 136: 720000, 135: 480000, 140: 5000};

/// Serve i `Range` chiusi di ogni stream da [_head]; `serve` sostituisce la
/// risposta per itag e `Range`.
MockClient _hlsCdn({
  int entries = 2,
  http.Response? Function(int itag, String range)? serve,
}) => MockClient((request) async {
  _requests.add(request);
  final itag = int.parse(request.url.queryParameters['itag']!);
  final range = request.headers['Range']!;
  if (serve?.call(itag, range) case final response?) return response;
  final [start, end] = range.substring(6).split('-').map(int.parse).toList();
  final head = _head(_sizes[itag]!, entries: entries);
  return http.Response.bytes([
    for (var i = start; i <= end; i++) i < head.length ? head[i] : 0,
  ], 206);
});

/// Testi delle playlist audio e video di una master HLS `data:`.
({String audio, String video}) _hls(Object uri) {
  final lines = _mpd(uri).split('\n');
  final media = lines.firstWhere((l) => l.startsWith('#EXT-X-MEDIA:'));
  final video = lines.indexWhere((l) => l.startsWith('#EXT-X-STREAM-INF:'));
  return (
    audio: _mpd(media.split('URI="').last.replaceAll('"', '')),
    video: _mpd(lines[video + 1]),
  );
}

/// Registra il clientName di ogni `getManifest`; `fail` decide se lanciare,
/// `streams` cosa contiene il manifest.
class _FakeStreams implements StreamClient {
  _FakeStreams(this.fail, this.streams);

  final Object? Function(List<YoutubeApiClient>? ytClients) fail;
  final List<StreamInfo> Function(List<YoutubeApiClient>? ytClients) streams;
  final List<List<String>?> calls = [];

  @override
  Future<StreamManifest> getManifest(
    dynamic videoId, {
    List<YoutubeApiClient>? ytClients,
    bool requireWatchPage = true,
    bool fullManifest = false,
  }) async {
    calls.add(
      ytClients
          ?.map(
            (c) =>
                ((c.payload['context'] as Map)['client'] as Map)['clientName']
                    as String,
          )
          .toList(),
    );
    final error = fail(ytClients);
    if (error != null) throw error;
    return StreamManifest(streams(ytClients));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeVideos implements VideoClient {
  _FakeVideos(this.streamsClient, this.isLive);

  @override
  final _FakeStreams streamsClient;
  final bool isLive;

  @override
  Future<Video> get(dynamic videoId) async => Video(
    _id,
    'titolo',
    'autore',
    ChannelId('UCuAXFkgsw1L7xaCfnd5JJOw'),
    null,
    null,
    null,
    '',
    null,
    ThumbnailSet(_id.value),
    null,
    const Engagement(0, null, null),
    isLive,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeYt implements YoutubeExplode {
  _FakeYt(this.streams, this.isLive);

  final _FakeStreams streams;
  final bool isLive;

  @override
  VideoClient get videos => _FakeVideos(streams, isLive);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Il manifest vuoto fa lanciare la selezione: e' l'esito atteso dei casi che
/// arrivano a sceglierne gli stream.
final _noStreams = throwsA(
  isA<Exception>().having(
    (e) => e.toString(),
    'message',
    contains('No compatible YouTube video streams found.'),
  ),
);

_FakeStreams _useFake(
  Object? Function(List<YoutubeApiClient>?) fail, {
  List<StreamInfo> Function(List<YoutubeApiClient>?)? manifest,
  bool isLive = false,
}) {
  final original = YouTubeService.yt;
  final streams = _FakeStreams(fail, manifest ?? (_) => const []);
  YouTubeService.yt = _FakeYt(streams, isLive);
  addTearDown(() {
    YouTubeService.yt = original;
    debugDefaultTargetPlatformOverride = null;
  });
  return streams;
}

void main() {
  const timeout = Duration(seconds: 10);

  test('fuori da iOS la prima getManifest chiede solo VISIONOS', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final streams = _useFake((_) => null);

    await expectLater(
      YouTubeService.fetchVideoAndAudioUrls(_id, timeout: timeout),
      _noStreams,
    );
    expect(streams.calls, [
      ['VISIONOS'],
      null,
    ]);
  });

  test(
    'un errore non di rete di VISIONOS passa ai client di default',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final streams = _useFake(
        (clients) =>
            clients != null ? VideoUnplayableException.unplayable(_id) : null,
      );

      await expectLater(
        YouTubeService.fetchVideoAndAudioUrls(_id, timeout: timeout),
        _noStreams,
      );
      expect(streams.calls, [
        ['VISIONOS'],
        null,
      ]);
    },
  );

  test('un errore di rete su VISIONOS si rilancia senza ripiego', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final streams = _useFake((_) => const SocketException('rete'));

    await expectLater(
      YouTubeService.fetchVideoAndAudioUrls(_id, timeout: timeout),
      throwsA(isA<SocketException>()),
    );
    // Il retry esterno ne fa 5, tutte su VISIONOS.
    expect(streams.calls, everyElement(['VISIONOS']));
    expect(streams.calls, hasLength(5));
  });

  test('un 5xx di YouTube su VISIONOS si ritenta, senza ripiego', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final streams = _useFake((_) => TransientFailureException('5xx'));

    await expectLater(
      YouTubeService.fetchVideoAndAudioUrls(_id, timeout: timeout),
      throwsA(isA<TransientFailureException>()),
    );
    expect(streams.calls, everyElement(['VISIONOS']));
    expect(streams.calls, hasLength(5));
  });

  test(
    'un 429 di YouTube su VISIONOS va al muxed dei client di default',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final streams = _useFake(
        (clients) =>
            clients != null ? RequestLimitExceededException('429') : null,
        manifest: _manifest(),
      );

      final urls = await _fetch(_cdn());

      expect(streams.calls, [
        ['VISIONOS'],
        null,
      ]);
      expect(urls.videoStreamUrl, _url(18).toString());
    },
  );

  test(
    'VISIONOS senza avc video-only va al muxed dei client di default',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final streams = _useFake(
        (_) => null,
        manifest: (clients) =>
            clients == null ? [_muxed] : [_vp9(1080), _vp9(720), _audio],
      );

      final urls = await _fetch(_cdn());

      expect(streams.calls, [
        ['VISIONOS'],
        null,
      ]);
      expect(urls.videoStreamUrl, _url(18).toString());
      expect(_requests, isEmpty);
    },
  );

  test('la getManifest di ripiego zittisce i log di retry', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    _useFake((clients) {
      if (clients == null) debugPrint('retry 1');
      return null;
    }, manifest: _manifest(dur: false));
    final lines = <String>[];

    await runZoned(
      () => _fetch(_cdn()),
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => lines.add(line),
      ),
    );

    expect(lines.where((line) => line.contains('retry')), isEmpty);
  });

  group('WebView', () {
    Future<Object?> initialize({bool enableFallback = true}) async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final platform = FakeVideoPlayerPlatform();
      VideoPlayerPlatform.instance = platform;
      addTearDown(platform.close);
      addTearDown(() => YouTubeService.evict(_id));
      final source = VideoSourceConfiguration.youtube(
        videoUrl: Uri.parse('https://www.youtube.com/watch?v=${_id.value}'),
        webView: YoutubeWebViewConfiguration(enableFallback: enableFallback),
      );
      final config = VideoPlayerConfiguration(videoSourceConfiguration: source);
      return http.runWithClient(
        () => YouTubeInitializer(
          config: config,
          callbacks: const VideoPlayerCallbacks(),
          sourceConfig: source,
        ).initialize(),
        () => _cdn(),
      );
    }

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      YouTubeService.evict(_id);
    });

    test('una diretta va alla WebView, senza chiedere il manifest', () async {
      final streams = _useFake(
        (_) => null,
        manifest: _manifest(),
        isLive: true,
      );

      final controller = await initialize();

      expect(controller, isA<YouTubeWebViewController>());
      expect(streams.calls, isEmpty);
    });

    test('un errore con enableFallback va alla WebView', () async {
      _useFake((_) => Exception('boom'));

      final controller = await initialize();

      expect(controller, isA<YouTubeWebViewController>());
    });

    test('un errore senza enableFallback esce', () async {
      _useFake((_) => Exception('boom'));

      await expectLater(
        initialize(enableFallback: false),
        throwsA(isA<Exception>()),
      );
    });
  });

  test(
    'la cache evita una seconda richiesta di stream per lo stesso video',
    () async {
      YouTubeService.evict(_id);
      addTearDown(() => YouTubeService.evict(_id));
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final streams = _useFake((_) => null, manifest: _manifest());

      for (var i = 0; i < 2; i++) {
        await http.runWithClient(
          () => YouTubeService.fetchVideoAndAudioUrlsCached(
            _id,
            timeout: timeout,
          ),
          () => _cdn(),
        );
      }

      expect(streams.calls, [
        ['VISIONOS'],
      ]);
    },
  );

  test('su iOS VISIONOS per primo', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final streams = _useFake((_) => null);

    await expectLater(
      YouTubeService.fetchVideoAndAudioUrls(_id, timeout: timeout),
      _noStreams,
    );
    expect(streams.calls, [
      ['VISIONOS'],
      null,
    ]);
  });

  group('DASH', () {
    setUp(() {
      _requests.clear();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
    });

    test(
      'Android: un data: DASH per qualita\', tutti con lo stesso audio',
      () async {
        _useFake((_) => null, manifest: _manifest());

        final urls = await _fetch(_cdn());

        expect(urls.currentQuality, OmniVideoQuality.high1080);
        expect(urls.duration, const Duration(milliseconds: 212500));
        expect(_mpd(urls.videoStreamUrl), contains('<Representation id="137"'));
        expect(urls.videoQualityUrls.keys, {
          OmniVideoQuality.high1080,
          OmniVideoQuality.high720,
          OmniVideoQuality.medium480,
        });
        for (final MapEntry(key: q, value: uri)
            in urls.videoQualityUrls.entries) {
          expect(uri.data!.mimeType, 'application/dash+xml');
          final mpd = _mpd(uri);
          final itag = {
            OmniVideoQuality.high1080: 137,
            OmniVideoQuality.high720: 136,
            OmniVideoQuality.medium480: 135,
          }[q];
          expect(mpd, contains('<Representation id="$itag"'));
          expect(mpd, contains('<Representation id="140"'));
          expect(mpd, contains('<SegmentBase indexRange="742-1277">'));
        }
      },
    );

    test('una qualita\' senza indice esce dalla mappa', () async {
      _useFake((_) => null, manifest: _manifest());

      final urls = await _fetch(
        _cdn((itag) => itag == 135 ? http.Response('', 403) : null),
      );

      expect(urls.videoQualityUrls.keys, {
        OmniVideoQuality.high1080,
        OmniVideoQuality.high720,
      });
    });

    test('readDashIndex legge un corpo sotto i 2 KB', () async {
      final short = [
        ..._box(28, 'ftyp'),
        ..._box(714, 'moov'),
        ..._u32(536),
        ...'sidx'.codeUnits,
      ];

      final ranges = await http.runWithClient(
        () => YouTubeService.readDashIndex(_url(137)),
        () => _cdn((_) => http.Response.bytes(short, 206)),
      );

      expect(ranges, (initEnd: 741, indexStart: 742, indexEnd: 1277));
    });

    test('sidx oltre i 2 KB arriva al .mpd', () async {
      _useFake((_) => null, manifest: _manifest());
      final long = [
        ..._box(28, 'ftyp'),
        ..._box(714, 'moov'),
        ..._box(10436, 'sidx'),
      ].take(2048).toList();

      final urls = await _fetch(_cdn((_) => http.Response.bytes(long, 206)));

      final mpd = _mpd(urls.videoQualityUrls[OmniVideoQuality.high720]!);
      expect(mpd, contains('<SegmentBase indexRange="742-11177">'));
    });

    test(
      'con una traccia originale si tiene solo quella, anche se piu\' grande',
      () async {
        _useFake(
          (_) => null,
          manifest: (clients) => clients == null
              ? [_muxed]
              : [
                  _video(136, 720),
                  _dub(139, 'it', isDefault: false, size: 3000),
                  _dub(140, 'en', isDefault: true, size: 5000),
                ],
        );

        final urls = await _fetch(_cdn());

        final mpd = _mpd(urls.videoStreamUrl);
        expect(mpd, contains('<Representation id="140"'));
        expect(mpd, isNot(contains('<Representation id="139"')));
      },
    );

    test(
      'senza traccia originale si sceglie fra tutte le tracce audio',
      () async {
        _useFake(
          (_) => null,
          manifest: (clients) => clients == null
              ? [_muxed]
              : [
                  _video(136, 720),
                  _dub(139, 'it', isDefault: false, size: 3000),
                  _dub(140, 'en', isDefault: false, size: 5000),
                ],
        );

        final urls = await _fetch(_cdn());

        final mpd = _mpd(urls.videoStreamUrl);
        expect(mpd, contains('<Representation id="139"'));
      },
    );

    test('i 2 KB si chiedono con Range e un 200 intero si taglia', () async {
      _useFake((_) => null, manifest: _manifest());
      // sidx oltre i 2 KB: letto intero il 720 avrebbe l'indice.
      final whole = [
        ..._box(28, 'ftyp'),
        ..._box(714, 'moov'),
        ..._box(1400, 'free'),
        ..._box(536, 'sidx'),
      ];

      final urls = await _fetch(
        _cdn((itag) => itag == 136 ? http.Response.bytes(whole, 200) : null),
      );

      expect(
        _requests.map((r) => r.headers['Range']),
        everyElement('bytes=0-2047'),
      );
      expect(_requests, hasLength(4));
      expect(
        urls.videoQualityUrls.keys,
        isNot(contains(OmniVideoQuality.high720)),
      );
    });

    final fallbacks = <String, (bool, http.Response? Function(int))>{
      'byte della qualita\' scelta senza sidx': (
        true,
        (itag) => itag == 137
            ? http.Response.bytes([
                ..._box(28, 'ftyp'),
                ..._box(714, 'moov'),
              ], 206)
            : null,
      ),
      'audio a 403': (
        true,
        (itag) => itag == 140 ? http.Response('', 403) : null,
      ),
      'dur= assente': (false, (_) => null),
    };
    for (final MapEntry(key: name, value: (dur, serve)) in fallbacks.entries) {
      test('$name: muxed dai client di default', () async {
        final streams = _useFake((_) => null, manifest: _manifest(dur: dur));

        final urls = await _fetch(_cdn(serve));

        expect(streams.calls, [
          ['VISIONOS'],
          null,
        ]);
        expect(urls.videoStreamUrl, _url(18).toString());
        expect(urls.currentQuality, OmniVideoQuality.medium360);
      });
    }

    test(
      'un errore di rete sugli indici si rilancia e il retry rifa\' tutto',
      () async {
        final streams = _useFake((_) => null, manifest: _manifest());

        await expectLater(
          _fetch(MockClient((_) async => throw http.ClientException('rete'))),
          throwsA(isA<http.ClientException>()),
        );
        expect(streams.calls, hasLength(5));
        expect(streams.calls, everyElement(['VISIONOS']));
      },
    );

    test(
      'l\'inizializzatore passa la durata del dur= come durata nota',
      () async {
        _useFake((_) => null, manifest: _manifest());
        TestWidgetsFlutterBinding.ensureInitialized();
        final platform = FakeVideoPlayerPlatform();
        VideoPlayerPlatform.instance = platform;
        addTearDown(platform.close);
        addTearDown(() => YouTubeService.evict(_id));
        final config = VideoPlayerConfiguration(
          videoSourceConfiguration: VideoSourceConfiguration.youtube(
            videoUrl: Uri.parse('https://www.youtube.com/watch?v=${_id.value}'),
          ),
        );

        final controller = await http.runWithClient(
          () => YouTubeInitializer(
            config: config,
            callbacks: const VideoPlayerCallbacks(),
            sourceConfig: config.videoSourceConfiguration,
          ).initialize(),
          () => _cdn(),
        );
        addTearDown(controller!.dispose);

        expect(controller, isA<GenericPlaybackController>());
        expect(controller.duration, const Duration(milliseconds: 212500));
      },
    );
  });

  group('HLS iOS', () {
    setUp(() {
      _requests.clear();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    });

    test(
      'un data: HLS col video scelto e l\'audio, una voce per segmento',
      () async {
        _useFake((_) => null, manifest: _manifest());

        final urls = await _fetch(_hlsCdn());

        expect(
          urls.videoStreamUrl,
          startsWith(
            'data:application/vnd.apple.mpegurl;charset=utf-8;base64,',
          ),
        );
        expect(urls.currentQuality, OmniVideoQuality.high1080);
        expect(urls.duration, const Duration(milliseconds: 212500));
        final (:audio, :video) = _hls(urls.videoStreamUrl);
        expect(
          video,
          contains('#EXT-X-MAP:URI="${_url(137)}",BYTERANGE="742@0"'),
        );
        expect('#EXT-X-BYTERANGE:'.allMatches(video), hasLength(2));
        expect(video, contains('#EXT-X-BYTERANGE:539601@540399\n${_url(137)}'));
        expect(audio, contains('#EXT-X-MAP:URI="${_url(140)}"'));
        expect('#EXT-X-BYTERANGE:'.allMatches(audio), hasLength(2));
        // I sidx stanno nei 2 KB: una richiesta per stream.
        expect(
          _requests.map((r) => r.headers['Range']),
          everyElement('bytes=0-2047'),
        );
        expect(_requests, hasLength(4));
      },
    );

    test(
      'la mappa ha le sole qualita\' leggibili, ognuna con la sua playlist',
      () async {
        _useFake((_) => null, manifest: _manifest());

        final urls = await _fetch(
          _hlsCdn(
            serve: (itag, _) => itag == 135 ? http.Response('', 403) : null,
          ),
        );

        expect(urls.videoQualityUrls.keys, {
          OmniVideoQuality.high1080,
          OmniVideoQuality.high720,
        });
        final (:audio, :video) = _hls(
          urls.videoQualityUrls[OmniVideoQuality.high720]!,
        );
        expect(video, contains('#EXT-X-MAP:URI="${_url(136)}"'));
        expect(audio, contains('#EXT-X-MAP:URI="${_url(140)}"'));
      },
    );

    test(
      'un sidx oltre i 2 KB si legge con una seconda Range chiusa',
      () async {
        _useFake((_) => null, manifest: _manifest());

        final urls = await _fetch(_hlsCdn(entries: 200));

        // sidx@742, 32 + 200 * 12 byte.
        expect(_requests.map((r) => r.headers['Range']).toSet(), {
          'bytes=0-2047',
          'bytes=742-3173',
        });
        expect(_requests, hasLength(8));
        expect(
          '#EXT-X-BYTERANGE:'.allMatches(_hls(urls.videoStreamUrl).video),
          hasLength(200),
        );
      },
    );

    final second = <String, (http.Response, bool)>{
      'un 403': (http.Response('', 403), false),
      'un corpo piu\' corto del box': (
        http.Response.bytes(
          _head(720000, entries: 200).sublist(742, 3000),
          206,
        ),
        false,
      ),
      'un 200 col file intero': (
        http.Response.bytes(_head(720000, entries: 200), 200),
        true,
      ),
      'un 200 piu\' corto di start': (
        http.Response.bytes(_head(720000, entries: 200).sublist(0, 500), 200),
        false,
      ),
    };
    for (final MapEntry(key: name, value: (response, kept)) in second.entries) {
      test(
        'seconda richiesta, $name: il 720 ${kept ? 'resta' : 'esce'}',
        () async {
          _useFake((_) => null, manifest: _manifest());

          final urls = await _fetch(
            _hlsCdn(
              entries: 200,
              serve: (itag, range) =>
                  itag == 136 && range != 'bytes=0-2047' ? response : null,
            ),
          );

          expect(
            urls.videoQualityUrls.containsKey(OmniVideoQuality.high720),
            kept,
          );
        },
      );
    }

    test('un errore di rete sulla seconda richiesta si rilancia', () async {
      final streams = _useFake((_) => null, manifest: _manifest());

      await expectLater(
        _fetch(
          _hlsCdn(
            entries: 200,
            serve: (_, range) => range != 'bytes=0-2047'
                ? throw http.ClientException('rete')
                : null,
          ),
        ),
        throwsA(isA<http.ClientException>()),
      );
      expect(streams.calls, hasLength(5));
      expect(streams.calls, everyElement(['VISIONOS']));
    });

    for (final itag in [137, 140]) {
      test('indice illeggibile dell\'itag $itag: muxed 360p', () async {
        final streams = _useFake((_) => null, manifest: _manifest());

        final urls = await _fetch(
          _hlsCdn(
            serve: (i, _) =>
                i == itag ? http.Response.bytes(_index, 206) : null,
          ),
        );

        expect(streams.calls, [
          ['VISIONOS'],
          null,
        ]);
        expect(urls.videoStreamUrl, _url(18).toString());
      });
    }

    test(
      'iOS: VISIONOS rifiuta → muxed 360p, nessuna lettura di indici',
      () async {
        final streams = _useFake(
          (clients) =>
              clients != null ? VideoUnplayableException.unplayable(_id) : null,
          manifest: _manifest(),
        );

        final urls = await _fetch(_hlsCdn());

        expect(streams.calls, [
          ['VISIONOS'],
          null,
        ]);
        expect(urls.videoStreamUrl, _url(18).toString());
        expect(_requests, isEmpty);
      },
    );
  });
}
