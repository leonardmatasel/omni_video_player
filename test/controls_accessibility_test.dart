import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_core/omni_video_player_error_view.dart';
import 'package:omni_video_player/src/_core/omni_video_player_thumbnail.dart';
import 'package:omni_video_player/src/_core/utils/omni_video_player_controls_overlay.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/utils/overlay_transition_switcher.dart';
import 'package:omni_video_player/src/widgets/bottom_control_bar/gradient_bottom_control_bar.dart';
import 'package:omni_video_player/src/widgets/bottom_control_bar/volume_slider_control.dart';
import 'package:omni_video_player/src/widgets/controls/video_play_pause_button.dart';
import 'package:omni_video_player/src/widgets/indicators/animated_skip_indicator.dart';
import 'package:omni_video_player/src/widgets/indicators/playback_time_display.dart';
import 'package:omni_video_player/src/widgets/indicators/remaining_playback_time.dart';
import 'package:omni_video_player/src/widgets/playback_center_button.dart';
import 'package:omni_video_player/src/widgets/playback_controls_visibility_manager.dart';
import 'package:omni_video_player/src/widgets/playlist/playlist_navigation_overlay.dart';

import 'support/platform_channel_stubs.dart';

final _icons = OmniVideoPlayerThemeData().icons;

final _transparentPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Controller pronto, fermo sullo stato che il test chiede (stesso trucco di
/// seek_loader_test.dart).
class _Controller extends WebmVideoWebViewController {
  _Controller({
    this._playing = false,
    this.finished = false,
    this.currentVolume = 1,
    this.fullScreen = false,
    this._seeking = false,
    this.position = Duration.zero,
    this.ready = true,
    this.live = false,
    this.knownDuration = true,
    this.speed = 1.0,
    super.duration = const Duration(seconds: 10),
  }) : super(
         isLive: false,
         size: const Size(640, 360),
         callbacks: const VideoPlayerCallbacks(),
         options: _config(),
         videoUrlStr: 'https://example.com/v.webm',
         globalController: null,
         globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
         isFile: false,
       );

  bool _playing;
  final bool finished;
  final double currentVolume;
  final bool fullScreen;
  bool _seeking;
  final Duration position;
  final seeks = <Duration>[];
  final commands = <String>[];

  @override
  Future<void> play({bool useGlobalController = true}) async =>
      commands.add('play');
  @override
  Future<void> pause({bool useGlobalController = true}) async =>
      commands.add('pause');
  @override
  void toggleMute() => commands.add('mute');
  @override
  set volume(double value) => commands.add('volume $value');
  @override
  Future<void> setPlaybackSpeed(double speed) async =>
      commands.add('speed $speed');
  @override
  Future<void> switchQuality(OmniVideoQuality quality) async =>
      commands.add('quality ${quality.qualityString}');
  @override
  Future<void> switchFullScreenMode(
    BuildContext context, {
    required Widget Function(BuildContext)? pageBuilder,
    Widget? playerAlreadyBuilt,
    void Function(bool)? onToggle,
    RouteSettings? routeSettings,
  }) async => commands.add('fullscreen');

  @override
  Duration get currentPosition => position;
  @override
  Future<void> seekTo(Duration p, {skipHasPlaybackStarted = false}) async =>
      seeks.add(p);
  @override
  bool get isReady => ready;
  final bool ready;
  final bool live;
  final bool knownDuration;
  @override
  bool get isLive => live;
  @override
  bool get hasKnownDuration => knownDuration;
  @override
  bool get hasStarted => true;
  @override
  bool get isPlaying => _playing;
  set playing(bool value) {
    _playing = value;
    notifyListeners();
  }

  @override
  bool get isFinished => finished;
  @override
  double get volume => currentVolume;
  @override
  bool get isFullScreen => fullScreen;
  @override
  bool get isSeeking => _seeking;
  set seeking(bool value) {
    _seeking = value;
    notifyListeners();
  }

  final double speed;
  @override
  double get playbackSpeed => speed;
  @override
  List<OmniVideoQuality>? get availableVideoQualities => const [
    OmniVideoQuality.medium360,
    OmniVideoQuality.high720,
  ];
  @override
  OmniVideoQuality? get currentVideoQuality => OmniVideoQuality.high720;
}

VideoPlayerConfiguration _config({
  CustomPlayerWidgets customPlayerWidgets = const CustomPlayerWidgets(),
  bool alwaysShowBar = true,
  bool speedButton = true,
  bool playPauseButton = true,
}) => VideoPlayerConfiguration(
  videoSourceConfiguration: VideoSourceConfiguration.network(
    videoUrl: Uri.parse('https://example.com/v.webm'),
  ),
  playerUIVisibilityOptions: PlayerUIVisibilityOptions(
    alwaysShowBottomControlsBar: alwaysShowBar,
    showPlaybackSpeedButton: speedButton,
    showPlayPauseReplayButton: playPauseButton,
    showScrubbingThumbnailPreview: false,
  ),
  customPlayerWidgets: customPlayerWidgets,
);

Widget _overlay(
  _Controller controller, {
  VideoPlayerConfiguration? configuration,
  double textScale = 1,
  bool screenReader = false,
  bool reduceMotion = false,
  OmniVideoPlayerThemeData? theme,
  bool fullScreenDisplay = false,
}) => MaterialApp(
  home: Scaffold(
    body: MediaQuery.withClampedTextScaling(
      minScaleFactor: textScale,
      maxScaleFactor: textScale,
      child: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            accessibleNavigation: screenReader,
            disableAnimations: reduceMotion,
          ),
          child: OmniVideoPlayerTheme(
            data: theme ?? OmniVideoPlayerThemeData(),
            child: Center(
              child: SizedBox(
                width: 400,
                height: 225,
                child: OmniVideoPlayerControlsOverlay(
                  controller: controller,
                  configuration: configuration ?? _config(),
                  callbacks: const VideoPlayerCallbacks(),
                  isFullScreenDisplay: fullScreenDisplay,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

Matcher _button(String label, {String? value, bool focused = false}) =>
    matchesSemantics(
      label: label,
      value: value,
      isButton: true,
      isFocused: focused,
      hasTapAction: true,
      isFocusable: true,
      hasFocusAction: true,
    );

void main() {
  setUp(stubVolumeControllerChannel);

  testWidgets('the center button says Play, Pause or Replay', (tester) async {
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(_overlay(_Controller()));
    expect(
      tester.getSemantics(find.byType(AnimatedIcon)),
      _button('Play video'),
    );

    await tester.pumpWidget(_overlay(_Controller(playing: true)));
    expect(
      tester.getSemantics(find.byType(AnimatedIcon)),
      _button('Pause video'),
    );

    await tester.pumpWidget(_overlay(_Controller(finished: true)));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byIcon(_icons.replay)),
      _button('Replay video'),
    );
    handle.dispose();
  });

  testWidgets('mute and fullscreen say their current state', (tester) async {
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(_overlay(_Controller()));
    expect(
      tester.getSemantics(find.byIcon(_icons.mute)),
      _button('Mute audio'),
    );
    expect(
      tester.getSemantics(find.byIcon(_icons.fullScreen)),
      _button('Enter fullscreen'),
    );

    await tester.pumpWidget(
      _overlay(_Controller(currentVolume: 0, fullScreen: true)),
    );
    expect(
      tester.getSemantics(find.byIcon(_icons.unMute)),
      _button('Unmute audio'),
    );
    expect(
      tester.getSemantics(find.byIcon(_icons.exitFullScreen)),
      _button('Exit fullscreen'),
    );
    handle.dispose();
  });

  testWidgets('speed and quality say their name and that they are closed', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_overlay(_Controller(), screenReader: true));
    final l10n = MaterialLocalizations.of(
      tester.element(find.byType(OmniVideoPlayerControlsOverlay)),
    );

    final speed = find.byIcon(_icons.playbackSpeedButton);
    final quality = find.byIcon(_icons.qualityChangeButton);
    expect(
      tester.getSemantics(speed),
      _button('Change playback speed', value: l10n.expandedHint),
    );
    expect(
      tester.getSemantics(quality),
      _button('Change video quality', value: l10n.expandedHint),
    );

    await tester.tap(quality);
    // The overlay also listens for double taps, so the single tap lands late.
    await tester.pump(kDoubleTapTimeout);
    // Open, the panel is modal: the button waits behind it.
    expect(find.semantics.byLabel('Change video quality'), findsNothing);

    final dismiss = find.semantics.byLabel('Dismiss').evaluate().single;
    dismiss.owner!.performAction(dismiss.id, SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(quality),
      _button('Change video quality', value: l10n.expandedHint, focused: true),
    );
    handle.dispose();
  });

  testWidgets('menu items are buttons, only the current one is selected', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_overlay(_Controller()));

    Matcher item(String label, {required bool selected}) => matchesSemantics(
      label: label,
      isButton: true,
      hasSelectedState: true,
      isSelected: selected,
      hasTapAction: true,
      isFocusable: true,
      hasFocusAction: true,
    );

    await tester.tap(find.byIcon(_icons.playbackSpeedButton));
    await tester.pump(kDoubleTapTimeout);
    expect(
      tester.getSemantics(find.text('1.0x')),
      item('1.0x', selected: true),
    );
    expect(
      tester.getSemantics(find.text('1.5x')),
      item('1.5x', selected: false),
    );
    await tester.tapAt(Offset.zero);
    await tester.pump(kDoubleTapTimeout);

    await tester.tap(find.byIcon(_icons.qualityChangeButton));
    await tester.pump(kDoubleTapTimeout);
    expect(
      tester.getSemantics(find.text('720p')),
      item('720p', selected: true),
    );
    expect(
      tester.getSemantics(find.text('360p')),
      item('360p', selected: false),
    );
    handle.dispose();
  });

  testWidgets('the arrow keys do not seek a video of unknown duration', (
    tester,
  ) async {
    final controller = _Controller(
      duration: Duration.zero,
      knownDuration: false,
      position: const Duration(seconds: 30),
    );
    await tester.pumpWidget(_overlay(controller));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();

    expect(controller.seeks, isEmpty);
  });

  testWidgets('the arrow keys do not seek a live stream', (tester) async {
    final controller = _Controller(
      live: true,
      knownDuration: true,
      position: const Duration(seconds: 30),
    );
    await tester.pumpWidget(_overlay(controller));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();

    expect(controller.seeks, isEmpty);
  });

  testWidgets('the seek loader says Loading video', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_overlay(_Controller(seeking: true)));

    // The overlay root merges the spinner, so it is read with the root.
    expect(
      tester.getSemantics(find.byType(CircularProgressIndicator)).label,
      contains('Loading video'),
    );
    handle.dispose();
  });

  testWidgets('the thumbnail says Video thumbnail', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: OmniVideoPlayerTheme(
          data: OmniVideoPlayerThemeData(),
          child: VideoPlayerThumbnail(
            imageProvider: MemoryImage(_transparentPng),
            fit: BoxFit.cover,
            backgroundColor: Colors.black,
          ),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byType(Image)),
      matchesSemantics(label: 'Video thumbnail', isImage: true),
    );
    handle.dispose();
  });

  testWidgets('the error view reads only its message', (tester) async {
    final handle = tester.ensureSemantics();
    final theme = OmniVideoPlayerThemeData();
    await tester.pumpWidget(
      MaterialApp(
        home: OmniVideoPlayerTheme(
          data: theme,
          child: const OmniVideoPlayerErrorView(),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.text(theme.labels.errorMessage)),
      matchesSemantics(label: theme.labels.errorMessage),
    );
    // No node of its own: the icon resolves to the view's enclosing node.
    expect(
      tester.getSemantics(find.byIcon(theme.icons.error)),
      same(tester.getSemantics(find.byType(OmniVideoPlayerErrorView))),
    );
    handle.dispose();
  });

  testWidgets('new labels have English defaults and pass through copyWith', (
    tester,
  ) async {
    const theme = VideoPlayerAccessibilityTheme();
    expect(theme.loadingLabel, 'Loading video');
    expect(theme.thumbnailLabel, 'Video thumbnail');
    expect(theme.seekBarLabel, 'Video progress');
    expect(theme.volumeSliderLabel, 'Volume');

    final copy = theme.copyWith(
      loadingLabel: 'Caricamento',
      thumbnailLabel: 'Anteprima',
      seekBarLabel: 'Avanzamento',
      volumeSliderLabel: 'Volume audio',
    );
    expect(copy.loadingLabel, 'Caricamento');
    expect(copy.thumbnailLabel, 'Anteprima');
    expect(copy.seekBarLabel, 'Avanzamento');
    expect(copy.volumeSliderLabel, 'Volume audio');
    expect(copy.playButtonLabel, theme.playButtonLabel);
  });

  testWidgets('the web volume slider is named', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: namedVolumeSlider(
            'Volume',
            Slider(value: 0.5, onChanged: (_) {}),
          ),
        ),
      ),
    );

    final slider = tester.getSemantics(find.byType(Slider)).getSemanticsData();
    expect(slider.label, 'Volume');
    expect(slider.hasAction(SemanticsAction.increase), isTrue);
    expect(slider.hasAction(SemanticsAction.decrease), isTrue);
    handle.dispose();
  });

  testWidgets('bar buttons are 48x48', (tester) async {
    await tester.pumpWidget(_overlay(_Controller()));

    for (final icon in [
      _icons.mute,
      _icons.playbackSpeedButton,
      _icons.qualityChangeButton,
      _icons.fullScreen,
    ]) {
      final button = find.ancestor(
        of: find.byIcon(icon),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(button), const Size(48, 48), reason: '$icon');
    }
  });

  testWidgets('the overlay meets the tap target guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_overlay(_Controller()));

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('the seek bar is adjustable and reads position / duration', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _overlay(
        _Controller(
          position: const Duration(seconds: 25),
          duration: const Duration(minutes: 1),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.bySemanticsLabel('Video progress')),
      matchesSemantics(
        label: 'Video progress',
        value: '00:25 / 01:00',
        increasedValue: '00:35 / 01:00',
        decreasedValue: '00:15 / 01:00',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    // The visible times are not read a second time.
    expect(find.bySemanticsLabel(RegExp(r'\d\d:\d\d')), findsNothing);
    handle.dispose();
  });

  testWidgets('increase and decrease seek 10 s within the video', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    Future<List<Duration>> seeks(
      Duration position,
      SemanticsAction action,
    ) async {
      final controller = _Controller(
        position: position,
        duration: const Duration(minutes: 1),
      );
      await tester.pumpWidget(_overlay(controller));
      final node = tester.getSemantics(find.bySemanticsLabel('Video progress'));
      node.owner!.performAction(node.id, action);
      await tester.pump();
      return controller.seeks;
    }

    expect(await seeks(const Duration(seconds: 25), SemanticsAction.increase), [
      const Duration(seconds: 35),
    ]);
    expect(await seeks(const Duration(seconds: 25), SemanticsAction.decrease), [
      const Duration(seconds: 15),
    ]);
    expect(await seeks(const Duration(seconds: 55), SemanticsAction.increase), [
      const Duration(minutes: 1),
    ]);
    expect(await seeks(const Duration(seconds: 5), SemanticsAction.decrease), [
      Duration.zero,
    ]);
    handle.dispose();
  });

  testWidgets('custom seek bar and times keep their semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _overlay(
        _Controller(),
        configuration: _config(
          customPlayerWidgets: CustomPlayerWidgets(
            customSeekBar: Semantics(
              container: true,
              label: 'My bar',
              child: const SizedBox(height: 20),
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('My bar'), findsOneWidget);

    await tester.pumpWidget(
      _overlay(
        _Controller(),
        configuration: _config(
          customPlayerWidgets: CustomPlayerWidgets(
            customDurationDisplay: Semantics(
              container: true,
              label: 'My times',
              child: const SizedBox(height: 18),
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('My times'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('times scale with the text and read in full color', (
    tester,
  ) async {
    await tester.pumpWidget(_overlay(_Controller(), textScale: 2));
    final textColor = OmniVideoPlayerThemeData().colors.textDefault;

    for (final type in [PlaybackTimeDisplay, RemainingPlaybackTime]) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.byType(type), matching: find.byType(RichText)),
      );
      expect(paragraph.textScaler.scale(10), 20, reason: '$type');

      // Effective color of every piece of text, inherited down the spans.
      final colors = <Color?>{};
      void collect(InlineSpan span, Color? inherited) {
        final color = span.style?.color ?? inherited;
        if (span is! TextSpan) return;
        if (span.text?.isNotEmpty ?? false) colors.add(color);
        for (final child in span.children ?? const <InlineSpan>[]) {
          collect(child, color);
        }
      }

      collect(paragraph.text, null);
      expect(colors, {textColor}, reason: '$type');
    }
  });

  Future<void> pumpPlaylist(
    WidgetTester tester, {
    int initialIndex = 1,
    OmniVideoPlayerThemeData? theme,
  }) async {
    VideoSourceConfiguration source(String id) =>
        VideoSourceConfiguration.network(
          videoUrl: Uri.parse('https://example.com/$id.webm'),
        );
    final playlist = OmniPlaylistController(
      configuration: PlaylistConfiguration(
        items: [source('a'), source('b'), source('c')],
        initialIndex: initialIndex,
      ),
    );
    addTearDown(playlist.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: OmniVideoPlayerTheme(
          data: theme ?? OmniVideoPlayerThemeData(),
          child: PlaylistNavigationOverlay(
            playlistController: playlist,
            isVisible: true,
          ),
        ),
      ),
    );
  }

  testWidgets('playlist buttons keep their name', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpPlaylist(tester);

    for (final (icon, label) in [
      (_icons.skipPrevious, 'Previous video'),
      (_icons.skipNext, 'Next video'),
    ]) {
      expect(
        tester.getSemantics(find.byIcon(icon)),
        matchesSemantics(
          label: label,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
    }
    handle.dispose();
  });

  testWidgets('on the first video Previous reads disabled', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpPlaylist(tester, initialIndex: 0);

    expect(
      tester.getSemantics(find.byIcon(_icons.skipPrevious)),
      matchesSemantics(
        label: 'Previous video',
        isButton: true,
        hasEnabledState: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('playlist buttons show the ring when Tab reaches them', (
    tester,
  ) async {
    final theme = OmniVideoPlayerThemeData().copyWith(
      colors: const VideoPlayerColorScheme(controlButtonIcon: Colors.red),
    );
    await pumpPlaylist(tester, theme: theme);
    Finder ring(IconData icon) => find.ancestor(
      of: find.byIcon(icon),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).border ==
                Border.all(color: Colors.red, width: 2),
      ),
    );
    expect(ring(_icons.skipPrevious), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(ring(_icons.skipPrevious), findsOne);
    expect(ring(_icons.skipNext), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(ring(_icons.skipPrevious), findsNothing);
    expect(ring(_icons.skipNext), findsOne);
  });

  testWidgets('an open panel hides what is behind and offers Dismiss', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_overlay(_Controller()));
    await tester.pump();
    void tap(String label) {
      final node = find.semantics.byLabel(label).evaluate().single;
      node.owner!.performAction(node.id, SemanticsAction.tap);
    }

    tap('Change playback speed');
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('Mute audio'), findsNothing);

    tap('Dismiss');
    await tester.pumpAndSettle();
    expect(find.text('1.0x'), findsNothing);
    expect(find.semantics.byLabel('Mute audio'), findsOne);
    handle.dispose();
  });

  testWidgets('after Dismiss the focus is back on the panel button', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_overlay(_Controller(), screenReader: true));
    await tester.pump();
    void tap(String label) {
      final node = find.semantics.byLabel(label).evaluate().single;
      node.owner!.performAction(node.id, SemanticsAction.tap);
    }

    tap('Change playback speed');
    await tester.pumpAndSettle();
    tap('Dismiss');
    await tester.pumpAndSettle();

    final button = tester.element(find.byIcon(_icons.playbackSpeedButton));
    expect(Focus.of(button).hasPrimaryFocus, isTrue);
    handle.dispose();
  });

  group('controls while playing', () {
    Future<void> playFor4s(WidgetTester tester, {required bool reader}) async {
      await tester.pumpWidget(
        _overlay(
          _Controller(playing: true),
          configuration: _config(alwaysShowBar: false),
          screenReader: reader,
        ),
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    }

    testWidgets('stay with the screen reader on, the area offers no toggle', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await playFor4s(tester, reader: true);

      expect(find.semantics.byLabel('Pause video'), findsOne);
      expect(find.semantics.byLabel('Video progress'), findsOne);
      // The reader always has the controls: nothing to show or hide.
      expect(
        find.semantics.byFlag(SemanticsFlag.hasToggledState),
        findsNothing,
      );
      final reachable = [
        ...find.semantics.byAction(SemanticsAction.tap).evaluate(),
        ...find.semantics.byFlag(SemanticsFlag.isFocusable).evaluate(),
      ];
      expect(
        reachable.map((n) => n.getSemanticsData().label),
        everyElement(isNotEmpty),
      );
      handle.dispose();
    });

    testWidgets('with the screen reader play/pause is the whole area', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final c = _Controller(playing: true);
      await tester.pumpWidget(
        _overlay(
          c,
          configuration: _config(alwaysShowBar: false),
          screenReader: true,
        ),
      );
      await tester.pump();

      final node = find.semantics.byLabel('Pause video').evaluate().single;
      expect(
        node.rect.size,
        tester.getSize(find.byType(OmniVideoPlayerControlsOverlay)),
      );
      c.commands.clear();
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pump();
      expect(c.commands, ['pause']);
      handle.dispose();
    });

    testWidgets('with the screen reader a custom layer stays above the area', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final custom = CustomOverlayLayer(
        ignoreOverlayControlsVisibility: true,
        widget: Semantics(
          container: true,
          button: true,
          label: 'Custom',
          onTap: () {},
          child: const SizedBox(width: 48, height: 48),
        ),
      );
      await tester.pumpWidget(
        _overlay(
          _Controller(playing: true),
          configuration: _config(
            customPlayerWidgets: CustomPlayerWidgets(
              customOverlayLayers: [custom],
            ),
          ),
          screenReader: true,
        ),
      );
      await tester.pump();

      final area = find.semantics.byLabel('Pause video').evaluate().single;
      final layer = find.semantics.byLabel('Custom').evaluate().single;
      final bottomUp = area.parent!.debugListChildrenInOrder(
        DebugSemanticsDumpOrder.inverseHitTest,
      );
      expect(bottomUp.indexOf(layer), greaterThan(bottomUp.indexOf(area)));
      handle.dispose();
    });

    testWidgets(
      'with the screen reader no play/pause before the video is ready',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          _overlay(_Controller(ready: false), screenReader: true),
        );
        await tester.pump();

        expect(find.semantics.byLabel('Play video'), findsNothing);
        handle.dispose();
      },
    );

    testWidgets('with the screen reader no play/pause when the app hides it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _overlay(
          _Controller(),
          configuration: _config(playPauseButton: false),
          screenReader: true,
        ),
      );
      await tester.pump();

      expect(find.semantics.byLabel('Play video'), findsNothing);
      handle.dispose();
    });

    testWidgets('without the screen reader play/pause is the circle', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_overlay(_Controller()));
      await tester.pump();

      final node = find.semantics.byLabel('Play video').evaluate().single;
      final circle = find.descendant(
        of: find.byType(PlaybackCenterButton),
        matching: find.byType(InkWell),
      );
      expect(node.rect.size, tester.getSize(circle));
      handle.dispose();
    });

    testWidgets('stay for the persistence once the screen reader turns off', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = _Controller(playing: true);
      Widget overlay(bool reader) => _overlay(
        controller,
        configuration: _config(alwaysShowBar: false),
        screenReader: reader,
      );
      await tester.pumpWidget(overlay(true));
      await tester.pump(const Duration(seconds: 4));

      await tester.pumpWidget(overlay(false));
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Pause video'), findsOne);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Pause video'), findsNothing);
      handle.dispose();
    });

    testWidgets('hide with the screen reader off', (tester) async {
      final handle = tester.ensureSemantics();
      await playFor4s(tester, reader: false);

      expect(find.semantics.byLabel('Pause video'), findsNothing);
      expect(find.semantics.byLabel('Video progress'), findsNothing);
      handle.dispose();
    });
  });

  group('controls while paused', () {
    testWidgets('the bar stays with the screen reader on', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _overlay(
          _Controller(),
          configuration: _config(alwaysShowBar: false),
          screenReader: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.semantics.byLabel('Video progress'), findsOne);
      handle.dispose();
    });

    testWidgets('without the screen reader the bar hides in pause', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _overlay(_Controller(), configuration: _config(alwaysShowBar: false)),
      );
      await tester.pumpAndSettle();

      expect(find.semantics.byLabel('Video progress'), findsNothing);
      handle.dispose();
    });
  });

  group('reduced motion', () {
    /// How visible [finder] is: the product of the fades above it, 0 if gone.
    double opacityOf(WidgetTester tester, Finder finder) {
      if (finder.evaluate().isEmpty) return 0;
      var opacity = 1.0;
      RenderObject? node = tester.renderObject(finder.first);
      while (node != null) {
        if (node is RenderAnimatedOpacity) opacity *= node.opacity.value;
        if (node is RenderOpacity) opacity *= node.opacity;
        node = node.parent;
      }
      return opacity;
    }

    final bar = find.descendant(
      of: find.byType(GradientBottomControlBar),
      matching: find.byType(Container),
    );
    final centerButton = find.descendant(
      of: find.byType(PlaybackCenterButton),
      matching: find.byType(VideoPlayPauseButton),
    );

    /// Toggles the controls and samples bar and center button for 250 ms.
    Future<List<double>> toggleAndSample(WidgetTester tester) async {
      final player = find.byType(OmniVideoPlayerControlsOverlay);
      await tester.tapAt(tester.getTopLeft(player) + const Offset(5, 5));
      await tester.pump(kDoubleTapTimeout);
      final frames = <double>[];
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        frames
          ..add(opacityOf(tester, bar))
          ..add(opacityOf(tester, centerButton));
      }
      return frames;
    }

    Future<void> pumpPlaying(WidgetTester tester, {required bool reduce}) =>
        tester.pumpWidget(
          _overlay(
            _Controller(playing: true),
            configuration: _config(alwaysShowBar: false),
            reduceMotion: reduce,
          ),
        );

    testWidgets('controls hide and show with no frame in between', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpPlaying(tester, reduce: true);
      await tester.pump();

      expect(await toggleAndSample(tester), everyElement(0.0));
      expect(await toggleAndSample(tester), everyElement(1.0));
      handle.dispose();
    });

    testWidgets('without it controls still fade', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPlaying(tester, reduce: false);
      await tester.pump();

      final frames = await toggleAndSample(tester);
      expect(frames.any((o) => o > 0 && o < 1), isTrue, reason: '$frames');
      handle.dispose();
    });

    testWidgets('the skip indicator comes and goes with no fade', (
      tester,
    ) async {
      await pumpPlaying(tester, reduce: true);
      final zone = tester.getCenter(
        find.byType(OmniVideoPlayerControlsOverlay),
      );
      final at = zone + const Offset(150, -50);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(at);
      await tester.pump();

      final indicator = find.byType(AnimatedSkipIndicator);
      expect(opacityOf(tester, indicator), 1.0);

      // It stays 2.5 s: around then every frame is either full or gone.
      await tester.pump(const Duration(milliseconds: 2300));
      final frames = <double>[];
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        frames.add(opacityOf(tester, indicator));
      }
      expect(frames, everyElement(anyOf(0.0, 1.0)));
      expect(frames.last, 0.0);
    });

    testWidgets('the video swaps with no fade', (tester) async {
      Widget swap(Key key) => MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: OverlayTransitionSwitcher(child: SizedBox(key: key)),
        ),
      );
      await tester.pumpWidget(swap(const ValueKey('old')));
      await tester.pumpWidget(swap(const ValueKey('new')));
      await tester.pump();

      expect(find.byKey(const ValueKey('old')), findsNothing);
    });

    testWidgets('iOS Reduce Motion swaps with no fade too', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      Widget swap(Key key) => MaterialApp(
        home: OverlayTransitionSwitcher(child: SizedBox(key: key)),
      );
      await tester.pumpWidget(swap(const ValueKey('old')));
      await tester.pumpWidget(swap(const ValueKey('new')));
      await tester.pump();

      expect(find.byKey(const ValueKey('old')), findsNothing);
    });
  });

  group('keyboard', () {
    Future<_Controller> pumpFocused(WidgetTester tester, _Controller c) async {
      await tester.pumpWidget(_overlay(c));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      return c;
    }

    Future<List<String>> press(
      WidgetTester tester,
      _Controller c,
      LogicalKeyboardKey key,
    ) async {
      c.commands.clear();
      await tester.sendKeyEvent(key);
      await tester.pump();
      return [...c.commands, ...c.seeks.map((d) => 'seek ${d.inSeconds}')];
    }

    void focusButton(WidgetTester tester, IconData icon) =>
        Focus.of(tester.element(find.byIcon(icon))).requestFocus();

    testWidgets('keys do nothing without the player focus', (tester) async {
      final c = _Controller();
      await tester.pumpWidget(_overlay(c));

      expect(await tester.sendKeyEvent(LogicalKeyboardKey.space), isFalse);
      expect(await press(tester, c, LogicalKeyboardKey.keyM), isEmpty);
    });

    testWidgets('each key drives the controller once the player has focus', (
      tester,
    ) async {
      final c = await pumpFocused(
        tester,
        _Controller(position: const Duration(seconds: 3), currentVolume: 0.5),
      );

      expect(await press(tester, c, LogicalKeyboardKey.space), ['play']);
      expect(await press(tester, c, LogicalKeyboardKey.keyK), ['play']);
      expect(await press(tester, c, LogicalKeyboardKey.arrowLeft), ['seek 0']);
      c.seeks.clear();
      expect(await press(tester, c, LogicalKeyboardKey.arrowRight), ['seek 8']);
      c.seeks.clear();
      expect(await press(tester, c, LogicalKeyboardKey.arrowUp), [
        'volume 0.6',
      ]);
      expect(await press(tester, c, LogicalKeyboardKey.arrowDown), [
        'volume 0.4',
      ]);
      expect(await press(tester, c, LogicalKeyboardKey.keyM), ['mute']);
      expect(await press(tester, c, LogicalKeyboardKey.keyF), ['fullscreen']);
      expect(await press(tester, c, LogicalKeyboardKey.escape), isEmpty);
    });

    testWidgets('fullscreen opens with the keys: Space pauses, Esc leaves', (
      tester,
    ) async {
      final c = _Controller(playing: true, fullScreen: true);
      await tester.pumpWidget(_overlay(c, fullScreenDisplay: true));

      expect(await press(tester, c, LogicalKeyboardKey.space), ['pause']);
      expect(await press(tester, c, LogicalKeyboardKey.escape), ['fullscreen']);
    });

    testWidgets('a click inside gives the player its keys', (tester) async {
      final c = _Controller();
      await tester.pumpWidget(_overlay(c));
      final overlay = find.byType(OmniVideoPlayerControlsOverlay);
      await tester.tapAt(tester.getTopLeft(overlay) + const Offset(20, 20));
      await tester.pump(kDoubleTapTimeout);

      expect(await press(tester, c, LogicalKeyboardKey.keyM), ['mute']);
    });

    testWidgets('Space and Enter on a focused button press that button', (
      tester,
    ) async {
      final c = await pumpFocused(tester, _Controller());
      focusButton(tester, _icons.mute);
      await tester.pump();

      expect(await press(tester, c, LogicalKeyboardKey.space), ['mute']);
      expect(await press(tester, c, LogicalKeyboardKey.enter), ['mute']);
    });

    testWidgets('the focused button has a 2 px ring in the icon color', (
      tester,
    ) async {
      final theme = OmniVideoPlayerThemeData().copyWith(
        colors: const VideoPlayerColorScheme(controlButtonIcon: Colors.red),
      );
      await tester.pumpWidget(_overlay(_Controller(), theme: theme));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      final ring = find.ancestor(
        of: find.byIcon(_icons.mute),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).border ==
                  Border.all(color: Colors.red, width: 2),
        ),
      );
      expect(ring, findsNothing);

      focusButton(tester, _icons.mute);
      await tester.pump();
      expect(ring, findsOne);
    });

    group('menus', () {
      Finder ring(Finder of, Color color) => find.ancestor(
        of: of,
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).border ==
                  Border.all(color: color, width: 2),
        ),
      );

      bool focused(WidgetTester tester, Finder finder) =>
          Focus.of(tester.element(finder)).hasPrimaryFocus;

      Future<void> open(WidgetTester tester, IconData icon) async {
        focusButton(tester, icon);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
      }

      testWidgets('focus opens on the selected item, arrows and Enter pick', (
        tester,
      ) async {
        final c = await pumpFocused(tester, _Controller());

        await open(tester, _icons.playbackSpeedButton);
        expect(focused(tester, find.text('1.0x')), isTrue);
        expect(await press(tester, c, LogicalKeyboardKey.arrowDown), isEmpty);
        expect(focused(tester, find.text('1.25x')), isTrue);
        expect(await press(tester, c, LogicalKeyboardKey.enter), [
          'speed 1.25',
        ]);
        expect(find.text('1.25x'), findsNothing);
        expect(
          focused(tester, find.byIcon(_icons.playbackSpeedButton)),
          isTrue,
        );

        await open(tester, _icons.qualityChangeButton);
        expect(focused(tester, find.text('720p')), isTrue);
        await press(tester, c, LogicalKeyboardKey.arrowUp);
        expect(focused(tester, find.text('360p')), isTrue);
        expect(await press(tester, c, LogicalKeyboardKey.enter), [
          'quality 360p',
        ]);
      });

      testWidgets('a speed outside the list puts the focus on the first item', (
        tester,
      ) async {
        await pumpFocused(tester, _Controller(speed: 0.75));

        await open(tester, _icons.playbackSpeedButton);
        expect(focused(tester, find.text('0.5x')), isTrue);
      });

      testWidgets('Esc closes the menu and focus goes back to its button', (
        tester,
      ) async {
        final c = await pumpFocused(tester, _Controller());

        await open(tester, _icons.qualityChangeButton);
        expect(find.text('360p'), findsOne);
        expect(await press(tester, c, LogicalKeyboardKey.escape), isEmpty);
        expect(find.text('360p'), findsNothing);
        expect(
          focused(tester, find.byIcon(_icons.qualityChangeButton)),
          isTrue,
        );
      });

      testWidgets('the focused item has the ring in the icon color', (
        tester,
      ) async {
        final theme = OmniVideoPlayerThemeData().copyWith(
          colors: const VideoPlayerColorScheme(controlButtonIcon: Colors.red),
        );
        await tester.pumpWidget(_overlay(_Controller(), theme: theme));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await open(tester, _icons.playbackSpeedButton);
        await tester.pump();

        expect(ring(find.text('1.0x'), Colors.red), findsOne);
      });

      testWidgets('a menu opened by touch shows no ring', (tester) async {
        await tester.pumpWidget(_overlay(_Controller()));
        await tester.tap(find.byIcon(_icons.playbackSpeedButton));
        await tester.pump(kDoubleTapTimeout);
        await tester.pump();

        expect(focused(tester, find.text('1.0x')), isTrue);
        expect(ring(find.text('1.0x'), Colors.white), findsNothing);
      });
    });

    group('focus on hidden controls', () {
      bool barShown(WidgetTester tester) => tester
          .widget<GradientBottomControlBar>(
            find.byType(GradientBottomControlBar),
          )
          .isVisible;

      void focusPlayer(WidgetTester tester) => tester
          .widget<Focus>(
            find.byWidgetPredicate(
              (w) =>
                  w is Focus &&
                  w.focusNode?.debugLabel == 'OmniVideoPlayerControls',
            ),
          )
          .focusNode!
          .requestFocus();

      /// Playing, the player focused with Tab, the controls already hidden.
      Future<void> pumpHidden(WidgetTester tester) async {
        await tester.pumpWidget(
          _overlay(
            _Controller(playing: true),
            configuration: _config(alwaysShowBar: false),
          ),
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      }

      testWidgets('Tab onto a control shows them, with the ring', (
        tester,
      ) async {
        await pumpHidden(tester);
        expect(barShown(tester), isFalse);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(barShown(tester), isTrue);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).border?.top.width == 2,
          ),
          findsOne,
        );
      });

      testWidgets('they stay while focused, hide a persistence after', (
        tester,
      ) async {
        await pumpHidden(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(barShown(tester), isTrue);

        focusPlayer(tester);
        await tester.pump(const Duration(seconds: 2));
        expect(barShown(tester), isTrue);
        await tester.pump(const Duration(seconds: 2));
        expect(barShown(tester), isFalse);
      });

      testWidgets('a menu opened with Enter keeps them until it closes', (
        tester,
      ) async {
        await pumpHidden(tester);
        focusButton(tester, _icons.playbackSpeedButton);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(
          Focus.of(tester.element(find.text('1.0x'))).hasPrimaryFocus,
          isTrue,
        );
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text('1.0x'), findsOne);
        expect(barShown(tester), isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(barShown(tester), isTrue);

        focusPlayer(tester);
        await tester.pump(const Duration(seconds: 4));
        expect(barShown(tester), isFalse);
      });

      testWidgets('a menu removed while open lets them hide', (tester) async {
        final c = _Controller(playing: true);
        Widget overlay({bool speed = true}) => _overlay(
          c,
          configuration: _config(alwaysShowBar: false, speedButton: speed),
        );
        await tester.pumpWidget(overlay());
        focusButton(tester, _icons.playbackSpeedButton);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(find.text('1.0x'), findsOne);

        await tester.pumpWidget(overlay(speed: false));
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text('1.0x'), findsNothing);
        expect(barShown(tester), isFalse);
      });

      testWidgets('the player removed with a menu open throws nothing', (
        tester,
      ) async {
        await tester.pumpWidget(_overlay(_Controller(playing: true)));
        focusButton(tester, _icons.playbackSpeedButton);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(find.text('1.0x'), findsOne);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('1.0x'), findsNothing);
      });

      testWidgets('play with the focus inside keeps them, until it leaves', (
        tester,
      ) async {
        final c = _Controller();
        await tester.pumpWidget(
          _overlay(c, configuration: _config(alwaysShowBar: false)),
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        c.playing = true;
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(barShown(tester), isTrue);

        focusPlayer(tester);
        await tester.pump(const Duration(seconds: 2));
        expect(barShown(tester), isTrue);
        await tester.pump(const Duration(seconds: 2));
        expect(barShown(tester), isFalse);
      });

      testWidgets('a seek with the focus inside keeps them', (tester) async {
        final c = _Controller(playing: true);
        await tester.pumpWidget(
          _overlay(c, configuration: _config(alwaysShowBar: false)),
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        c.seeking = true;
        await tester.pump();
        c.seeking = false;
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(barShown(tester), isTrue);
      });

      testWidgets('the screen reader off with the focus inside keeps them', (
        tester,
      ) async {
        final c = _Controller(playing: true);
        Widget overlay(bool reader) => _overlay(
          c,
          configuration: _config(alwaysShowBar: false),
          screenReader: reader,
        );
        await tester.pumpWidget(overlay(true));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        await tester.pumpWidget(overlay(false));
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(barShown(tester), isTrue);

        focusPlayer(tester);
        await tester.pump(const Duration(seconds: 2));
        expect(barShown(tester), isTrue);
        await tester.pump(const Duration(seconds: 2));
        expect(barShown(tester), isFalse);
      });

      testWidgets('a tap clears a pause never resumed', (tester) async {
        final c = _Controller(playing: true);
        late bool visible;
        late VoidCallback toggle, pause;
        await tester.pumpWidget(
          ListenableBuilder(
            listenable: c,
            builder: (_, _) => PlaybackControlsVisibilityManager(
              controller: c,
              configuration: _config(alwaysShowBar: false),
              callbacks: const VideoPlayerCallbacks(),
              builder: (_, isVisible, onToggle, onPause, _) {
                visible = isVisible;
                toggle = onToggle;
                pause = onPause;
                return const SizedBox();
              },
            ),
          ),
        );
        pause();
        toggle();
        await tester.pump();

        c.playing = false;
        await tester.pump();
        c.playing = true;
        await tester.pump();
        expect(visible, isTrue);
        await tester.pump(const Duration(seconds: 4));
        expect(visible, isFalse);
      });

      testWidgets('a click on a button takes the focus back to the player', (
        tester,
      ) async {
        await pumpHidden(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        await tester.tap(find.byIcon(_icons.mute));
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(
          FocusManager.instance.primaryFocus?.debugLabel,
          'OmniVideoPlayerControls',
        );
        expect(barShown(tester), isFalse);
      });

      testWidgets('a touch pick in a panel lets the bar hide again', (
        tester,
      ) async {
        await tester.pumpWidget(
          _overlay(
            _Controller(playing: true),
            configuration: _config(alwaysShowBar: false),
          ),
        );
        await tester.pump();
        expect(barShown(tester), isTrue);

        await tester.tap(find.byIcon(_icons.playbackSpeedButton));
        // The overlay also listens for double taps, so the single tap lands late.
        await tester.pump(kDoubleTapTimeout);
        await tester.pumpAndSettle();
        await tester.tap(find.text('1.5x'));
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(barShown(tester), isFalse);
      });
    });

    testWidgets('the overlay leaves no FocusNode behind', (tester) async {
      final live = <Object>{};
      void track(ObjectEvent e) {
        if (e.object is! FocusNode) return;
        e is ObjectDisposed ? live.remove(e.object) : live.add(e.object);
      }

      FlutterMemoryAllocations.instance.addListener(track);
      addTearDown(
        () => FlutterMemoryAllocations.instance.removeListener(track),
      );
      await pumpFocused(tester, _Controller());
      await tester.pumpWidget(const SizedBox());

      expect(live, isEmpty);
    });
  });
}
