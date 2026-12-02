import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:omni_video_player/omni_video_player/models/omni_video_quality.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class _ManifestResult {
  final StreamManifest manifest;
  final bool usedRestrictedFallback;

  const _ManifestResult({
    required this.manifest,
    required this.usedRestrictedFallback,
  });
}

/// Represents the URLs for both video and audio streams.
class YouTubeStreamUrls {
  final String videoStreamUrl;
  final String? audioStreamUrl;
  final Map<OmniVideoQuality, Uri> videoQualityUrls;
  final OmniVideoQuality currentQuality;

  YouTubeStreamUrls({
    required this.videoStreamUrl,
    required this.audioStreamUrl,
    required this.videoQualityUrls,
    required this.currentQuality,
  });
}

/// This service is inspired by the [`pod_player`](https://pub.dev/packages/pod_player) plugin.
///
/// Specifically, it refers to the following implementation (with bug fixes
/// introduced in more recent versions of the `youtube_explode_dart` library):
///
/// https://github.com/newtaDev/pod_player/blob/f3ea20e044d50bac6f35ac408edd65276f534540/lib/src/utils/video_apis.dart#L123
///
/// The applied modifications aim to ensure greater stability and compatibility
/// with the latest versions of the `youtube_explode_dart` package.
class YouTubeService {
  static YoutubeExplode? yt = kIsWeb ? null : YoutubeExplode();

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

  /// Drops any cached stream URLs for [videoId] so the next fetch re-extracts
  /// fresh googlevideo URLs. Called when a stream fails (e.g. HTTP 403): those
  /// URLs are ephemeral and IP/session-bound, so a cached one that starts
  /// failing would otherwise keep failing for the whole cache TTL — the reason
  /// "restarting the app sometimes fixes it" (a restart clears this cache).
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

  /// Fetches the best available video and audio stream URLs based on preferences.
  ///
  /// - [videoId]: The ID of the YouTube video.
  /// - [preferredQualities]: A list of preferred video quality levels (e.g., 1080, 720).
  /// - [preferredVideoFormats]: A list of preferred video formats (e.g., mp4, webm).
  /// - [preferredAudioFormats]: A list of preferred audio formats (e.g., mp4a, opus).
  static Future<YouTubeStreamUrls> fetchVideoAndAudioUrls(
    VideoId videoId, {
    required Duration timeout,
    List<OmniVideoQuality>? preferredQualities,
    List<OmniVideoQuality>? availableQualities,
    List<String>? preferredVideoFormats,
    List<String>? preferredAudioFormats,
  }) async {
    final future = () async {
      debugPrint(
        'Fetching YouTube video and audio streams with youtube_explode_dart...',
      );
      final _ManifestResult manifestResult = await retry(
        () => _getQuietManifest(videoId),
        timeout: timeout,
      );
      final StreamManifest manifest = manifestResult.manifest;
      final bool preferMuxOnly = manifestResult.usedRestrictedFallback;

      // Filter video streams based on codec compatibility
      // working with videoPlayer: [avc1, av01, mp4a]
      // NOT working with videoPlayer: [vp09]
      // NOTE: mp4a is the fastest and the ones with a single encoding should be preferred
      List<VideoStreamInfo> videoStreams = manifest.streams
          .whereType<MuxedStreamInfo>()
          .where((MuxedStreamInfo it) {
            return it.videoCodec.isNotEmpty && it.videoCodec.contains('avc');
          })
          .toList();

      // bug of video_player iOS reference: https://github.com/flutter/flutter/issues/126760
      // Restricted/kids videos (default-client manifest) only play muxed streams.
      if (!preferMuxOnly && (videoStreams.isEmpty || !Platform.isIOS)) {
        videoStreams = manifest.streams.whereType<VideoStreamInfo>().where((
          VideoStreamInfo it,
        ) {
          return it.videoCodec.isNotEmpty && it.videoCodec.contains('avc');
        }).toList();
      }

      // Filter audio streams based on codec compatibility
      // working with videoPlayer: [mp4a]
      // not working with videoPlayer: [opus]
      // NOTE: prefer mp4a and those with a single encoding
      final List<AudioStreamInfo> audioStreams = manifest.streams
          .whereType<AudioStreamInfo>()
          .where((AudioStreamInfo it) => it.audioCodec.isNotEmpty)
          .where((AudioStreamInfo it) => it.audioCodec.contains('mp4a'))
          .toList();

      // Convert video streams to a list of maps with relevant details
      final List<Map<String, dynamic>> availableVideoStreams = videoStreams
          .map(
            (VideoStreamInfo stream) => <String, Object>{
              'url': stream.url.toString(),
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
                (it['quality']! as OmniVideoQuality) !=
                OmniVideoQuality.unknown,
          )
          .toList();

      availableVideoStreams.sort(_sortByQuality);

      // Convert audio streams to a list of maps with relevant details
      final List<Map<String, dynamic>> availableAudioStreams = audioStreams
          .map((AudioStreamInfo stream) {
            return <String, Object>{
              'url': stream.url.toString(),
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

      // Build a map of quality → Uri for all available qualities
      final Map<OmniVideoQuality, Uri> allQualityMap = {};
      for (final video in availableVideoStreams) {
        try {
          final quality = video['quality'] as OmniVideoQuality;
          final uri = Uri.parse(video['url'] as String);
          allQualityMap[quality] = uri;
        } catch (e) {
          debugPrint('Skipping video stream due to error: $e\n');
        }
      }

      // Filter the map to keep only the requested qualities (preferredQualities)
      Map<OmniVideoQuality, Uri> filteredQualityMap = allQualityMap;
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
        throw Exception('No compatible YouTube video streams found.');
      }

      final selectedVideo = availableVideoStreams.first;
      final isMuxed = (selectedVideo['videoCodec'] as String).contains('mp4a');

      debugPrint(
        "Youtube video stream${preferMuxOnly ? ' (restricted/mux)' : ''}: "
        "${selectedVideo['quality']} ${selectedVideo['videoCodec']} "
        "${selectedVideo['size']} MB ${selectedVideo['bitrate']} ${selectedVideo['framerate']}",
      );

      if (availableAudioStreams.isEmpty && !isMuxed) {
        throw Exception('No compatible YouTube audio streams found.');
      }

      if (isMuxed) {
        debugPrint('Youtube audio stream: muxed in video');
      } else {
        debugPrint(
          "Youtube audio stream: ${availableAudioStreams.first['bitrate']} ${availableAudioStreams.first['audioCodec']} ${availableAudioStreams.first['size']} MB",
        );
      }

      return YouTubeStreamUrls(
        videoStreamUrl: selectedVideo['url'] as String,
        audioStreamUrl: !isMuxed && availableAudioStreams.isNotEmpty
            ? availableAudioStreams.first['url'] as String
            : null,
        currentQuality: selectedVideo['quality'] as OmniVideoQuality,
        videoQualityUrls: filteredQualityMap,
      );
    }();
    return future;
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

  static Future<_ManifestResult> _getQuietManifest(VideoId videoId) {
    return runZoned(
      () async {
        try {
          final manifest = await yt!.videos.streamsClient.getManifest(
            videoId,
            // FIX BUG youtube_explode_dart of 23/09/25 https://github.com/Hexer10/youtube_explode_dart/issues/361
            ytClients: [YoutubeApiClient.androidVr],
          );
          return _ManifestResult(
            manifest: manifest,
            usedRestrictedFallback: false,
          );
        } catch (e) {
          // Transient/network failures must NOT trigger the mux-only fallback:
          // let the outer retry() try androidVr again, otherwise a normal video
          // would be silently downgraded to ~360p muxed on a single network blip.
          if (e is SocketException ||
              e is TimeoutException ||
              e is http.ClientException) {
            rethrow;
          }
          debugPrint(
            'Omni manifest: androidVr failed, trying default clients ($e)',
          );
          final manifest = await yt!.videos.streamsClient.getManifest(videoId);
          return _ManifestResult(
            manifest: manifest,
            usedRestrictedFallback: true,
          );
        }
      },
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) {
          if (line.toLowerCase().contains('retry')) return;
          parent.print(zone, line);
        },
      ),
    );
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
        // Private, removed or restricted: another attempt gets the same answer.
        if (e is VideoUnplayableException) rethrow;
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

class CachedYouTubeStream {
  final YouTubeStreamUrls data;
  final DateTime cachedAt;

  CachedYouTubeStream(this.data) : cachedAt = DateTime.now();

  bool get isValid => DateTime.now().difference(cachedAt) < Duration(hours: 1);
}
