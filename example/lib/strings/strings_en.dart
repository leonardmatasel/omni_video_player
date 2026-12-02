import 'package:example/parameters.dart';
import 'package:example/strings/strings.dart';
import 'package:omni_video_player/omni_video_player.dart';

/// The reference language: its player texts are the package's defaults.
class StringsEn extends Strings {
  const StringsEn();

  @override
  String get languageName => 'English';
  @override
  String get liveLabel => 'LIVE';
  @override
  VideoPlayerLabelTheme get playerLabels => const VideoPlayerLabelTheme();
  @override
  VideoPlayerAccessibilityTheme get playerAccessibility =>
      const VideoPlayerAccessibilityTheme();
  @override
  String get title => 'Configurator';
  @override
  String get source => 'Source';
  @override
  String get fileOnWeb => "On the web the browser doesn't give the file path";
  @override
  String get notAVideo => 'Choose a video: mp4, mov, m4v, webm or mkv';
  @override
  String pendingChanges(int count) => count == 1
      ? '1 change to apply: the video restarts'
      : '$count changes to apply: the video restarts';
  @override
  String get discard => 'Discard';
  @override
  String get apply => 'Apply';
  @override
  String get dartCode => 'Dart code';
  @override
  String get copy => 'Copy';
  @override
  String get codeCopied => 'Code copied';
  @override
  String get playlist => 'Playlist';
  @override
  String get overlay => 'Overlay';
  @override
  String get openOverlay => 'Open video in overlay';
  @override
  String get previousSong => 'Previous song';
  @override
  String get nextSong => 'Next song';
  @override
  String groupName(ParameterGroup group) => switch (group) {
    ParameterGroup.video => 'Video and playback',
    ParameterGroup.controls => 'Controls',
    ParameterGroup.screen => 'Screen and format',
    ParameterGroup.colors => 'Colors and shapes',
  };
  @override
  String changedCount(int count) => '$count changed';
  @override
  String defaultIs(String value) => 'Default: $value';
  @override
  String get yes => 'Yes';
  @override
  String get no => 'No';
  @override
  String seconds(int count) => '$count s';
  @override
  String get packageDefault => 'Default';
  @override
  String get notSet => 'not set';
  @override
  String unavailable(Unavailable reason) => switch (reason) {
    Unavailable.noQualities => 'This video has no qualities to choose from',
    Unavailable.vimeoPreferredOnly => 'Vimeo takes only the preferred quality',
    Unavailable.onlyYoutube => 'Only for YouTube videos',
    Unavailable.webEmbed => 'On the web YouTube and Vimeo use their own player',
    Unavailable.noEffectOnAndroid => 'On Android it has no effect',
    Unavailable.onlyLinks => 'Only for mp4, webm and HLS links',
    Unavailable.webDoesNotTurn => "On the web the screen doesn't turn",
  };
  @override
  String get notAmongAvailable => 'Not among the available qualities';
  @override
  String get notAmongAvailableSpeeds => 'Not among the available speeds';
  @override
  String get language => 'Language';
  @override
  String get pendingTag => 'pending';
  @override
  List<String> get colorNames => const [
    'White',
    'Black',
    'Blue',
    'Red',
    'Orange',
    'Yellow',
    'Green',
    'Purple',
  ];
  @override
  Map<String, ParameterText> get parameterTexts => const {
    'autoPlay': (
      name: 'Autoplay',
      help: 'The video starts on its own as soon as it is ready.',
    ),
    'autoMuteOnStart': (
      name: 'Start muted',
      help: 'The video starts without sound.',
    ),
    'initialVolume': (
      name: 'Starting volume',
      help: 'How loud the video starts; unset, it follows the other players.',
    ),
    'initialPosition': (
      name: 'Start from',
      help: 'The second the video starts from.',
    ),
    'availablePlaybackSpeed': (
      name: 'Speeds on offer',
      help: 'The speeds you can pick from the speed menu.',
    ),
    'initialPlaybackSpeed': (
      name: 'Starting speed',
      help: 'How fast the video plays when it starts.',
    ),
    'availableQualities': (
      name: 'Qualities on offer',
      help: 'The qualities the player may use; unset, all of them.',
    ),
    'preferredQualities': (
      name: 'Preferred qualities',
      help: 'The qualities the player tries first, when the video has them.',
    ),
    'allowSeeking': (
      name: 'Seeking allowed',
      help: 'You can jump to another point of the video.',
    ),
    'timeoutDuration': (
      name: 'Loading timeout',
      help: 'How long the player waits for the video before showing an error.',
    ),
    'synchronizeMuteAcrossPlayers': (
      name: 'Shared mute',
      help: 'Muting this video mutes the other players too, and back.',
    ),
    'mixWithOthers': (
      name: 'Mix with other apps',
      help: "Music from other apps keeps playing under the video's sound.",
    ),
    'pauseWhenOutOfView': (
      name: 'Pause out of view',
      help: 'The video stops when you scroll it off screen.',
    ),
    'keepAlive': (
      name: 'Keep alive',
      help: 'The video keeps its place when the player leaves the page.',
    ),
    'autoFullScreenAtStart': (
      name: 'Full screen at start',
      help: 'The video opens full screen as soon as it is ready.',
    ),
    'youtubeWebView.forceWebViewOnly': (
      name: 'YouTube web player only',
      help: "YouTube videos always play in YouTube's own web player.",
    ),
    'youtubeWebView.enableFallback': (
      name: 'YouTube web player as backup',
      help: "When a YouTube video won't load, YouTube's web player takes over.",
    ),
    'youtubeWebView.useNativeControls': (
      name: "YouTube's own buttons",
      help: "In YouTube's web player, YouTube's play button and double tap.",
    ),
    'enableBackgroundOverlayClip': (
      name: 'Rounded backdrop',
      help:
          'The blurred glow behind the video stays inside its rounded corners.',
    ),
    'thumbnailFit': (
      name: 'Thumbnail fit',
      help: 'How the preview image fills the player before the video starts.',
    ),
    'showSeekBar': (
      name: 'Seek bar',
      help: 'The bar that shows how far the video has played.',
    ),
    'showCurrentTime': (
      name: 'Elapsed time',
      help: 'The minute and second the video has reached.',
    ),
    'showDurationTime': (
      name: 'Total duration',
      help: 'How long the whole video lasts.',
    ),
    'showRemainingTime': (
      name: 'Remaining time',
      help: 'How much is left before the end.',
    ),
    'showLiveIndicator': (
      name: 'Live badge',
      help: 'A badge that says the stream is live.',
    ),
    'showLoadingWidget': (
      name: 'Loading spinner',
      help: 'A spinner while the video loads or buffers.',
    ),
    'showSeekingIndicator': (
      name: 'Seeking spinner',
      help: 'A spinner over the video while it jumps to a new point.',
    ),
    'showErrorPlaceholder': (
      name: 'Error message',
      help: 'A message in place of the video when it cannot play.',
    ),
    'showReplayButton': (
      name: 'Replay button',
      help: 'A button to watch the video again once it ends.',
    ),
    'showThumbnailAtStart': (
      name: 'Thumbnail at start',
      help: 'The preview image shown before the video starts.',
    ),
    'showVideoBottomControlsBar': (
      name: 'Bottom bar',
      help: 'The bar with the buttons and the times under the video.',
    ),
    'showBottomControlsBarOnEndedFullscreen': (
      name: 'Bottom bar at the end in full screen',
      help: 'In full screen, the bottom bar comes back when the video ends.',
    ),
    'alwaysShowBottomControlsBar': (
      name: 'Bottom bar always on',
      help: 'The bottom bar never hides, not even before the video starts.',
    ),
    'showBottomControlsBarOnPause': (
      name: 'Bottom bar on pause',
      help: 'The bottom bar stays on screen while the video is paused.',
    ),
    'showFullScreenButton': (
      name: 'Full-screen button',
      help: 'Opens the video full screen.',
    ),
    'showMuteUnMuteButton': (
      name: 'Mute button',
      help: 'Turns the sound off and on.',
    ),
    'showPlayPauseReplayButton': (
      name: 'Center play button',
      help: 'The big play and pause button in the middle, outside full screen.',
    ),
    'showSwitchVideoQuality': (
      name: 'Quality button',
      help: 'Opens the menu to change the video quality.',
    ),
    'showSwitchWhenOnlyAuto': (
      name: 'Quality button with Auto only',
      help: 'The quality button shows even when Auto is the only choice.',
    ),
    'showPlaybackSpeedButton': (
      name: 'Speed button',
      help: 'Opens the menu to change speed; never on live streams.',
    ),
    'showGradientBottomControl': (
      name: 'Gradient under controls',
      help: 'Darkens the bottom of the video so the controls stay readable.',
    ),
    'useSafeAreaForBottomControls': (
      name: 'Bottom bar clear of notches',
      help: 'Keeps the bottom bar away from notches and the gesture bar.',
    ),
    'showScrubbingThumbnailPreview': (
      name: 'Preview while dragging',
      help: 'A small frame of the video above the seek bar while you drag it.',
    ),
    'enableForwardGesture': (
      name: 'Double tap forward',
      help: 'A double tap on the right skips ahead.',
    ),
    'enableBackwardGesture': (
      name: 'Double tap back',
      help: 'A double tap on the left goes back.',
    ),
    'enableZoom': (
      name: 'Pinch to zoom',
      help: 'Pinching the screen enlarges the video.',
    ),
    'enableExitFullscreenOnVerticalSwipe': (
      name: 'Swipe down to exit full screen',
      help: 'In full screen, a swipe down brings the video back to the page.',
    ),
    'enableOrientationLock': (
      name: 'Rotate with the video',
      help: 'In full screen, the screen turns to match the video and stays.',
    ),
    'fitVideoToBounds': (
      name: 'Player as big as the video',
      help: 'The player takes the video size instead of all the space it has.',
    ),
    'videoFit': (
      name: 'Video fit',
      help: 'How the video fills the player: whole, cropped or stretched.',
    ),
    'customAspectRatioNormal': (
      name: 'Shape in the page',
      help: 'The width to height ratio of the player in the page.',
    ),
    'customAspectRatioFullScreen': (
      name: 'Shape in full screen',
      help: 'The width to height ratio of the video in full screen.',
    ),
    'controlsPersistenceDuration': (
      name: 'Controls stay for',
      help: 'How long the controls stay on screen after the last touch.',
    ),
    'fullscreenOrientation': (
      name: 'Full screen orientation',
      help: 'Which way the screen turns in full screen; unset, as the video.',
    ),
    'restoreOrientationsAfterFullscreen': (
      name: 'Orientations after full screen',
      help: 'The ways the screen may turn once full screen is over.',
    ),
    'colors.active': (
      name: 'Progress',
      help: 'The color of the played part of the seek bar.',
    ),
    'colors.thumb': (
      name: 'Seek bar handle',
      help: 'The color of the dot you drag on the seek bar.',
    ),
    'colors.inactive': (
      name: 'Rest of the bar',
      help: 'The color of the part of the seek bar not played yet.',
    ),
    'colors.backgroundThumbnail': (
      name: 'Cover background',
      help: 'The color behind the cover image before the video starts.',
    ),
    'colors.controlButtonIcon': (
      name: 'Play button icon',
      help: 'The color of the play, pause and replay icons.',
    ),
    'colors.controlButtonBackground': (
      name: 'Play button background',
      help: 'The color of the circle behind the play, pause and replay icons.',
    ),
    'colors.liveIndicator': (
      name: 'Live badge',
      help: 'The color of the badge that marks a live video.',
    ),
    'colors.icon': (
      name: 'Icons',
      help: 'The color of the icons on the control bar.',
    ),
    'colors.backgroundError': (
      name: 'Error background',
      help: 'The color behind the message when the video cannot play.',
    ),
    'colors.textError': (
      name: 'Error text',
      help: 'The color of the message when the video cannot play.',
    ),
    'colors.textDefault': (
      name: 'Text',
      help: 'The color of the times and the other texts on the video.',
    ),
    'colors.menuBackground': (
      name: 'Menu background',
      help: 'The color behind the quality and speed menus.',
    ),
    'colors.menuText': (
      name: 'Menu text',
      help: 'The color of the choices in the quality and speed menus.',
    ),
    'colors.menuTextSelected': (
      name: 'Menu choice',
      help: 'The color of the current choice in the quality and speed menus.',
    ),
    'colors.menuIconSelected': (
      name: 'Menu tick',
      help: 'The color of the tick beside the current choice in the menus.',
    ),
    'colors.volumeOverlayBackground': (
      name: 'Volume background',
      help: 'The color behind the volume slider.',
    ),
    'colors.volumeColorActiveSlider': (
      name: 'Volume level',
      help: 'The color of the volume slider while there is sound.',
    ),
    'colors.volumeColorInactiveSlider': (
      name: 'Volume muted',
      help: 'The color of the volume slider when the sound is off.',
    ),
    'shapes.borderRadius': (
      name: 'Player corners',
      help: 'How round the corners of the player are.',
    ),
    'shapes.menuBorderRadius': (
      name: 'Menu corners',
      help: 'How round the corners of the quality, speed and volume menus are.',
    ),
    'backdrop.backgroundColor': (
      name: 'Glow behind',
      help: 'The color of the blurred glow around the player; unset, no glow.',
    ),
    'backdrop.alpha': (
      name: 'Glow strength',
      help: 'How opaque the glow around the player is, from 0 to 255.',
    ),
  };
}
