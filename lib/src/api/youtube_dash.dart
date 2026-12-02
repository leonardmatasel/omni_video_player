import 'dart:convert';
import 'dart:math';

int _u32(List<int> b, int o) =>
    (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

/// Intervalli in byte di init (da 0) e indice `sidx` di uno stream MP4.
typedef DashRanges = ({int initEnd, int indexStart, int indexEnd});

/// Scorre i box MP4 di [bytes] fino a `sidx`; null se `moov` o l'intestazione
/// di `sidx` mancano o escono dai byte dati. Il corpo di `sidx` puo' uscirne.
DashRanges? dashIndexRanges(List<int> bytes) {
  int? initEnd;
  var offset = 0;
  while (offset + 8 <= bytes.length) {
    final size = _u32(bytes, offset);
    final end = offset + size;
    if (size < 8) return null;
    final type = String.fromCharCodes(bytes, offset + 4, offset + 8);
    if (type == 'sidx') {
      return initEnd == null
          ? null
          : (initEnd: initEnd, indexStart: offset, indexEnd: end - 1);
    }
    if (end > bytes.length) return null;
    if (type == 'moov') initEnd = end - 1;
    if (type == 'moof' || type == 'mdat') return null;
    offset = end;
  }
  return null;
}

/// Segmento di uno stream MP4: byte assoluti e durata.
typedef HlsSegment = ({int offset, int size, double seconds});

/// Uno stream per la playlist HLS: URL, fine dell'init e segmenti del `sidx`.
typedef HlsStream = ({String url, int initEnd, List<HlsSegment> segments});

/// Segmenti del box `sidx` [box], che comincia a [boxStart] nel file; null se
/// il box e' illeggibile o i segmenti non finiscono esattamente a [totalBytes].
List<HlsSegment>? sidxSegments(
  List<int> box, {
  required int boxStart,
  required int totalBytes,
}) {
  int u32(int o) => _u32(box, o);
  // Moltiplicazione, non shift: sul web gli shift sono a 32 bit.
  int u64(int o) => u32(o) * 0x100000000 + u32(o + 4);

  if (box.length < 12) return null;
  final boxSize = u32(0);
  final wide = box[8] == 1;
  final header = wide ? 40 : 32;
  if (boxSize < header || box.length < boxSize) return null;
  final timescale = u32(16);
  final firstOffset = wide ? u64(28) : u32(24);
  final count = (box[header - 2] << 8) | box[header - 1];
  if (timescale == 0 || count == 0 || header + count * 12 > boxSize) {
    return null;
  }

  var offset = boxStart + boxSize + firstOffset;
  final segments = <HlsSegment>[];
  for (var p = header; p < header + count * 12; p += 12) {
    if (box[p] & 0x80 != 0) return null;
    final size = u32(p) & 0x7fffffff;
    segments.add((offset: offset, size: size, seconds: u32(p + 4) / timescale));
    offset += size;
  }
  return offset == totalBytes ? segments : null;
}

/// Master HLS con un video e un audio; master e media playlist come `data:`.
Uri hlsManifestUri({
  required HlsStream video,
  required HlsStream audio,
  required int bandwidth,
  required String codecs,
  required int width,
  required int height,
}) {
  String media(HlsStream s) {
    final longest = s.segments.map((e) => e.seconds).reduce(max);
    return [
      '#EXTM3U',
      '#EXT-X-VERSION:7',
      '#EXT-X-TARGETDURATION:${longest.ceil()}',
      '#EXT-X-PLAYLIST-TYPE:VOD',
      '#EXT-X-MEDIA-SEQUENCE:0',
      '#EXT-X-INDEPENDENT-SEGMENTS',
      '#EXT-X-MAP:URI="${s.url}",BYTERANGE="${s.initEnd + 1}@0"',
      for (final e in s.segments) ...[
        '#EXTINF:${e.seconds.toStringAsFixed(3)},',
        '#EXT-X-BYTERANGE:${e.size}@${e.offset}',
        s.url,
      ],
      '#EXT-X-ENDLIST',
      '',
    ].join('\n');
  }

  Uri data(String text) => Uri.dataFromString(
    text,
    mimeType: 'application/vnd.apple.mpegurl',
    encoding: utf8,
    base64: true,
  );

  return data(
    [
      '#EXTM3U',
      '#EXT-X-VERSION:7',
      '#EXT-X-INDEPENDENT-SEGMENTS',
      '#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="a",NAME="audio",DEFAULT=YES,'
          'AUTOSELECT=YES,URI="${data(media(audio))}"',
      '#EXT-X-STREAM-INF:BANDWIDTH=$bandwidth,CODECS="$codecs",'
          'RESOLUTION=${width}x$height,AUDIO="a"',
      '${data(media(video))}',
      '',
    ].join('\n'),
  );
}

/// MPD on-demand con un video e un audio, come URI `data:` base64.
Uri dashManifestUri({
  required String videoUrl,
  required int videoItag,
  required int videoBandwidth,
  required String videoCodecs,
  required int width,
  required int height,
  required DashRanges videoRanges,
  required String audioUrl,
  required int audioItag,
  required int audioBandwidth,
  required String audioCodecs,
  required DashRanges audioRanges,
  required Duration duration,
}) {
  String set(String rep, String url, DashRanges r) =>
      '<AdaptationSet>$rep'
      '<BaseURL>${const HtmlEscape(HtmlEscapeMode.element).convert(url)}</BaseURL>'
      '<SegmentBase indexRange="${r.indexStart}-${r.indexEnd}">'
      '<Initialization range="0-${r.initEnd}"/></SegmentBase>'
      '</Representation></AdaptationSet>';

  final seconds = (duration.inMilliseconds / 1000).toStringAsFixed(3);
  final mpd =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="static" '
      'profiles="urn:mpeg:dash:profile:isoff-on-demand:2011" '
      'minBufferTime="PT1.5S" mediaPresentationDuration="PT${seconds}S">'
      '<Period>'
      '${set('<Representation id="$videoItag" bandwidth="$videoBandwidth" codecs="$videoCodecs" mimeType="video/mp4" width="$width" height="$height">', videoUrl, videoRanges)}'
      '${set('<Representation id="$audioItag" bandwidth="$audioBandwidth" codecs="$audioCodecs" mimeType="audio/mp4">', audioUrl, audioRanges)}'
      '</Period></MPD>';
  return Uri.dataFromString(
    mpd,
    mimeType: 'application/dash+xml',
    base64: true,
  );
}
