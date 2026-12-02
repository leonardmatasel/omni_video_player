import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:omni_video_player/omni_video_player/models/omni_video_quality.dart';
import 'package:omni_video_player/src/api/youtube_dash.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

typedef _Selection = ({
  VideoStreamInfo video,
  AudioStreamInfo? audio,
  OmniVideoQuality quality,
  Map<OmniVideoQuality, VideoStreamInfo> qualities,
});

/// No playable stream in the manifest: another attempt would get the same one.
class _NoCompatibleStreams implements Exception {
  const _NoCompatibleStreams(this.kind);

  final String kind;

  @override
  String toString() => 'Exception: No compatible YouTube $kind streams found.';
}

/// The URL to play, with its audio, and the URL of each quality.
class YouTubeStreamUrls {
  /// Built when read: the cache keeps the HLS segments, not the playlist.
  String get videoStreamUrl => _videoStreamUrl();
  final String Function() _videoStreamUrl;
  final Map<OmniVideoQuality, Uri> videoQualityUrls;
  final OmniVideoQuality currentQuality;

  /// From the real stream's `dur=`: the video URL may be a DASH or HLS `data:` URI.
  final Duration? duration;

  YouTubeStreamUrls({
    required this._videoStreamUrl,
    required this.videoQualityUrls,
    required this.currentQuality,
    this.duration,
  });
}

/// Inspired by the [`pod_player`](https://pub.dev/packages/pod_player) plugin,
/// adapted for stability with the latest `youtube_explode_dart`.
class YouTubeService {
  static YoutubeExplode? yt = kIsWeb ? null : YoutubeExplode();

  // Payload from youtube_explode_dart#389 (yt-dlp _base.py): keep versions in sync by hand.
  static const _visionOs = YoutubeApiClient({
    'context': {
      'client': {
        'clientName': 'VISIONOS',
        'clientVersion': '1.02',
        'deviceMake': 'Apple',
        'deviceModel': 'RealityDevice17,1',
        'osName': 'visionOS',
        'osVersion': '26.5.23O471',
        'userAgent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15',
        'hl': 'en',
        'timeZone': 'UTC',
        'utcOffsetMinutes': 0,
      },
    },
  }, 'https://www.youtube.com/youtubei/v1/player?prettyPrint=false');

  static final Map<String, CachedYouTubeStream> _cache = {};

  static Future<YouTubeStreamUrls> fetchVideoAndAudioUrlsCached(
    VideoId videoId, {
    required Duration timeout,
    List<OmniVideoQuality>? preferredQualities,
    List<OmniVideoQuality>? availableQualities,
    List<String>? preferredVideoFormats,
    List<String>? preferredAudioFormats,
  }) async {
    final cached = _cache[videoId.value];
    if (cached != null && cached.isValid) {
      debugPrint('Using cached YouTube stream data');
      return cached.data;
    }

    final urls = await fetchVideoAndAudioUrls(
      videoId,
      timeout: timeout,
      preferredQualities: preferredQualities,
      availableQualities: availableQualities,
      preferredVideoFormats: preferredVideoFormats,
      preferredAudioFormats: preferredAudioFormats,
    );

    _cache[videoId.value] = CachedYouTubeStream(urls);

    return urls;
  }

  /// Drops cached stream URLs for [videoId] so the next fetch re-extracts them.
  /// Called when a stream fails (e.g. HTTP 403): those URLs are ephemeral and session-bound.
  static void evict(VideoId videoId) {
    _cache.remove(videoId.value);
  }

  /// Size to start with before oEmbed answers: 9:16 for `/shorts/` URLs, else 16:9.
  static Size startSize(Uri? url) => url?.path.contains('/shorts/') ?? false
      ? const Size(720, 1280)
      : const Size(1280, 720);

  /// Real video size from YouTube oEmbed, falling back to [startSize] on any
  /// failure. Asks with the `/shorts/` form, the only one true for Shorts too,
  /// and up to 1280 px, the scale of [startSize].
  static Future<Size> fetchVideoSize(
    String videoId,
    Uri? url, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final oembed = Uri.https('www.youtube.com', '/oembed', {
      'url': 'https://www.youtube.com/shorts/$videoId',
      'format': 'json',
      'maxwidth': '1280',
      'maxheight': '1280',
    });
    try {
      final response = await http.get(oembed).timeout(timeout);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final width = (json['width'] as num).toDouble();
        final height = (json['height'] as num).toDouble();
        if (width > 0 && height > 0) return Size(width, height);
      }
    } catch (_) {
      // Best-effort: undocumented endpoint, any failure keeps the start size.
    }
    return startSize(url);
  }

  /// Fetches the HLS URL for a live YouTube stream.
  /// Errors from the underlying `youtube_explode_dart` are rethrown
  /// and should be handled by the caller. No internal logging is performed.
  static Future<String> fetchLiveStreamUrl(
    VideoId videoId,
    Duration timeout,
  ) async {
    final future = () async {
      try {
        return await retry(() => _getQuietLiveUrl(videoId), timeout: timeout);
      } catch (_) {
        rethrow;
      }
    }();

    return future;
  }

  /// Fetches the best video and audio stream URLs for [videoId], ranked by the preferred
  /// qualities and formats (e.g. 1080/720; mp4, webm; mp4a, opus).
  static Future<YouTubeStreamUrls> fetchVideoAndAudioUrls(
    VideoId videoId, {
    required Duration timeout,
    List<OmniVideoQuality>? preferredQualities,
    List<OmniVideoQuality>? availableQualities,
    List<String>? preferredVideoFormats,
    List<String>? preferredAudioFormats,
  }) {
    debugPrint(
      'Fetching YouTube video and audio streams with youtube_explode_dart...',
    );
    _Selection select(StreamManifest manifest, bool preferMuxOnly) => _select(
      manifest,
      preferMuxOnly: preferMuxOnly,
      preferredQualities: preferredQualities,
      availableQualities: availableQualities,
      preferredVideoFormats: preferredVideoFormats,
      preferredAudioFormats: preferredAudioFormats,
    );

    // One retry for manifest and stream indexes: a network error re-fetches both.
    return retry(() async {
      Future<YouTubeStreamUrls> defaultClients() async {
        final manifest = await _quiet(
          () => yt!.videos.streamsClient.getManifest(videoId),
        );
        return _streamUrls(select(manifest, true));
      }

      final manifest = await _getQuietManifest(videoId);
      if (manifest == null) return defaultClients();
      final _Selection selection;
      try {
        selection = select(manifest, false);
      } on _NoCompatibleStreams catch (e) {
        // VISIONOS senza stream utili: il muxed dei client di default.
        debugPrint(
          'Omni manifest: visionOS failed, trying default clients ($e)',
        );
        return defaultClients();
      }

      final adaptive = defaultTargetPlatform == TargetPlatform.iOS
          ? await _hlsUrls(selection)
          : await _dashUrls(selection);
      if (adaptive != null) return adaptive;

      return defaultClients();
    }, timeout: timeout);
  }

  /// Picks video, audio and quality map from [manifest] by the preferences.
  static _Selection _select(
    StreamManifest manifest, {
    required bool preferMuxOnly,
    List<OmniVideoQuality>? preferredQualities,
    List<OmniVideoQuality>? availableQualities,
    List<String>? preferredVideoFormats,
    List<String>? preferredAudioFormats,
  }) {
    // Playable by video_player: avc1, av01, mp4a; not vp09. Prefer mp4a and single-encoding streams.
    List<VideoStreamInfo> videoStreams = manifest.streams
        .whereType<MuxedStreamInfo>()
        .where((MuxedStreamInfo it) {
          return it.videoCodec.isNotEmpty && it.videoCodec.contains('avc');
        })
        .toList();

    // Restricted/kids videos (default-client manifest) only play muxed streams.
    // DASH and HLS take video-only streams: the audio is its own track.
    if (!preferMuxOnly) {
      videoStreams = manifest.streams.whereType<VideoOnlyStreamInfo>().where((
        VideoStreamInfo it,
      ) {
        return it.videoCodec.isNotEmpty && it.videoCodec.contains('avc');
      }).toList();
    }

    // Playable by video_player: mp4a; not opus. Prefer mp4a and single-encoding streams.
    final List<AudioStreamInfo> audioStreams = manifest.streams
        .whereType<AudioStreamInfo>()
        .where((AudioStreamInfo it) => it.audioCodec.isNotEmpty)
        .where((AudioStreamInfo it) => it.audioCodec.contains('mp4a'))
        .toList();

    // Convert video streams to a list of maps with relevant details
    final List<Map<String, dynamic>> availableVideoStreams = videoStreams
        .map(
          (VideoStreamInfo stream) => <String, Object>{
            'stream': stream,
            'format': stream.container.name,
            'framerate': stream.framerate,
            'bitrate': stream.bitrate,
            'videoCodec': stream.codec.parameters['codecs'].toString(),
            'quality': omniVideoQualityFromString(stream.qualityLabel),
            'size': stream.size.totalMegaBytes,
          },
        )
        .where(
          (Map<String, Object> it) =>
              (it['quality']! as OmniVideoQuality) != OmniVideoQuality.unknown,
        )
        .toList();

    availableVideoStreams.sort(_sortByQuality);

    // Convert audio streams to a list of maps with relevant details
    final List<Map<String, dynamic>> availableAudioStreams = audioStreams
        .map((AudioStreamInfo stream) {
          return <String, Object>{
            'stream': stream,
            'format': stream.container.name,
            'audioCodec': stream.codec.parameters['codecs'].toString(),
            'bitrate': stream.bitrate,
            'size': stream.size.totalMegaBytes,
          };
        })
        .where(
          (Map<String, Object> it) =>
              (it['audioCodec']! as String).contains("mp4a"),
        )
        .toList();

    // Auto-dubbed videos: when a track is flagged as the original, keep only
    // the original tracks (null track = no dubbing, kept).
    if (availableAudioStreams.any(
      (it) =>
          (it['stream'] as AudioStreamInfo).audioTrack?.audioIsDefault ?? false,
    )) {
      availableAudioStreams.removeWhere((it) {
        final track = (it['stream'] as AudioStreamInfo).audioTrack;
        return track != null && !track.audioIsDefault;
      });
    }

    // Build a map of quality → stream for all available qualities
    final Map<OmniVideoQuality, VideoStreamInfo> allQualityMap = {
      for (final video in availableVideoStreams)
        video['quality'] as OmniVideoQuality:
            video['stream'] as VideoStreamInfo,
    };

    // Filter the map to keep only the requested qualities (preferredQualities)
    Map<OmniVideoQuality, VideoStreamInfo> filteredQualityMap = allQualityMap;
    if (availableQualities != null) {
      filteredQualityMap = {
        for (final q in availableQualities)
          if (allQualityMap.containsKey(q)) q: allQualityMap[q]!,
      };
    }

    // Sorting video streams: first by size, then by quality, and finally by user preferences
    availableVideoStreams.sort(_sortBySize);
    availableVideoStreams.sort(
      (a, b) => _sortByQualityPreference(a, b, preferredQualities),
    );
    availableVideoStreams.sort(
      (a, b) => _sortByFormatPreference(
        a['format'] as String,
        b['format'] as String,
        preferredVideoFormats,
      ),
    );

    // Sorting audio streams by size and preferred formats
    availableAudioStreams.sort(_sortBySize);
    availableAudioStreams.sort(
      (a, b) => _sortByFormatPreference(
        a['format'] as String,
        b['format'] as String,
        preferredAudioFormats,
      ),
    );

    if (availableVideoStreams.isEmpty) {
      throw const _NoCompatibleStreams('video');
    }

    final selectedVideo = availableVideoStreams.first;
    final isMuxed = (selectedVideo['videoCodec'] as String).contains('mp4a');

    debugPrint(
      "Youtube video stream${preferMuxOnly ? ' (restricted/mux)' : ' (adaptive)'}: "
      "${selectedVideo['quality']} ${selectedVideo['videoCodec']} "
      "${selectedVideo['size']} MB ${selectedVideo['bitrate']} ${selectedVideo['framerate']}",
    );

    if (availableAudioStreams.isEmpty && !isMuxed) {
      throw const _NoCompatibleStreams('audio');
    }

    if (isMuxed) {
      debugPrint('Youtube audio stream: muxed in video');
    } else {
      debugPrint(
        "Youtube audio stream: ${availableAudioStreams.first['bitrate']} ${availableAudioStreams.first['audioCodec']} ${availableAudioStreams.first['size']} MB",
      );
    }

    return (
      video: selectedVideo['stream'] as VideoStreamInfo,
      audio: isMuxed
          ? null
          : availableAudioStreams.first['stream'] as AudioStreamInfo,
      quality: selectedVideo['quality'] as OmniVideoQuality,
      qualities: filteredQualityMap,
    );
  }

  static YouTubeStreamUrls _streamUrls(_Selection s) => YouTubeStreamUrls(
    videoStreamUrl: s.video.url.toString,
    videoQualityUrls: s.qualities.map((q, v) => MapEntry(q, v.url)),
    currentQuality: s.quality,
    duration: _durationFromUrl(s.video.url),
  );

  /// A DASH `data:` URI per quality, all with the same audio; null when `dur=`
  /// or the index of the chosen video or of the audio can't be read.
  static Future<YouTubeStreamUrls?> _dashUrls(_Selection s) async {
    final audio = s.audio!;
    final urls = {
      audio.url,
      s.video.url,
      for (final v in s.qualities.values) v.url,
    }.toList();
    final ranges = Map.fromIterables(
      urls,
      await Future.wait(urls.map(readDashIndex)),
    );
    final duration = _durationFromUrl(s.video.url);
    final audioRanges = ranges[audio.url];
    final videoRanges = ranges[s.video.url];
    if (duration == null || audioRanges == null || videoRanges == null) {
      final itag = audioRanges == null ? audio.tag : s.video.tag;
      debugPrint(
        'Omni manifest: DASH index unavailable, trying default clients ($itag)',
      );
      return null;
    }

    Uri mpd(VideoStreamInfo v, DashRanges r) => dashManifestUri(
      videoUrl: v.url.toString(),
      videoItag: v.tag,
      videoBandwidth: v.bitrate.bitsPerSecond,
      videoCodecs: v.codec.parameters['codecs'].toString(),
      width: v.videoResolution.width,
      height: v.videoResolution.height,
      videoRanges: r,
      audioUrl: audio.url.toString(),
      audioItag: audio.tag,
      audioBandwidth: audio.bitrate.bitsPerSecond,
      audioCodecs: audio.codec.parameters['codecs'].toString(),
      audioRanges: audioRanges,
      duration: duration,
    );

    return YouTubeStreamUrls(
      videoStreamUrl: mpd(s.video, videoRanges).toString,
      videoQualityUrls: {
        for (final MapEntry(key: q, value: v) in s.qualities.entries)
          if (ranges[v.url] case final r?) q: mpd(v, r),
      },
      currentQuality: s.quality,
      duration: duration,
    );
  }

  /// An HLS `data:` URI per quality, built when read, all with the same audio;
  /// null when `dur=` or the index of the chosen video or of the audio can't be read.
  static Future<YouTubeStreamUrls?> _hlsUrls(_Selection s) async {
    final audio = s.audio!;
    final sizes = {
      audio.url: audio.size.totalBytes,
      s.video.url: s.video.size.totalBytes,
      for (final v in s.qualities.values) v.url: v.size.totalBytes,
    };
    final indexes = Map.fromIterables(
      sizes.keys,
      await Future.wait(
        sizes.entries.map((e) => _readHlsIndex(e.key, e.value)),
      ),
    );
    final duration = _durationFromUrl(s.video.url);
    final audioIndex = indexes[audio.url];
    final videoIndex = indexes[s.video.url];
    if (duration == null || audioIndex == null || videoIndex == null) {
      final itag = audioIndex == null ? audio.tag : s.video.tag;
      debugPrint(
        'Omni manifest: HLS index unavailable, trying default clients ($itag)',
      );
      return null;
    }

    Uri playlist(VideoStreamInfo v, HlsStream index) => hlsManifestUri(
      video: index,
      audio: audioIndex,
      bandwidth: v.bitrate.bitsPerSecond + audio.bitrate.bitsPerSecond,
      codecs:
          '${v.codec.parameters['codecs']},${audio.codec.parameters['codecs']}',
      width: v.videoResolution.width,
      height: v.videoResolution.height,
    );

    return YouTubeStreamUrls(
      videoStreamUrl: () => playlist(s.video, videoIndex).toString(),
      videoQualityUrls: _LazyUris({
        for (final MapEntry(key: q, value: v) in s.qualities.entries)
          if (indexes[v.url] case final index?) q: () => playlist(v, index),
      }),
      currentQuality: s.quality,
      duration: duration,
    );
  }

  /// Box ranges from the first 2 KB of [url]; null on a status other than
  /// 200/206, or after [timeout] (that quality is skipped). Network errors
  /// propagate, for the outer retry.
  @visibleForTesting
  static Future<DashRanges?> readDashIndex(
    Uri url, {
    Duration timeout = const Duration(seconds: 4),
  }) => _withClient(timeout, (client) async {
    final head = await _readRange(client, url, 0, 2047);
    return head == null ? null : dashIndexRanges(head);
  });

  /// Init and `sidx` segments of [url], a stream of [totalBytes]; null as for
  /// [readDashIndex], or when the `sidx` can't be read.
  static Future<HlsStream?> _readHlsIndex(
    Uri url,
    int totalBytes, {
    Duration timeout = const Duration(seconds: 4),
  }) => _withClient(timeout, (client) async {
    final head = await _readRange(client, url, 0, 2047);
    final ranges = head == null ? null : dashIndexRanges(head);
    if (head == null || ranges == null) return null;

    final box = ranges.indexEnd < head.length
        ? head.sublist(ranges.indexStart, ranges.indexEnd + 1)
        : await _readRange(client, url, ranges.indexStart, ranges.indexEnd);
    final segments = box == null
        ? null
        : sidxSegments(
            box,
            boxStart: ranges.indexStart,
            totalBytes: totalBytes,
          );
    return segments == null
        ? null
        : (url: url.toString(), initEnd: ranges.initEnd, segments: segments);
  });

  /// Runs [read] on its own client, null after [timeout].
  static Future<T?> _withClient<T>(
    Duration timeout,
    Future<T?> Function(http.Client client) read,
  ) async {
    final client = http.Client();
    try {
      return await read(client).timeout(timeout, onTimeout: () => null);
    } finally {
      client.close();
    }
  }

  /// Bytes [start]..[end] of [url], fewer if the body is shorter; null on a
  /// status other than 200/206. A 200 sends the file from 0: its first [start] bytes go.
  static Future<List<int>?> _readRange(
    http.Client client,
    Uri url,
    int start,
    int end,
  ) async {
    final request = http.Request('GET', url)
      ..headers['Range'] = 'bytes=$start-$end';
    final response = await client.send(request);
    if (response.statusCode != 200 && response.statusCode != 206) {
      return null;
    }

    final from = response.statusCode == 200 ? start : 0;
    final to = from + end - start + 1;
    final bytes = <int>[];
    await for (final chunk in response.stream) {
      bytes.addAll(chunk);
      if (bytes.length >= to) break;
    }
    return bytes.sublist(min(from, bytes.length), min(to, bytes.length));
  }

  /// The real length from the stream's `dur=`: AVFoundation can report double
  /// it on YouTube's adaptive streams (#88).
  static Duration? _durationFromUrl(Uri url) {
    final seconds = double.tryParse(url.queryParameters['dur'] ?? '');
    return seconds == null
        ? null
        : Duration(milliseconds: (seconds * 1000).round());
  }

  static Future<bool> isLiveVideoYoutube(VideoId videoId) async {
    try {
      final videoMetaData = await retry(() => yt!.videos.get(videoId));
      return videoMetaData.isLive;
    } catch (e) {
      return false;
    }
  }

  static Future<Video?> getVideoYoutubeDetails(VideoId videoId) async {
    try {
      return await yt!.videos.get(videoId);
    } catch (e) {
      return null;
    }
  }

  /// Helper method to sort streams by file size.
  static int _sortBySize(Map<String, dynamic> a, Map<String, dynamic> b) {
    final double sizeA = a['size'] as double;
    final double sizeB = b['size'] as double;

    return sizeA.compareTo(sizeB);
  }

  /// Helper method to sort streams by video quality.
  static int _sortByQuality(Map<String, dynamic> a, Map<String, dynamic> b) {
    final OmniVideoQuality qualityA = a['quality'] as OmniVideoQuality;
    final OmniVideoQuality qualityB = b['quality'] as OmniVideoQuality;
    return qualityA.compareTo(qualityB);
  }

  /// Helper method to prioritize preferred video qualities.
  static int _sortByQualityPreference(
    Map<String, dynamic> a,
    Map<String, dynamic> b,
    List<OmniVideoQuality>? qualities,
  ) {
    final OmniVideoQuality qualityA = a['quality'] as OmniVideoQuality;
    final OmniVideoQuality qualityB = b['quality'] as OmniVideoQuality;

    // If a preferred quality list is provided
    if (qualities != null && qualities.isNotEmpty) {
      final indexA = qualities.indexOf(qualityA);
      final indexB = qualities.indexOf(qualityB);

      final isAPreferred = indexA != -1;
      final isBPreferred = indexB != -1;

      if (isAPreferred && isBPreferred) {
        // Both qualities are in the preferred list: preserve the given order
        return indexA.compareTo(indexB);
      } else if (isAPreferred) {
        // Only A is preferred: it should come first
        return -1;
      } else if (isBPreferred) {
        // Only B is preferred: it should come first
        return 1;
      }

      // Neither is preferred: sort by descending quality (higher index = higher quality)
      return qualityB.index.compareTo(qualityA.index);
    }

    // No preference list: sort all by descending quality
    return qualityB.index.compareTo(qualityA.index);
  }

  /// Helper method to prioritize preferred formats.
  static int _sortByFormatPreference(
    String formatA,
    String formatB,
    List<String>? formats,
  ) {
    if (formats != null && formats.isNotEmpty) {
      final bool aPreferred = formats.contains(formatA);
      final bool bPreferred = formats.contains(formatB);
      if (aPreferred && !bPreferred) return -1;
      if (!aPreferred && bPreferred) return 1;
    }
    return 0;
  }

  static Future<String> _getQuietLiveUrl(VideoId id) {
    return runZoned(
      () => yt!.videos.streamsClient.getHttpLiveStreamUrl(id),
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) {
          // drop any lines that look like retry‑logs
          if (line.toLowerCase().contains('retry')) return;
          parent.print(zone, line);
        },
      ),
    );
  }

  /// Runs [action] with youtube_explode's retry lines dropped from the log.
  static Future<T> _quiet<T>(Future<T> Function() action) {
    return runZoned(
      action,
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) {
          if (line.toLowerCase().contains('retry')) return;
          parent.print(zone, line);
        },
      ),
    );
  }

  /// The VISIONOS manifest; null when VISIONOS refuses, for the default clients.
  static Future<StreamManifest?> _getQuietManifest(VideoId videoId) {
    return _quiet(() async {
      try {
        return await yt!.videos.streamsClient.getManifest(
          videoId,
          ytClients: [_visionOs],
        );
      } catch (e) {
        // Transient/network failures must NOT trigger the mux-only fallback:
        // let the outer retry() try VISIONOS again, otherwise a normal video
        // would be silently downgraded to ~360p muxed on a single network blip.
        if (e is SocketException ||
            e is TimeoutException ||
            e is http.ClientException ||
            e is TransientFailureException) {
          rethrow;
        }
        debugPrint(
          'Omni manifest: visionOS failed, trying default clients ($e)',
        );
        return null;
      }
    });
  }

  Future<ImageProvider<Object>?> loadYoutubeThumbnail(String? url) async {
    if (url == null) return null;

    final videoId = VideoId(url).value;
    final thumbUrl = "https://i3.ytimg.com/vi/$videoId/sddefault.jpg";

    try {
      final response = await http.head(Uri.parse(thumbUrl));
      if (response.statusCode == 200) return NetworkImage(thumbUrl);
    } catch (_) {
      // silently fail
    }
    return null;
  }
}

Future<T> retry<T>(
  Future<T> Function() action, {
  int retries = 5,
  Duration delay = const Duration(milliseconds: 200),
  Duration timeout = const Duration(seconds: 30),
}) async {
  int attempt = 0;

  final future = () async {
    while (true) {
      try {
        return await action();
      } catch (e) {
        // Private, removed, restricted or no playable stream: another attempt
        // gets the same answer.
        if (e is VideoUnplayableException || e is _NoCompatibleStreams) rethrow;
        attempt++;
        if (attempt >= retries) rethrow;
        await Future.delayed(delay * attempt);
      }
    }
  }();

  return future.timeout(
    timeout,
    onTimeout: () => throw TimeoutException(
      "Retry block timed out after ${timeout.inSeconds} seconds",
    ),
  );
}

/// Each URI built when read: the cache keeps the segments, not the playlists.
class _LazyUris extends UnmodifiableMapBase<OmniVideoQuality, Uri> {
  _LazyUris(this._build);

  final Map<OmniVideoQuality, Uri Function()> _build;

  @override
  Iterable<OmniVideoQuality> get keys => _build.keys;

  @override
  Uri? operator [](Object? key) => _build[key]?.call();
}

class CachedYouTubeStream {
  final YouTubeStreamUrls data;
  final DateTime cachedAt;

  CachedYouTubeStream(this.data) : cachedAt = DateTime.now();

  bool get isValid => DateTime.now().difference(cachedAt) < Duration(hours: 1);
}
