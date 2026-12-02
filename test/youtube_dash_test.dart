import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/src/api/youtube_dash.dart';

/// Header dei box MP4 (dimensione 32 bit big-endian + tipo), corpo a zero.
List<int> boxes(List<(String, int)> spec) => [
  for (final (type, size) in spec) ...[
    (size >> 24) & 0xff,
    (size >> 16) & 0xff,
    (size >> 8) & 0xff,
    size & 0xff,
    ...ascii.encode(type),
    ...List.filled(size > 8 ? size - 8 : 0, 0),
  ],
];

List<int> _u32(int v) => [
  (v >> 24) & 0xff,
  (v >> 16) & 0xff,
  (v >> 8) & 0xff,
  v & 0xff,
];

List<int> _u64(int v) => [..._u32(v ~/ 0x100000000), ..._u32(v % 0x100000000)];

/// Box `sidx` con le voci (tipo, dimensione, durata); tempo a 32 o 64 bit.
List<int> sidx({
  int version = 0,
  int timescale = 1000,
  int firstOffset = 0,
  required List<(int, int, int)> refs,
}) {
  final wide = version == 1 ? _u64 : _u32;
  final body = [
    version,
    0,
    0,
    0,
    ..._u32(1),
    ..._u32(timescale),
    ...wide(0),
    ...wide(firstOffset),
    0,
    0,
    (refs.length >> 8) & 0xff,
    refs.length & 0xff,
    for (final (type, size, duration) in refs) ...[
      ..._u32((type << 31) | size),
      ..._u32(duration),
      ..._u32(0x90000000),
    ],
  ];
  return [..._u32(body.length + 8), ...ascii.encode('sidx'), ...body];
}

void main() {
  group('sidxSegments', () {
    const refs = [(0, 1000, 5005), (0, 2000, 4004), (0, 1500, 2500)];

    test('reads offset, size and seconds of each reference', () {
      final box = sidx(firstOffset: 10, refs: refs);
      final end = 742 + box.length;
      expect(sidxSegments(box, boxStart: 742, totalBytes: end + 10 + 4500), [
        (offset: end + 10, size: 1000, seconds: 5.005),
        (offset: end + 1010, size: 2000, seconds: 4.004),
        (offset: end + 3010, size: 1500, seconds: 2.5),
      ]);
    });

    test('version 1 gives the segments of the same box in version 0', () {
      final v0 = sidx(firstOffset: 10, refs: refs);
      final v1 = sidx(version: 1, firstOffset: 10, refs: refs);
      // Il box in versione 1 e' piu' lungo di 8 byte: finisce piu' avanti.
      expect(
        sidxSegments(v1, boxStart: 734, totalBytes: 742 + v0.length + 4510),
        sidxSegments(v0, boxStart: 742, totalBytes: 742 + v0.length + 4510),
      );
    });

    test('null when the box cannot be read', () {
      List<HlsSegment>? read(List<int> box, {int extra = 4500}) =>
          sidxSegments(box, boxStart: 0, totalBytes: box.length + extra);
      final box = sidx(refs: refs);
      expect(read(box), isNotNull);
      expect(read(box.sublist(0, box.length - 1)), isNull, reason: 'truncated');
      expect(read(box.sublist(0, 20)), isNull, reason: 'header cut');
      final overflow = [...box]..[31] = 4;
      expect(read(overflow), isNull, reason: 'refs past the bytes');
      expect(read(sidx(timescale: 0, refs: refs)), isNull);
      expect(read(sidx(refs: []), extra: 0), isNull, reason: 'no refs');
      expect(read(sidx(refs: [...refs, (1, 100, 1000)]), extra: 4600), isNull);
      expect(read(box, extra: 4499), isNull, reason: 'ends after the file');
      expect(read(box, extra: 4501), isNull, reason: 'ends before the file');
    });
  });

  group('hlsManifestUri', () {
    const video = (
      url: 'https://rr1.googlevideo.com/videoplayback?itag=136&dur=213.5',
      initEnd: 741,
      segments: [
        (offset: 1278, size: 1000, seconds: 5.005),
        (offset: 2278, size: 2000, seconds: 4.0),
      ],
    );
    const audio = (
      url: 'https://rr1.googlevideo.com/videoplayback?itag=140',
      initEnd: 631,
      segments: [(offset: 1000, size: 300, seconds: 10.0)],
    );
    final uri = hlsManifestUri(
      video: video,
      audio: audio,
      bandwidth: 1630000,
      codecs: 'avc1.4d401f,mp4a.40.2',
      width: 1280,
      height: 720,
    );
    const mime = 'data:application/vnd.apple.mpegurl;charset=utf-8;base64,';
    final master = uri.data!.contentAsString().split('\n');
    String nested(String line) => RegExp(r'data:[^"\s]+').stringMatch(line)!;

    test('master cites audio and video playlists as data URIs', () {
      expect(uri.toString(), startsWith(mime));
      final media = master.singleWhere((l) => l.startsWith('#EXT-X-MEDIA:'));
      expect(
        media,
        startsWith(
          '#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="a",NAME="audio",'
          'DEFAULT=YES,AUTOSELECT=YES,URI="$mime',
        ),
      );
      final i = master.indexWhere((l) => l.startsWith('#EXT-X-STREAM-INF:'));
      expect(
        master[i],
        '#EXT-X-STREAM-INF:BANDWIDTH=1630000,CODECS="avc1.4d401f,mp4a.40.2",'
        'RESOLUTION=1280x720,AUDIO="a"',
      );
      expect(master[i + 1], startsWith(mime));
      expect(
        Uri.parse(nested(media)).data!.contentAsString(),
        contains('BYTERANGE="632@0"'),
      );
    });

    test('media playlist has one byte range per segment on the url', () {
      final i = master.indexWhere((l) => l.startsWith('#EXT-X-STREAM-INF:'));
      final lines = Uri.parse(master[i + 1]).data!.contentAsString().split('\n')
        ..removeWhere((l) => l.isEmpty);
      expect(lines, [
        '#EXTM3U',
        '#EXT-X-VERSION:7',
        '#EXT-X-TARGETDURATION:6',
        '#EXT-X-PLAYLIST-TYPE:VOD',
        '#EXT-X-MEDIA-SEQUENCE:0',
        '#EXT-X-INDEPENDENT-SEGMENTS',
        '#EXT-X-MAP:URI="${video.url}",BYTERANGE="742@0"',
        '#EXTINF:5.005,',
        '#EXT-X-BYTERANGE:1000@1278',
        video.url,
        '#EXTINF:4.000,',
        '#EXT-X-BYTERANGE:2000@2278',
        video.url,
        '#EXT-X-ENDLIST',
      ]);
    });
  });

  group('dashIndexRanges', () {
    test('reads init and index from the measured boxes', () {
      final bytes = boxes([('ftyp', 28), ('moov', 714), ('sidx', 536)]);
      expect(dashIndexRanges(bytes), (
        initEnd: 741,
        indexStart: 742,
        indexEnd: 1277,
      ));
    });

    test('reads a sidx whose body runs past the 2 KB given', () {
      // Il range copre tutto il sidx; dei suoi byte se ne leggono 2048.
      final bytes = boxes([('ftyp', 28), ('moov', 714), ('sidx', 10436)])
          .take(2048)
          .toList();
      expect(dashIndexRanges(bytes), (
        initEnd: 741,
        indexStart: 742,
        indexEnd: 11177,
      ));
    });

    test('stops at sidx even when more bytes follow', () {
      final bytes = boxes([
        ('ftyp', 28),
        ('moov', 714),
        ('sidx', 536),
        ('moof', 100),
      ]);
      expect(dashIndexRanges(bytes)?.indexEnd, 1277);
    });

    test('null without sidx', () {
      expect(
        dashIndexRanges(boxes([('ftyp', 28), ('moov', 714), ('mdat', 64)])),
        isNull,
      );
    });

    test('null when moov or the sidx header go past the given bytes', () {
      final all = boxes([('ftyp', 28), ('moov', 714), ('sidx', 536)]);
      expect(dashIndexRanges(all.sublist(0, 500)), isNull);
      expect(dashIndexRanges(all.sublist(0, 745)), isNull);
      expect(dashIndexRanges(all.sublist(0, 1000))?.indexEnd, 1277);
    });

    test('null with a truncated header or a size below 8', () {
      final all = boxes([('ftyp', 28), ('moov', 714)]);
      expect(dashIndexRanges(all.sublist(0, 30)), isNull);
      expect(dashIndexRanges(boxes([('ftyp', 28), ('moov', 4)])), isNull);
    });
  });

  group('dashManifestUri', () {
    final uri = dashManifestUri(
      videoUrl: 'https://rr1.googlevideo.com/videoplayback?itag=136&dur=213.5',
      videoItag: 136,
      videoBandwidth: 1500000,
      videoCodecs: 'avc1.4d401f',
      width: 1280,
      height: 720,
      videoRanges: (initEnd: 741, indexStart: 742, indexEnd: 1277),
      audioUrl: 'https://rr1.googlevideo.com/videoplayback?itag=140&x=1',
      audioItag: 140,
      audioBandwidth: 130000,
      audioCodecs: 'mp4a.40.2',
      audioRanges: (initEnd: 631, indexStart: 632, indexEnd: 999),
      duration: const Duration(milliseconds: 213500),
    );

    test('is a base64 data URI that decodes to the mpd', () {
      expect(uri.toString(), startsWith('data:application/dash+xml;base64,'));
      expect(uri.data!.contentAsString(), startsWith('<?xml'));
    });

    test('writes a static on-demand mpd with video and audio', () {
      final mpd = uri.data!.contentAsString();
      expect(mpd, contains('type="static"'));
      expect(mpd, contains('urn:mpeg:dash:profile:isoff-on-demand:2011'));
      expect(mpd, contains('mediaPresentationDuration="PT213.500S"'));
      expect('<AdaptationSet'.allMatches(mpd), hasLength(2));
      expect(
        mpd,
        contains(
          '<Representation id="136" bandwidth="1500000" codecs="avc1.4d401f" '
          'mimeType="video/mp4" width="1280" height="720">',
        ),
      );
      expect(
        mpd,
        contains(
          '<Representation id="140" bandwidth="130000" codecs="mp4a.40.2" '
          'mimeType="audio/mp4">',
        ),
      );
      expect(
        mpd,
        contains(
          '<BaseURL>https://rr1.googlevideo.com/videoplayback?itag=136&amp;dur=213.5</BaseURL>',
        ),
      );
      expect(
        mpd,
        contains(
          '<SegmentBase indexRange="742-1277"><Initialization range="0-741"/></SegmentBase>',
        ),
      );
      expect(
        mpd,
        contains(
          '<SegmentBase indexRange="632-999"><Initialization range="0-631"/></SegmentBase>',
        ),
      );
    });
  });
}
