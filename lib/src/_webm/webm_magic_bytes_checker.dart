import 'dart:io';

import 'package:http/http.dart' as http;

class WebmMagicBytesChecker {
  // Firma EBML (WebM/MKV): [0x1A, 0x45, 0xDF, 0xA3]
  static const List<int> webmSignature = [0x1A, 0x45, 0xDF, 0xA3];

  static bool _verifySignature(List<int> bytes) {
    if (bytes.length < 4) return false;
    for (int i = 0; i < 4; i++) {
      if (bytes[i] != webmSignature[i]) return false;
    }
    return true;
  }

  static Future<bool> isNetworkWebm(
    String url, {
    Map<String, String>? httpHeaders,
  }) async {
    // Fast path: decide from the URL extension with no network round-trip.
    // `uri.path` excludes the query string, so tokens like `?sig=...` don't
    // defeat the check. Only sniff the magic bytes when the extension is
    // inconclusive (e.g. an extensionless streaming URL).
    final path = (Uri.tryParse(url)?.path ?? url).toLowerCase();
    if (path.endsWith('.webm') || path.endsWith('.mkv')) return true;
    if (path.endsWith('.mp4') ||
        path.endsWith('.m4v') ||
        path.endsWith('.mov') ||
        path.endsWith('.m3u8') ||
        path.endsWith('.m3u')) {
      return false;
    }

    // The client always closes: a timeout alone does not abort the request.
    final client = http.Client();
    try {
      return await _readSignature(
        client,
        url,
        httpHeaders,
      ).timeout(const Duration(seconds: 3));
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  // Reads only until 4 bytes: a server ignoring Range must not send the whole file.
  static Future<bool> _readSignature(
    http.Client client,
    String url,
    Map<String, String>? httpHeaders,
  ) async {
    // Range request: source httpHeaders (e.g. Authorization) let protected sources answer.
    final request = http.Request('GET', Uri.parse(url))
      ..headers.addAll({...?httpHeaders, 'Range': 'bytes=0-3'});
    final response = await client.send(request);
    final head = <int>[];
    await for (final chunk in response.stream) {
      head.addAll(chunk);
      if (head.length >= 4) break;
    }
    return _verifySignature(head);
  }

  static Future<bool> isFileWebm(String filePath) async {
    try {
      final file = File(filePath);
      final bytes = await file.openRead(0, 4).first;
      return _verifySignature(bytes);
    } catch (_) {
      return false;
    }
  }
}
