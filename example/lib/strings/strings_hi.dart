import 'package:example/parameters.dart';
import 'package:example/strings/strings.dart';
import 'package:omni_video_player/omni_video_player.dart';

class StringsHi extends Strings {
  const StringsHi();

  @override
  String get languageName => 'हिन्दी';
  @override
  String get liveLabel => 'लाइव';
  @override
  VideoPlayerLabelTheme get playerLabels => const VideoPlayerLabelTheme(
    errorMessage: 'वीडियो लोड करते समय एक त्रुटि हुई।',
    videoUnavailableMessage: 'यह वीडियो अब उपलब्ध नहीं है।',
    autoQualityLabel: 'ऑटो',
  );
  @override
  VideoPlayerAccessibilityTheme get playerAccessibility =>
      const VideoPlayerAccessibilityTheme(
        playButtonLabel: 'वीडियो चलाएँ',
        pauseButtonLabel: 'वीडियो रोकें',
        fullscreenButtonLabel: 'फ़ुल स्क्रीन में खोलें',
        exitFullscreenButtonLabel: 'फ़ुल स्क्रीन से बाहर निकलें',
        muteButtonLabel: 'आवाज़ बंद करें',
        unmuteButtonLabel: 'आवाज़ चालू करें',
        qualityButtonLabel: 'वीडियो की क्वालिटी बदलें',
        playbackSpeedButtonLabel: 'चलाने की गति बदलें',
        replayButtonLabel: 'वीडियो फिर से देखें',
        nextTrackLabel: 'अगला वीडियो',
        previousTrackLabel: 'पिछला वीडियो',
        loadingLabel: 'वीडियो लोड हो रहा है',
        thumbnailLabel: 'वीडियो का पूर्वावलोकन',
        seekBarLabel: 'वीडियो की प्रगति',
        volumeSliderLabel: 'आवाज़',
      );
  @override
  String get title => 'कॉन्फ़िगरेटर';
  @override
  String get source => 'स्रोत';
  @override
  String get fileOnWeb => 'वेब पर ब्राउज़र फ़ाइल का पाथ नहीं देता';
  @override
  String get notAVideo => 'कोई वीडियो चुनें: mp4, mov, m4v, webm या mkv';
  @override
  String pendingChanges(int count) => count == 1
      ? 'लागू करने को 1 बदलाव: वीडियो फिर से शुरू होगा'
      : 'लागू करने को $count बदलाव: वीडियो फिर से शुरू होगा';
  @override
  String get discard => 'छोड़ें';
  @override
  String get apply => 'लागू करें';
  @override
  String get dartCode => 'Dart कोड';
  @override
  String get copy => 'कॉपी करें';
  @override
  String get codeCopied => 'कोड कॉपी हो गया';
  @override
  String get playlist => 'प्लेलिस्ट';
  @override
  String get overlay => 'ओवरले';
  @override
  String get openOverlay => 'ओवरले में वीडियो खोलें';
  @override
  String get previousSong => 'पिछला गाना';
  @override
  String get nextSong => 'अगला गाना';
  @override
  String groupName(ParameterGroup group) => switch (group) {
    ParameterGroup.video => 'वीडियो और प्लेबैक',
    ParameterGroup.controls => 'कंट्रोल',
    ParameterGroup.screen => 'स्क्रीन और फ़ॉर्मैट',
    ParameterGroup.colors => 'रंग और आकार',
  };
  @override
  String changedCount(int count) => '$count बदले गए';
  @override
  String defaultIs(String value) => 'डिफ़ॉल्ट: $value';
  @override
  String get yes => 'हाँ';
  @override
  String get no => 'नहीं';
  @override
  String seconds(int count) => '$count से.';
  @override
  String get packageDefault => 'डिफ़ॉल्ट';
  @override
  String get notSet => 'तय नहीं';
  @override
  String unavailable(Unavailable reason) => switch (reason) {
    Unavailable.noQualities => 'इस वीडियो में चुनने को कोई क्वालिटी नहीं है',
    Unavailable.vimeoPreferredOnly => 'Vimeo सिर्फ़ पसंदीदा क्वालिटी लेता है',
    Unavailable.onlyYoutube => 'सिर्फ़ YouTube वीडियो के लिए',
    Unavailable.webEmbed =>
      'वेब पर YouTube और Vimeo अपना प्लेयर इस्तेमाल करते हैं',
    Unavailable.noEffectOnAndroid => 'Android पर इसका कोई असर नहीं',
    Unavailable.onlyLinks => 'सिर्फ़ mp4, webm और HLS लिंक के लिए',
    Unavailable.webDoesNotTurn => 'वेब पर स्क्रीन नहीं घूमती',
  };
  @override
  String get notAmongAvailable => 'उपलब्ध क्वालिटी में नहीं है';
  @override
  String get notAmongAvailableSpeeds => 'उपलब्ध स्पीड में नहीं है';
  @override
  String get language => 'भाषा';
  @override
  String get pendingTag => 'लागू करना बाकी';
  @override
  List<String> get colorNames => const [
    'सफ़ेद',
    'काला',
    'नीला',
    'लाल',
    'नारंगी',
    'पीला',
    'हरा',
    'बैंगनी',
  ];
  @override
  Map<String, ParameterText> get parameterTexts => const {
    'autoPlay': (
      name: 'अपने आप चलना',
      help: 'तैयार होते ही वीडियो अपने आप शुरू हो जाता है।',
    ),
    'autoMuteOnStart': (
      name: 'बिना आवाज़ शुरू',
      help: 'वीडियो बिना आवाज़ के शुरू होता है।',
    ),
    'initialVolume': (
      name: 'शुरुआती आवाज़',
      help: 'शुरू में आवाज़ कितनी तेज़ हो; तय न हो तो दूसरे प्लेयर जैसी।',
    ),
    'initialPosition': (
      name: 'यहाँ से शुरू',
      help: 'वह सेकंड जहाँ से वीडियो शुरू होता है।',
    ),
    'availablePlaybackSpeed': (
      name: 'उपलब्ध गतियाँ',
      help: 'वे गतियाँ जो आप गति मेन्यू से चुन सकते हैं।',
    ),
    'initialPlaybackSpeed': (
      name: 'शुरुआती गति',
      help: 'शुरू होने पर वीडियो कितनी तेज़ चलता है।',
    ),
    'availableQualities': (
      name: 'उपलब्ध क्वालिटी',
      help: 'वे क्वालिटी जो प्लेयर इस्तेमाल कर सकता है; तय न हो तो सभी।',
    ),
    'preferredQualities': (
      name: 'पसंदीदा क्वालिटी',
      help: 'वे क्वालिटी जो प्लेयर पहले आज़माता है, अगर वीडियो में हों।',
    ),
    'allowSeeking': (
      name: 'आगे-पीछे जाने की अनुमति',
      help: 'आप वीडियो के किसी और हिस्से पर जा सकते हैं।',
    ),
    'timeoutDuration': (
      name: 'लोड होने की समय सीमा',
      help: 'त्रुटि दिखाने से पहले प्लेयर वीडियो का कितना इंतज़ार करता है।',
    ),
    'synchronizeMuteAcrossPlayers': (
      name: 'साझा म्यूट',
      help: 'इस वीडियो को म्यूट करने से दूसरे प्लेयर भी म्यूट होते हैं, और उल्टा भी।',
    ),
    'mixWithOthers': (
      name: 'दूसरे ऐप्स के साथ मिलाएँ',
      help: 'दूसरे ऐप्स का संगीत वीडियो की आवाज़ के नीचे चलता रहता है।',
    ),
    'pauseWhenOutOfView': (
      name: 'नज़र से बाहर होने पर रोकें',
      help: 'स्क्रॉल करके स्क्रीन से बाहर करने पर वीडियो रुक जाता है।',
    ),
    'keepAlive': (
      name: 'चालू रखें',
      help: 'प्लेयर पेज छोड़े तो भी वीडियो अपनी जगह याद रखता है।',
    ),
    'autoFullScreenAtStart': (
      name: 'शुरू में फ़ुल स्क्रीन',
      help: 'तैयार होते ही वीडियो फ़ुल स्क्रीन में खुलता है।',
    ),
    'youtubeWebView.forceWebViewOnly': (
      name: 'सिर्फ़ YouTube वेब प्लेयर',
      help: 'YouTube वीडियो हमेशा YouTube के अपने वेब प्लेयर में चलते हैं।',
    ),
    'youtubeWebView.enableFallback': (
      name: 'बैकअप में YouTube वेब प्लेयर',
      help: 'YouTube वीडियो लोड न हो तो YouTube का वेब प्लेयर संभाल लेता है।',
    ),
    'youtubeWebView.useNativeControls': (
      name: 'YouTube के अपने बटन',
      help: 'YouTube वेब प्लेयर में YouTube का प्ले बटन और डबल टैप।',
    ),
    'enableBackgroundOverlayClip': (
      name: 'गोल बैकग्राउंड',
      help: 'वीडियो के पीछे की धुंधली चमक उसके गोल कोनों के अंदर रहती है।',
    ),
    'thumbnailFit': (
      name: 'थंबनेल का फ़िट',
      help: 'वीडियो शुरू होने से पहले झलक की तस्वीर प्लेयर को कैसे भरती है।',
    ),
    'showSeekBar': (
      name: 'प्रगति पट्टी',
      help: 'वह पट्टी जो दिखाती है कि वीडियो कितना चल चुका है।',
    ),
    'showCurrentTime': (
      name: 'बीता समय',
      help: 'वीडियो किस मिनट और सेकंड तक पहुँचा है।',
    ),
    'showDurationTime': (name: 'कुल अवधि', help: 'पूरा वीडियो कितना लंबा है।'),
    'showRemainingTime': (name: 'बचा समय', help: 'अंत से पहले कितना बचा है।'),
    'showLiveIndicator': (
      name: 'लाइव बैज',
      help: 'एक बैज जो बताता है कि स्ट्रीम लाइव है।',
    ),
    'showLoadingWidget': (
      name: 'लोडिंग स्पिनर',
      help: 'वीडियो लोड या बफ़र होते समय एक स्पिनर।',
    ),
    'showSeekingIndicator': (
      name: 'सीक स्पिनर',
      help: 'नए हिस्से पर जाते समय वीडियो के ऊपर एक स्पिनर।',
    ),
    'showErrorPlaceholder': (
      name: 'त्रुटि संदेश',
      help: 'वीडियो न चल सके तो उसकी जगह एक संदेश।',
    ),
    'showReplayButton': (
      name: 'दोबारा चलाएँ बटन',
      help: 'वीडियो खत्म होने पर उसे फिर से देखने का बटन।',
    ),
    'showThumbnailAtStart': (
      name: 'शुरू में थंबनेल',
      help: 'वीडियो शुरू होने से पहले दिखने वाली झलक की तस्वीर।',
    ),
    'showVideoBottomControlsBar': (
      name: 'नीचे की पट्टी',
      help: 'वीडियो के नीचे बटन और समय वाली पट्टी।',
    ),
    'showBottomControlsBarOnEndedFullscreen': (
      name: 'फ़ुल स्क्रीन में अंत पर नीचे की पट्टी',
      help: 'फ़ुल स्क्रीन में वीडियो खत्म होने पर नीचे की पट्टी लौट आती है।',
    ),
    'alwaysShowBottomControlsBar': (
      name: 'नीचे की पट्टी हमेशा',
      help: 'नीचे की पट्टी कभी नहीं छिपती, वीडियो शुरू होने से पहले भी नहीं।',
    ),
    'showBottomControlsBarOnPause': (
      name: 'रुकने पर नीचे की पट्टी',
      help: 'वीडियो रुका हो तो नीचे की पट्टी स्क्रीन पर रहती है।',
    ),
    'showFullScreenButton': (
      name: 'फ़ुल स्क्रीन बटन',
      help: 'वीडियो को फ़ुल स्क्रीन में खोलता है।',
    ),
    'showMuteUnMuteButton': (
      name: 'म्यूट बटन',
      help: 'आवाज़ बंद और चालू करता है।',
    ),
    'showPlayPauseReplayButton': (
      name: 'बीच का प्ले बटन',
      help: 'बीच में बड़ा प्ले और पॉज़ बटन, फ़ुल स्क्रीन के बाहर।',
    ),
    'showSwitchVideoQuality': (
      name: 'क्वालिटी बटन',
      help: 'वीडियो की क्वालिटी बदलने का मेन्यू खोलता है।',
    ),
    'showSwitchWhenOnlyAuto': (
      name: 'सिर्फ़ ऑटो के साथ क्वालिटी बटन',
      help: 'ऑटो ही अकेला विकल्प हो तब भी क्वालिटी बटन दिखता है।',
    ),
    'showPlaybackSpeedButton': (
      name: 'गति बटन',
      help: 'गति बदलने का मेन्यू खोलता है; लाइव स्ट्रीम पर कभी नहीं।',
    ),
    'showGradientBottomControl': (
      name: 'कंट्रोल के नीचे ग्रेडिएंट',
      help: 'वीडियो का निचला हिस्सा गहरा करता है ताकि कंट्रोल पढ़े जा सकें।',
    ),
    'useSafeAreaForBottomControls': (
      name: 'नॉच से दूर नीचे की पट्टी',
      help: 'नीचे की पट्टी को नॉच और जेस्चर बार से दूर रखता है।',
    ),
    'showScrubbingThumbnailPreview': (
      name: 'खींचते समय झलक',
      help: 'प्रगति पट्टी खींचते समय उसके ऊपर वीडियो का एक छोटा फ़्रेम।',
    ),
    'enableForwardGesture': (
      name: 'आगे के लिए डबल टैप',
      help: 'दाईं ओर डबल टैप आगे बढ़ाता है।',
    ),
    'enableBackwardGesture': (
      name: 'पीछे के लिए डबल टैप',
      help: 'बाईं ओर डबल टैप पीछे ले जाता है।',
    ),
    'enableZoom': (
      name: 'पिंच से ज़ूम',
      help: 'स्क्रीन पर पिंच करने से वीडियो बड़ा होता है।',
    ),
    'enableExitFullscreenOnVerticalSwipe': (
      name: 'नीचे स्वाइप कर फ़ुल स्क्रीन से बाहर',
      help: 'फ़ुल स्क्रीन में नीचे स्वाइप करने से वीडियो पेज पर लौट आता है।',
    ),
    'enableOrientationLock': (
      name: 'वीडियो के साथ घुमाएँ',
      help: 'फ़ुल स्क्रीन में स्क्रीन वीडियो के हिसाब से घूमती है और वैसी रहती है।',
    ),
    'fitVideoToBounds': (
      name: 'वीडियो जितना बड़ा प्लेयर',
      help: 'प्लेयर सारी जगह की बजाय वीडियो का आकार लेता है।',
    ),
    'videoFit': (
      name: 'वीडियो का फ़िट',
      help: 'वीडियो प्लेयर को कैसे भरता है: पूरा, कटा हुआ या खिंचा हुआ।',
    ),
    'customAspectRatioNormal': (
      name: 'पेज में आकार',
      help: 'पेज में प्लेयर की चौड़ाई और ऊँचाई का अनुपात।',
    ),
    'customAspectRatioFullScreen': (
      name: 'फ़ुल स्क्रीन में आकार',
      help: 'फ़ुल स्क्रीन में वीडियो की चौड़ाई और ऊँचाई का अनुपात।',
    ),
    'controlsPersistenceDuration': (
      name: 'कंट्रोल कितनी देर रहें',
      help: 'आखिरी टच के बाद कंट्रोल स्क्रीन पर कितनी देर रहते हैं।',
    ),
    'fullscreenOrientation': (
      name: 'फ़ुल स्क्रीन की दिशा',
      help: 'फ़ुल स्क्रीन में स्क्रीन किस ओर घूमे; तय न हो तो वीडियो जैसी।',
    ),
    'restoreOrientationsAfterFullscreen': (
      name: 'फ़ुल स्क्रीन के बाद दिशाएँ',
      help: 'फ़ुल स्क्रीन खत्म होने पर स्क्रीन किन दिशाओं में घूम सकती है।',
    ),
    'colors.active': (
      name: 'प्रगति',
      help: 'प्रगति पट्टी के चल चुके हिस्से का रंग।',
    ),
    'colors.thumb': (
      name: 'प्रगति पट्टी का हैंडल',
      help: 'प्रगति पट्टी पर खींचे जाने वाले बिंदु का रंग।',
    ),
    'colors.inactive': (
      name: 'बाकी पट्टी',
      help: 'प्रगति पट्टी के अभी न चले हिस्से का रंग।',
    ),
    'colors.backgroundThumbnail': (
      name: 'कवर का बैकग्राउंड',
      help: 'वीडियो शुरू होने से पहले कवर तस्वीर के पीछे का रंग।',
    ),
    'colors.controlButtonIcon': (
      name: 'प्ले बटन का आइकन',
      help: 'प्ले, पॉज़ और दोबारा चलाएँ आइकन का रंग।',
    ),
    'colors.controlButtonBackground': (
      name: 'प्ले बटन का बैकग्राउंड',
      help: 'प्ले, पॉज़ और दोबारा चलाएँ आइकन के पीछे के घेरे का रंग।',
    ),
    'colors.liveIndicator': (
      name: 'लाइव बैज',
      help: 'लाइव वीडियो को चिह्नित करने वाले बैज का रंग।',
    ),
    'colors.icon': (name: 'आइकन', help: 'कंट्रोल पट्टी के आइकन का रंग।'),
    'colors.backgroundError': (
      name: 'त्रुटि का बैकग्राउंड',
      help: 'वीडियो न चल सके तो संदेश के पीछे का रंग।',
    ),
    'colors.textError': (
      name: 'त्रुटि का टेक्स्ट',
      help: 'वीडियो न चल सके तो संदेश का रंग।',
    ),
    'colors.textDefault': (
      name: 'टेक्स्ट',
      help: 'वीडियो पर समय और बाकी टेक्स्ट का रंग।',
    ),
    'colors.menuBackground': (
      name: 'मेन्यू का बैकग्राउंड',
      help: 'क्वालिटी और गति मेन्यू के पीछे का रंग।',
    ),
    'colors.menuText': (
      name: 'मेन्यू का टेक्स्ट',
      help: 'क्वालिटी और गति मेन्यू में विकल्पों का रंग।',
    ),
    'colors.menuTextSelected': (
      name: 'मेन्यू का चुना विकल्प',
      help: 'क्वालिटी और गति मेन्यू में मौजूदा विकल्प का रंग।',
    ),
    'colors.menuIconSelected': (
      name: 'मेन्यू का टिक',
      help: 'मेन्यू में मौजूदा विकल्प के पास वाले टिक का रंग।',
    ),
    'colors.volumeOverlayBackground': (
      name: 'आवाज़ का बैकग्राउंड',
      help: 'आवाज़ के स्लाइडर के पीछे का रंग।',
    ),
    'colors.volumeColorActiveSlider': (
      name: 'आवाज़ का स्तर',
      help: 'आवाज़ होने पर आवाज़ के स्लाइडर का रंग।',
    ),
    'colors.volumeColorInactiveSlider': (
      name: 'आवाज़ बंद',
      help: 'आवाज़ बंद होने पर आवाज़ के स्लाइडर का रंग।',
    ),
    'shapes.borderRadius': (
      name: 'प्लेयर के कोने',
      help: 'प्लेयर के कोने कितने गोल हैं।',
    ),
    'shapes.menuBorderRadius': (
      name: 'मेन्यू के कोने',
      help: 'क्वालिटी, गति और आवाज़ मेन्यू के कोने कितने गोल हैं।',
    ),
    'backdrop.backgroundColor': (
      name: 'पीछे की चमक',
      help: 'प्लेयर के चारों ओर धुंधली चमक का रंग; तय न हो तो कोई चमक नहीं।',
    ),
    'backdrop.alpha': (
      name: 'चमक की तीव्रता',
      help: 'प्लेयर के चारों ओर की चमक कितनी गहरी है, 0 से 255 तक।',
    ),
  };
}
