import 'package:example/parameters.dart';
import 'package:example/strings/strings.dart';

class StringsEn extends Strings {
  const StringsEn();

  @override
  String get title => 'Configurator';
  @override
  String get source => 'Source';
  @override
  String pendingChanges(int count) => count == 1
      ? '1 change to apply: the video restarts'
      : '$count changes to apply: the video restarts';
  @override
  String get discard => 'Discard';
  @override
  String get apply => 'Apply';
  @override
  String get playlist => 'Playlist';
  @override
  String get overlay => 'Overlay';
  @override
  String groupName(ParameterGroup group) => switch (group) {
    ParameterGroup.controls => 'Controls',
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
  Map<String, ParameterText> get parameterTexts => const {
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
  };
}
