import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/src/_youtube/youtube_webview_player_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> varsFor(Locale locale) {
    TestWidgetsFlutterBinding.instance.platformDispatcher.localeTestValue =
        locale;
    addTearDown(
      () => TestWidgetsFlutterBinding.instance.platformDispatcher
          .clearLocaleTestValue(),
    );
    return jsonDecode(buildYoutubePlayerVars()) as Map<String, dynamic>;
  }

  test('hl follows the device language', () {
    expect(varsFor(const Locale('it')), containsPair('hl', 'it'));
  });

  test('cc_lang_pref is not forced, so subtitles follow the user', () {
    expect(varsFor(const Locale('it')), isNot(contains('cc_lang_pref')));
  });
}
