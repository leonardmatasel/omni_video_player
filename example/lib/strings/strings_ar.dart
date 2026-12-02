import 'package:example/parameters.dart';
import 'package:example/strings/strings.dart';
import 'package:omni_video_player/omni_video_player.dart';

class StringsAr extends Strings {
  const StringsAr();

  @override
  String get languageName => 'العربية';
  @override
  String get liveLabel => 'مباشر';
  @override
  VideoPlayerLabelTheme get playerLabels => const VideoPlayerLabelTheme(
    errorMessage: 'حدث خطأ أثناء تحميل الفيديو.',
    videoUnavailableMessage: 'هذا الفيديو لم يعد متاحًا.',
    autoQualityLabel: 'تلقائي',
  );
  @override
  VideoPlayerAccessibilityTheme get playerAccessibility =>
      const VideoPlayerAccessibilityTheme(
        playButtonLabel: 'تشغيل الفيديو',
        pauseButtonLabel: 'إيقاف الفيديو مؤقتًا',
        fullscreenButtonLabel: 'فتح ملء الشاشة',
        exitFullscreenButtonLabel: 'الخروج من ملء الشاشة',
        muteButtonLabel: 'كتم الصوت',
        unmuteButtonLabel: 'إعادة الصوت',
        qualityButtonLabel: 'تغيير جودة الفيديو',
        playbackSpeedButtonLabel: 'تغيير سرعة التشغيل',
        replayButtonLabel: 'إعادة مشاهدة الفيديو',
        nextTrackLabel: 'الفيديو التالي',
        previousTrackLabel: 'الفيديو السابق',
        loadingLabel: 'جارٍ تحميل الفيديو',
        thumbnailLabel: 'معاينة الفيديو',
        seekBarLabel: 'تقدم الفيديو',
        volumeSliderLabel: 'مستوى الصوت',
      );
  @override
  String get title => 'المُهيِّئ';
  @override
  String get source => 'المصدر';
  @override
  String get fileOnWeb => 'على الويب لا يعطي المتصفح مسار الملف';
  @override
  String get notAVideo => 'اختر فيديو: mp4 أو mov أو m4v أو webm أو mkv';
  @override
  String pendingChanges(int count) => count == 1
      ? 'تغيير واحد للتطبيق: سيعاد تشغيل الفيديو'
      : 'تغييرات للتطبيق: $count، سيعاد تشغيل الفيديو';
  @override
  String get discard => 'تجاهل';
  @override
  String get apply => 'تطبيق';
  @override
  String get dartCode => 'كود Dart';
  @override
  String get copy => 'نسخ';
  @override
  String get codeCopied => 'تم نسخ الكود';
  @override
  String get playlist => 'قائمة التشغيل';
  @override
  String get overlay => 'الطبقة العائمة';
  @override
  String get openOverlay => 'فتح الفيديو في الطبقة العائمة';
  @override
  String get previousSong => 'الأغنية السابقة';
  @override
  String get nextSong => 'الأغنية التالية';
  @override
  String groupName(ParameterGroup group) => switch (group) {
    ParameterGroup.video => 'الفيديو والتشغيل',
    ParameterGroup.controls => 'عناصر التحكم',
    ParameterGroup.screen => 'الشاشة والتنسيق',
    ParameterGroup.colors => 'الألوان والأشكال',
  };
  @override
  String changedCount(int count) => 'المُغيَّر: $count';
  @override
  String defaultIs(String value) => 'الافتراضي: $value';
  @override
  String get yes => 'نعم';
  @override
  String get no => 'لا';
  @override
  String seconds(int count) => '$count ث';
  @override
  String get packageDefault => 'افتراضي';
  @override
  String get notSet => 'غير محدد';
  @override
  String unavailable(Unavailable reason) => switch (reason) {
    Unavailable.noQualities => 'لا توجد جودات للاختيار في هذا الفيديو',
    Unavailable.vimeoPreferredOnly => 'يأخذ Vimeo الجودة المفضلة فقط',
    Unavailable.onlyYoutube => 'لفيديوهات YouTube فقط',
    Unavailable.webEmbed => 'على الويب يستخدم YouTube وVimeo مشغّلهما الخاص',
    Unavailable.noEffectOnAndroid => 'لا تأثير له على Android',
    Unavailable.onlyLinks => 'لروابط mp4 وwebm وHLS فقط',
    Unavailable.webDoesNotTurn => 'على الويب لا تدور الشاشة',
  };
  @override
  String get notAmongAvailable => 'ليست من بين الجودات المتاحة';
  @override
  String get notAmongAvailableSpeeds => 'ليست من بين السرعات المتاحة';
  @override
  String get language => 'اللغة';
  @override
  String get pendingTag => 'بانتظار التطبيق';
  @override
  List<String> get colorNames => const [
    'أبيض',
    'أسود',
    'أزرق',
    'أحمر',
    'برتقالي',
    'أصفر',
    'أخضر',
    'بنفسجي',
  ];
  @override
  Map<String, ParameterText> get parameterTexts => const {
    'autoPlay': (
      name: 'تشغيل تلقائي',
      help: 'يبدأ الفيديو وحده بمجرد أن يصبح جاهزًا.',
    ),
    'autoMuteOnStart': (name: 'البدء بلا صوت', help: 'يبدأ الفيديو بدون صوت.'),
    'initialVolume': (
      name: 'مستوى الصوت عند البدء',
      help: 'ارتفاع الصوت عند البدء؛ إن لم يُحدَّد يتبع المشغلات الأخرى.',
    ),
    'initialPosition': (
      name: 'البدء من',
      help: 'الثانية التي يبدأ منها الفيديو.',
    ),
    'availablePlaybackSpeed': (
      name: 'السرعات المتاحة',
      help: 'السرعات التي يمكن اختيارها من قائمة السرعة.',
    ),
    'initialPlaybackSpeed': (
      name: 'سرعة البدء',
      help: 'سرعة تشغيل الفيديو عند بدايته.',
    ),
    'availableQualities': (
      name: 'الجودات المتاحة',
      help: 'الجودات التي يمكن للمشغل استخدامها؛ إن لم تُحدَّد، كلها.',
    ),
    'preferredQualities': (
      name: 'الجودات المفضلة',
      help: 'الجودات التي يجربها المشغل أولًا إن كانت في الفيديو.',
    ),
    'allowSeeking': (
      name: 'السماح بالتنقل',
      help: 'يمكنك القفز إلى نقطة أخرى في الفيديو.',
    ),
    'timeoutDuration': (
      name: 'مهلة التحميل',
      help: 'المدة التي ينتظر فيها المشغل الفيديو قبل إظهار خطأ.',
    ),
    'synchronizeMuteAcrossPlayers': (
      name: 'كتم مشترك',
      help: 'كتم هذا الفيديو يكتم المشغلات الأخرى أيضًا، والعكس.',
    ),
    'mixWithOthers': (
      name: 'المزج مع التطبيقات الأخرى',
      help: 'تستمر موسيقى التطبيقات الأخرى تحت صوت الفيديو.',
    ),
    'pauseWhenOutOfView': (
      name: 'إيقاف خارج الشاشة',
      help: 'يتوقف الفيديو عندما تمرره خارج الشاشة.',
    ),
    'keepAlive': (
      name: 'إبقاؤه حيًا',
      help: 'يحتفظ الفيديو بموضعه عندما يغادر المشغل الصفحة.',
    ),
    'autoFullScreenAtStart': (
      name: 'ملء الشاشة عند البدء',
      help: 'يفتح الفيديو بملء الشاشة بمجرد أن يصبح جاهزًا.',
    ),
    'youtubeWebView.forceWebViewOnly': (
      name: 'مشغل YouTube على الويب فقط',
      help: 'تُشغَّل فيديوهات YouTube دائمًا في مشغل YouTube على الويب.',
    ),
    'youtubeWebView.enableFallback': (
      name: 'مشغل YouTube على الويب كاحتياط',
      help: 'إن لم يُحمَّل فيديو YouTube، يتولى مشغل YouTube على الويب.',
    ),
    'youtubeWebView.useNativeControls': (
      name: 'أزرار YouTube الخاصة',
      help: 'في مشغل YouTube على الويب، زر التشغيل والنقر المزدوج من YouTube.',
    ),
    'enableBackgroundOverlayClip': (
      name: 'خلفية مستديرة',
      help: 'يبقى التوهج الضبابي خلف الفيديو داخل زواياه المستديرة.',
    ),
    'thumbnailFit': (
      name: 'ملاءمة الصورة المصغرة',
      help: 'كيف تملأ صورة المعاينة المشغل قبل بدء الفيديو.',
    ),
    'showSeekBar': (
      name: 'شريط التقدم',
      help: 'الشريط الذي يُظهر إلى أين وصل الفيديو.',
    ),
    'showCurrentTime': (
      name: 'الوقت المنقضي',
      help: 'الدقيقة والثانية التي وصل إليها الفيديو.',
    ),
    'showDurationTime': (name: 'المدة الكاملة', help: 'مدة الفيديو كله.'),
    'showRemainingTime': (name: 'الوقت المتبقي', help: 'ما تبقى قبل النهاية.'),
    'showLiveIndicator': (
      name: 'شارة البث المباشر',
      help: 'شارة تقول إن البث مباشر.',
    ),
    'showLoadingWidget': (
      name: 'مؤشر التحميل',
      help: 'مؤشر دوار أثناء تحميل الفيديو أو تخزينه مؤقتًا.',
    ),
    'showSeekingIndicator': (
      name: 'مؤشر التنقل',
      help: 'مؤشر دوار فوق الفيديو أثناء قفزه إلى نقطة جديدة.',
    ),
    'showErrorPlaceholder': (
      name: 'رسالة الخطأ',
      help: 'رسالة مكان الفيديو عندما يتعذر تشغيله.',
    ),
    'showReplayButton': (
      name: 'زر الإعادة',
      help: 'زر لمشاهدة الفيديو مرة أخرى بعد انتهائه.',
    ),
    'showThumbnailAtStart': (
      name: 'الصورة المصغرة عند البدء',
      help: 'صورة المعاينة التي تظهر قبل بدء الفيديو.',
    ),
    'showVideoBottomControlsBar': (
      name: 'الشريط السفلي',
      help: 'الشريط الذي فيه الأزرار والأوقات تحت الفيديو.',
    ),
    'showBottomControlsBarOnEndedFullscreen': (
      name: 'الشريط السفلي عند النهاية بملء الشاشة',
      help: 'في ملء الشاشة، يعود الشريط السفلي عند انتهاء الفيديو.',
    ),
    'alwaysShowBottomControlsBar': (
      name: 'الشريط السفلي ظاهر دائمًا',
      help: 'لا يختفي الشريط السفلي أبدًا، حتى قبل بدء الفيديو.',
    ),
    'showBottomControlsBarOnPause': (
      name: 'الشريط السفلي عند الإيقاف',
      help: 'يبقى الشريط السفلي على الشاشة أثناء إيقاف الفيديو مؤقتًا.',
    ),
    'showFullScreenButton': (
      name: 'زر ملء الشاشة',
      help: 'يفتح الفيديو بملء الشاشة.',
    ),
    'showMuteUnMuteButton': (name: 'زر كتم الصوت', help: 'يطفئ الصوت ويعيده.'),
    'showPlayPauseReplayButton': (
      name: 'زر التشغيل في الوسط',
      help: 'زر التشغيل والإيقاف الكبير في الوسط، خارج ملء الشاشة.',
    ),
    'showSwitchVideoQuality': (
      name: 'زر الجودة',
      help: 'يفتح القائمة لتغيير جودة الفيديو.',
    ),
    'showSwitchWhenOnlyAuto': (
      name: 'زر الجودة مع التلقائي فقط',
      help: 'يظهر زر الجودة حتى عندما يكون التلقائي هو الخيار الوحيد.',
    ),
    'showPlaybackSpeedButton': (
      name: 'زر السرعة',
      help: 'يفتح قائمة تغيير السرعة؛ لا يظهر أبدًا في البث المباشر.',
    ),
    'showGradientBottomControl': (
      name: 'تدرج تحت عناصر التحكم',
      help: 'يُعتّم أسفل الفيديو لتبقى عناصر التحكم مقروءة.',
    ),
    'useSafeAreaForBottomControls': (
      name: 'الشريط السفلي بعيدًا عن الحواف',
      help: 'يُبعد الشريط السفلي عن النتوءات وشريط الإيماءات.',
    ),
    'showScrubbingThumbnailPreview': (
      name: 'معاينة أثناء السحب',
      help: 'لقطة صغيرة من الفيديو فوق شريط التقدم أثناء سحبه.',
    ),
    'enableForwardGesture': (
      name: 'نقر مزدوج للتقديم',
      help: 'نقرة مزدوجة على اليمين تقفز إلى الأمام.',
    ),
    'enableBackwardGesture': (
      name: 'نقر مزدوج للرجوع',
      help: 'نقرة مزدوجة على اليسار ترجع إلى الخلف.',
    ),
    'enableZoom': (name: 'التكبير بالقرص', help: 'قرص الشاشة يكبّر الفيديو.'),
    'enableExitFullscreenOnVerticalSwipe': (
      name: 'السحب لأسفل للخروج من ملء الشاشة',
      help: 'في ملء الشاشة، السحب لأسفل يعيد الفيديو إلى الصفحة.',
    ),
    'enableOrientationLock': (
      name: 'الدوران مع الفيديو',
      help: 'في ملء الشاشة، تدور الشاشة لتناسب الفيديو وتبقى كذلك.',
    ),
    'fitVideoToBounds': (
      name: 'المشغل بحجم الفيديو',
      help: 'يأخذ المشغل حجم الفيديو بدل كل المساحة المتاحة له.',
    ),
    'videoFit': (
      name: 'ملاءمة الفيديو',
      help: 'كيف يملأ الفيديو المشغل: كاملًا أو مقصوصًا أو ممدودًا.',
    ),
    'customAspectRatioNormal': (
      name: 'الشكل في الصفحة',
      help: 'نسبة العرض إلى الارتفاع للمشغل في الصفحة.',
    ),
    'customAspectRatioFullScreen': (
      name: 'الشكل في ملء الشاشة',
      help: 'نسبة العرض إلى الارتفاع للفيديو في ملء الشاشة.',
    ),
    'controlsPersistenceDuration': (
      name: 'مدة بقاء عناصر التحكم',
      help: 'كم تبقى عناصر التحكم على الشاشة بعد آخر لمسة.',
    ),
    'fullscreenOrientation': (
      name: 'الاتجاه في ملء الشاشة',
      help: 'اتجاه الشاشة في ملء الشاشة؛ إن لم يُحدَّد، حسب الفيديو.',
    ),
    'restoreOrientationsAfterFullscreen': (
      name: 'الاتجاهات بعد ملء الشاشة',
      help: 'الاتجاهات التي يمكن أن تدور إليها الشاشة بعد ملء الشاشة.',
    ),
    'colors.active': (
      name: 'التقدم',
      help: 'لون الجزء المُشغَّل من شريط التقدم.',
    ),
    'colors.thumb': (
      name: 'مقبض شريط التقدم',
      help: 'لون النقطة التي تسحبها على شريط التقدم.',
    ),
    'colors.inactive': (
      name: 'باقي الشريط',
      help: 'لون جزء شريط التقدم الذي لم يُشغَّل بعد.',
    ),
    'colors.backgroundThumbnail': (
      name: 'خلفية الغلاف',
      help: 'اللون خلف صورة الغلاف قبل بدء الفيديو.',
    ),
    'colors.controlButtonIcon': (
      name: 'أيقونة زر التشغيل',
      help: 'لون أيقونات التشغيل والإيقاف والإعادة.',
    ),
    'colors.controlButtonBackground': (
      name: 'خلفية زر التشغيل',
      help: 'لون الدائرة خلف أيقونات التشغيل والإيقاف والإعادة.',
    ),
    'colors.liveIndicator': (
      name: 'شارة البث المباشر',
      help: 'لون الشارة التي تميز الفيديو المباشر.',
    ),
    'colors.icon': (name: 'الأيقونات', help: 'لون الأيقونات في شريط التحكم.'),
    'colors.backgroundError': (
      name: 'خلفية الخطأ',
      help: 'اللون خلف الرسالة عندما يتعذر تشغيل الفيديو.',
    ),
    'colors.textError': (
      name: 'نص الخطأ',
      help: 'لون الرسالة عندما يتعذر تشغيل الفيديو.',
    ),
    'colors.textDefault': (
      name: 'النص',
      help: 'لون الأوقات والنصوص الأخرى على الفيديو.',
    ),
    'colors.menuBackground': (
      name: 'خلفية القوائم',
      help: 'اللون خلف قائمتي الجودة والسرعة.',
    ),
    'colors.menuText': (
      name: 'نص القوائم',
      help: 'لون الخيارات في قائمتي الجودة والسرعة.',
    ),
    'colors.menuTextSelected': (
      name: 'خيار القائمة',
      help: 'لون الخيار الحالي في قائمتي الجودة والسرعة.',
    ),
    'colors.menuIconSelected': (
      name: 'علامة القائمة',
      help: 'لون علامة الصح بجانب الخيار الحالي في القوائم.',
    ),
    'colors.volumeOverlayBackground': (
      name: 'خلفية الصوت',
      help: 'اللون خلف شريط مستوى الصوت.',
    ),
    'colors.volumeColorActiveSlider': (
      name: 'مستوى الصوت',
      help: 'لون شريط مستوى الصوت عندما يكون هناك صوت.',
    ),
    'colors.volumeColorInactiveSlider': (
      name: 'الصوت مكتوم',
      help: 'لون شريط مستوى الصوت عندما يكون الصوت مطفأ.',
    ),
    'shapes.borderRadius': (
      name: 'زوايا المشغل',
      help: 'مدى استدارة زوايا المشغل.',
    ),
    'shapes.menuBorderRadius': (
      name: 'زوايا القوائم',
      help: 'مدى استدارة زوايا قوائم الجودة والسرعة والصوت.',
    ),
    'backdrop.backgroundColor': (
      name: 'التوهج في الخلف',
      help: 'لون التوهج الضبابي حول المشغل؛ إن لم يُحدَّد، لا توهج.',
    ),
    'backdrop.alpha': (
      name: 'قوة التوهج',
      help: 'مدى عتامة التوهج حول المشغل، من 0 إلى 255.',
    ),
  };
}
