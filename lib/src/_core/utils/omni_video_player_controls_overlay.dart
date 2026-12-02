import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:omni_video_player/omni_video_player/controllers/omni_playback_controller.dart';
import 'package:omni_video_player/omni_video_player/models/player_ui_visibility_options.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_callbacks.dart';
import 'package:omni_video_player/omni_video_player/models/video_player_configuration.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';
import 'package:omni_video_player/src/_core/omni_video_player_fullscreen.dart';
import 'package:omni_video_player/src/_core/utils/open_fullscreen.dart';
import 'package:omni_video_player/src/utils/conditional_parent.dart';
import 'package:omni_video_player/src/widgets/playback_controls_visibility_manager.dart';
import 'package:omni_video_player/src/widgets/playback_center_button.dart';
import 'package:omni_video_player/src/widgets/opaque_control_surfaces.dart';
import 'package:omni_video_player/src/widgets/bottom_control_bar/gradient_bottom_control_bar.dart';
import 'package:omni_video_player/src/widgets/bottom_control_bar/video_playback_control_bar.dart';
import 'package:omni_video_player/src/widgets/controls/video_play_pause_button.dart';
import 'package:omni_video_player/src/utils/accessibility/reduce_motion.dart';

import '../../widgets/indicators/animated_skip_indicator.dart';

import 'package:omni_video_player/src/widgets/indicators/loader_indicator.dart';

/// Overlay widget managing playback controls, gestures, and skip indicators.
///
/// Features:
/// - Auto-hiding and showing of controls.
/// - Double-tap to skip forward/backward.
/// - Gradient bottom bar with playback controls.
/// - Optional custom overlay layers.
class OmniVideoPlayerControlsOverlay extends StatefulWidget {
  const OmniVideoPlayerControlsOverlay({
    super.key,
    required this.child,
    required this.controller,
    required this.configuration,
    required this.callbacks,
    this.playerBarPadding = const EdgeInsets.only(right: 8, left: 8, top: 16),
    this.isFullScreenDisplay = false,
  });

  final OmniPlaybackController controller;
  final Widget child;
  final VideoPlayerConfiguration configuration;
  final VideoPlayerCallbacks callbacks;
  final EdgeInsets playerBarPadding;

  /// Whether this overlay belongs to the fullscreen route. Only this one arms the
  /// exit swipe; the inline overlay stays mounted behind it, so visibility
  /// callbacks report only from the display matching [controller.isFullScreen].
  final bool isFullScreenDisplay;

  @override
  State<OmniVideoPlayerControlsOverlay> createState() =>
      _OmniVideoPlayerControlsOverlayState();
}

class _OmniVideoPlayerControlsOverlayState
    extends State<OmniVideoPlayerControlsOverlay>
    with SingleTickerProviderStateMixin {
  SkipDirection? _skipDirection;
  int _skipSeconds = 0;
  late final AnimationController _animationController;
  final _focusNode = FocusNode(debugLabel: 'OmniVideoPlayerControls');
  _TapInteractionState _tapState = _TapInteractionState.idle;

  /// Keyboard focus inside the controls, and a menu, drag or tap holding them.
  bool _controlsFocused = false;
  bool _interacting = false;

  static const _skipDurations = [5, 10, 30];
  static const _skipFadeDuration = Duration(milliseconds: 500);
  static const _skipAnimationDuration = Duration(milliseconds: 2500);
  static const _keySeekSeconds = 5;
  static const _keyVolumeStep = 0.1;

  double _scale = 1.0;
  double _baseScale = 1.0;
  Offset _offset = Offset.zero;

  /// Native-mode tap detection: pointer-down position, used to tell a tap from
  /// a drag in the [Listener] that toggles controls without consuming the touch.
  Offset? _nativeTapDownPosition;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: _skipAnimationDuration,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  double _getAspectRatio() {
    final options = widget.configuration.playerUIVisibilityOptions;
    final customRatio = widget.isFullScreenDisplay
        ? options.customAspectRatioFullScreen
        : options.customAspectRatioNormal;
    if (customRatio != null) return customRatio;

    final size = widget.controller.size;
    return size.width / size.height;
  }

  // 🌀 TAP HANDLERS ------------------------------------------------------------

  /// Handles a double tap gesture in the given [direction].
  void _onDoubleTap(SkipDirection direction) {
    final isBackward = direction == SkipDirection.backward;
    final opts = widget.configuration.playerUIVisibilityOptions;
    final ctrl = widget.controller;

    if ((isBackward && !opts.enableBackwardGesture) ||
        (!isBackward && !opts.enableForwardGesture) ||
        ctrl.isFinished ||
        !ctrl.hasStarted) {
      return;
    }

    int nextSkip = _calculateNextSkip(direction);

    final newPosition = isBackward
        ? ctrl.currentPosition - Duration(seconds: nextSkip)
        : ctrl.currentPosition + Duration(seconds: nextSkip);

    // Prevent seeking beyond video limits.
    if (newPosition < Duration.zero || newPosition > ctrl.duration) return;

    if (!ctrl.isSeeking) ctrl.wasPlayingBeforeSeek = ctrl.isPlaying;
    if (ctrl.isReady) ctrl.isSeeking = true;

    // Manually clamp Duration between 0 and controller.duration
    final clampedPosition = newPosition < Duration.zero
        ? Duration.zero
        : (newPosition > ctrl.duration ? ctrl.duration : newPosition);

    ctrl.seekTo(clampedPosition);
    _showSkip(direction, nextSkip);
  }

  /// Calculates next skip amount (progressive: 5 → 10 → 30 seconds).
  int _calculateNextSkip(SkipDirection direction) {
    if (_skipDirection == direction &&
        (_tapState ==
            (direction == SkipDirection.backward
                ? _TapInteractionState.doubleTapBackward
                : _TapInteractionState.doubleTapForward))) {
      final nextIndex = _skipDurations.indexOf(_skipSeconds) + 1;
      return _skipDurations[min(nextIndex, _skipDurations.length - 1)];
    }
    return _skipDurations.first;
  }

  /// Triggers skip animation and updates internal state.
  void _showSkip(SkipDirection direction, int skipSeconds) {
    setState(() {
      _skipDirection = direction;
      _skipSeconds = skipSeconds;
      _tapState = direction == SkipDirection.forward
          ? _TapInteractionState.doubleTapForward
          : _TapInteractionState.doubleTapBackward;
    });

    _animationController
      ..reset()
      ..forward().then((_) {
        if (mounted) {
          setState(() {
            _skipDirection = null;
            _tapState = _TapInteractionState.idle;
          });
        }
      });
  }

  // 🧩 UI BUILD ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = OmniVideoPlayerTheme.of(context)!;

    final opts = widget.configuration.playerUIVisibilityOptions;
    final onVerticalDragUpdateEnable =
        opts.enableExitFullscreenOnVerticalSwipe &&
        widget.isFullScreenDisplay &&
        _scale == 1;

    final controls = AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return PlaybackControlsVisibilityManager(
          controller: widget.controller,
          configuration: widget.configuration,
          callbacks: widget.callbacks,
          builder:
              (context, areControlsVisible, toggle, pauseTimer, resumeTimer) {
                final ctrl = widget.controller;
                final opts = widget.configuration.playerUIVisibilityOptions;
                final bool native = widget.controller.usesNativeCenterControls;

                final areOverlayVisible = _shouldShowOverlay(
                  areControlsVisible,
                  ctrl,
                  opts,
                  screenReader: MediaQuery.accessibleNavigationOf(context),
                );
                final isButtonVisible = _shouldShowCenterButton(
                  areControlsVisible,
                  ctrl,
                  opts,
                );

                // Only the active display reports visibility: in fullscreen the
                // normal-view overlay is still mounted behind the route and
                // would otherwise fight the fullscreen overlay, thrashing the
                // value (e.g. playlist prev/next buttons pulsing on/off).
                if (widget.isFullScreenDisplay == ctrl.isFullScreen) {
                  widget.callbacks.onCenterControlsVisibilityChanged?.call(
                    isButtonVisible,
                  );
                  widget.callbacks.onOverlayControlsVisibilityChanged?.call(
                    areOverlayVisible,
                  );
                }

                final layers = _buildOverlayLayers(
                  theme: theme,
                  areOverlayVisible: areOverlayVisible,
                  isButtonVisible: isButtonVisible,
                  onStartInteraction: () {
                    _interacting = true;
                    pauseTimer();
                  },
                  onEndInteraction: () {
                    _interacting = false;
                    if (!_controlsFocused) resumeTimer();
                  },
                );

                return _focusable(
                  MouseRegion(
                    onHover: (_) {
                      // Show controls when the mouse moves over the player
                      if (!areControlsVisible) toggle();
                    },
                    child: GestureDetector(
                      // The reader always has the controls: no toggle to offer.
                      excludeFromSemantics: true,
                      behavior: native
                          ? HitTestBehavior.deferToChild
                          : HitTestBehavior.opaque,
                      // Zoom lives here and not on the video: the double-tap
                      // zones above it are opaque (on web a translucent zone
                      // lets the tap fall through to the HTML element), so a
                      // recognizer under them never reaches the gesture arena.
                      onScaleStart: opts.enableZoom ? _onScaleStart : null,
                      onScaleUpdate: opts.enableZoom ? _onScaleUpdate : null,
                      onTap: native
                          ? null
                          : () {
                              setState(
                                () =>
                                    _tapState = _TapInteractionState.singleTap,
                              );
                              toggle();
                            },
                      onDoubleTap: native
                          ? null
                          : () {
                              setState(
                                () => _tapState = _TapInteractionState.idle,
                              );
                              toggle();
                            },
                      onVerticalDragUpdate: onVerticalDragUpdateEnable
                          ? (d) => _handleVerticalDrag(d, context)
                          : null,
                      child: OpaqueControlSurfaces(
                        opaque: widget.controller.requiresOpaqueControlButtons,
                        // Tab reaches hidden controls too: focus shows them.
                        child: Focus(
                          canRequestFocus: false,
                          skipTraversal: true,
                          includeSemantics: false,
                          onFocusChange: (focused) {
                            _controlsFocused = focused;
                            if (focused) {
                              pauseTimer();
                            } else if (!_interacting) {
                              resumeTimer();
                            }
                          },
                          child: Stack(children: layers),
                        ),
                      ),
                    ),
                  ),
                );
              },
        );
      },
    );
    return _withKeyboard(controls);
  }

  // ⌨️ KEYBOARD ----------------------------------------------------------------

  /// Player keys, live only while the focus is on the overlay or inside it,
  /// taken with Tab or a click. Space on a focused button presses the button.
  /// Outside the controller's rebuilds: nothing here changes with playback.
  Widget _withKeyboard(Widget child) {
    final ctrl = widget.controller;
    final config = widget.configuration;
    final canSeek =
        config.videoSourceConfiguration.allowSeeking && ctrl.supportsSeek;
    return Shortcuts(
      shortcuts: {
        const SingleActivator(LogicalKeyboardKey.space): const ActivateIntent(),
        const SingleActivator(LogicalKeyboardKey.keyK): VoidCallbackIntent(
          _togglePlayback,
        ),
        if (canSeek) ...{
          const SingleActivator(LogicalKeyboardKey.arrowLeft):
              VoidCallbackIntent(() => _seekBy(-_keySeekSeconds)),
          const SingleActivator(LogicalKeyboardKey.arrowRight):
              VoidCallbackIntent(() => _seekBy(_keySeekSeconds)),
        },
        const SingleActivator(LogicalKeyboardKey.arrowUp): VoidCallbackIntent(
          () => _volumeBy(_keyVolumeStep),
        ),
        const SingleActivator(LogicalKeyboardKey.arrowDown): VoidCallbackIntent(
          () => _volumeBy(-_keyVolumeStep),
        ),
        const SingleActivator(LogicalKeyboardKey.keyM): VoidCallbackIntent(
          _toggleMute,
        ),
        if (config.playerUIVisibilityOptions.showFullScreenButton)
          const SingleActivator(LogicalKeyboardKey.keyF): _FullscreenIntent(),
        if (widget.isFullScreenDisplay)
          const SingleActivator(LogicalKeyboardKey.escape): _FullscreenIntent(),
      },
      // Above the controls' semantics node: its own would land on the parent.
      includeSemantics: false,
      // Under the overlay, as the button is: the grow starts from the inline player.
      child: Builder(
        builder: (inner) => Actions(
          actions: {
            // A focused button finds its own ActivateIntent first.
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => _togglePlayback(),
            ),
            VoidCallbackIntent: VoidCallbackAction(),
            _FullscreenIntent: CallbackAction<_FullscreenIntent>(
              onInvoke: (_) => _toggleFullScreen(inner),
            ),
          },
          child: child,
        ),
      ),
    );
  }

  Widget _focusable(Widget child) => Focus(
    focusNode: _focusNode,
    // Keys only: the reader reaches the buttons, not the area.
    includeSemantics: false,
    // The fullscreen route opens with the keys, so Esc closes it.
    autofocus: widget.isFullScreenDisplay,
    child: Listener(
      onPointerDown: (_) {
        if (!_focusNode.hasPrimaryFocus) _focusNode.requestFocus();
      },
      child: child,
    ),
  );

  void _togglePlayback() => togglePlayback(
    widget.controller,
    autoMuteOnStart:
        widget.configuration.videoSourceConfiguration.autoMuteOnStart,
    showReplayButton:
        widget.configuration.playerUIVisibilityOptions.showReplayButton,
    onReplay: widget.callbacks.onReplay,
  );

  void _seekBy(int seconds) {
    final ctrl = widget.controller;
    if (ctrl.isLive || !ctrl.hasKnownDuration) return;
    final ms = (ctrl.currentPosition.inMilliseconds + seconds * 1000).clamp(
      0,
      ctrl.duration.inMilliseconds,
    );
    ctrl.seekTo(Duration(milliseconds: ms));
  }

  void _volumeBy(double step) {
    final ctrl = widget.controller;
    final value = (ctrl.volume + step).clamp(0.0, 1.0);
    setPlayerVolume(ctrl, value, onMuteToggled: widget.callbacks.onMuteToggled);
  }

  void _toggleMute() {
    widget.controller.toggleMute();
    widget.callbacks.onMuteToggled?.call(widget.controller.volume == 0);
  }

  void _toggleFullScreen(BuildContext from) =>
      widget.controller.switchFullScreenMode(
        from,
        pageBuilder: fullscreenPageBuilder(
          widget.controller,
          widget.configuration,
          widget.callbacks,
        ),
        onToggle: widget.callbacks.onFullScreenToggled,
        routeSettings: widget
            .configuration
            .playerUIVisibilityOptions
            .fullscreenRouteSettings,
      );

  // 🧱 LAYER BUILDERS ----------------------------------------------------------

  List<Widget> _buildOverlayLayers({
    required OmniVideoPlayerThemeData theme,
    required bool areOverlayVisible,
    required bool isButtonVisible,
    required VoidCallback onStartInteraction,
    required VoidCallback onEndInteraction,
  }) {
    final ctrl = widget.controller;
    final bool native = widget.controller.usesNativeCenterControls;
    final aspectRatio = _getAspectRatio();

    final player = ConditionalParent(
      wrapWith: (ctx, child) => ClipRect(
        child: Transform.translate(
          offset: _offset,
          child: Transform.scale(scale: _scale, child: child),
        ),
      ),
      wrapWhen: widget.configuration.playerUIVisibilityOptions.enableZoom,
      child: widget.child,
    );

    final video = ConditionalParent(
      wrapWith: (ctx, child) => Positioned.directional(
        textDirection: TextDirection.ltr,
        child: Center(
          child: AspectRatio(aspectRatio: aspectRatio, child: child),
        ),
      ),
      wrapWhen: aspectRatio < 1,
      child: Align(alignment: Alignment.center, child: player),
    );
    // The fullscreen controls show up once the page has grown, and go first.
    if (isFullscreenMoving(context)) return [video];

    final screenReader = MediaQuery.accessibleNavigationOf(context);
    final layers = <Widget>[
      video,
      // Native mode: observe taps over the video WITHOUT consuming them, so the
      // iframe still gets them. Like YouTube's own controls, a tap shows the bar
      // and restarts its timer, never hides it; the slop matches the WebView's.
      if (native)
        Positioned.fill(
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (e) => _nativeTapDownPosition = e.position,
            onPointerMove: (e) {
              final down = _nativeTapDownPosition;
              if (down != null && (e.position - down).distance > kTouchSlop) {
                _nativeTapDownPosition = null;
              }
            },
            onPointerUp: (e) {
              final down = _nativeTapDownPosition;
              _nativeTapDownPosition = null;
              if (down != null && (e.position - down).distance <= kTouchSlop) {
                onStartInteraction();
                onEndInteraction();
              }
            },
            child: const SizedBox.expand(),
          ),
        ),
      Container(color: Colors.transparent, height: 50),
      if (!native && ctrl.supportsSeek) _buildDoubleTapZones(),
      Positioned.fill(
        child: Align(alignment: Alignment.center, child: _buildSkipIndicator()),
      ),
      _buildBottomBar(
        areOverlayVisible,
        onStartInteraction: onStartInteraction,
        onEndInteraction: onEndInteraction,
      ),
      if (widget.configuration.playerUIVisibilityOptions.showLoadingWidget &&
          widget.configuration.playerUIVisibilityOptions.showSeekingIndicator &&
          ctrl.isSeeking)
        Positioned.fill(
          child: Align(
            alignment: Alignment.center,
            child: LoadingSemantics(
              child: widget.configuration.customPlayerWidgets.loadingWidget,
            ),
          ),
        ),
      Positioned.fill(
        child: ExcludeSemantics(
          excluding: screenReader,
          child: _buildCenterButton(isButtonVisible),
        ),
      ),
    ];

    // Add custom overlay layers from configuration
    for (final overlay
        in widget.configuration.customPlayerWidgets.customOverlayLayers) {
      if (overlay.ignoreOverlayControlsVisibility || areOverlayVisible) {
        layers.insert(
          overlay.level,
          Positioned.fill(
            child: AspectRatio(
              aspectRatio: aspectRatio > 0 ? aspectRatio : 16 / 9,
              // In fullscreen the overlay covers the whole screen, so inset it
              // to the safe area — otherwise buttons (e.g. playlist prev/next)
              // sit under the notch / Dynamic Island. Not applied when embedded:
              // the player isn't at a screen edge there and a parent has usually
              // already consumed the inset.
              child: ctrl.isFullScreen
                  ? SafeArea(child: overlay.widget)
                  : overlay.widget,
            ),
          ),
        );
      }
    }

    // With the reader the whole area is play/pause, under every other layer,
    // only when a tap does something.
    final opts = widget.configuration.playerUIVisibilityOptions;
    final showReplay = opts.showReplayButton;
    if (screenReader &&
        (ctrl.isFullScreen || opts.showPlayPauseReplayButton) &&
        ctrl.isReady &&
        !(ctrl.isFinished && !showReplay)) {
      layers.insert(
        1,
        Positioned.fill(
          child: Semantics(
            container: true,
            button: true,
            label: playPauseLabel(
              theme.accessibility,
              ctrl,
              showReplayButton: showReplay,
            ),
            onTap: _togglePlayback,
            child: const SizedBox.expand(),
          ),
        ),
      );
    }

    return layers;
  }

  Widget _buildDoubleTapZones() => Positioned.fill(
    child: ExcludeSemantics(
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTap: () => _onDoubleTap(SkipDirection.backward),
              child: Container(color: Colors.transparent),
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTap: () => _onDoubleTap(SkipDirection.forward),
              child: Container(color: Colors.transparent),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildSkipIndicator() => AnimatedSwitcher(
    duration: reduceMotionOf(context) ? Duration.zero : _skipFadeDuration,
    child:
        _skipDirection != null &&
            (_tapState == _TapInteractionState.doubleTapForward ||
                _tapState == _TapInteractionState.doubleTapBackward)
        ? AnimatedSkipIndicator(
            skipDirection: _skipDirection!,
            skipSeconds: _skipSeconds,
          )
        : const SizedBox.shrink(),
  );

  Widget _buildBottomBar(
    bool isVisible, {
    required VoidCallback onStartInteraction,
    required VoidCallback onEndInteraction,
  }) => GradientBottomControlBar(
    isVisible: isVisible,
    padding: widget.playerBarPadding,
    useSafeAreaForBottomControls: widget
        .configuration
        .playerUIVisibilityOptions
        .useSafeAreaForBottomControls,
    showGradientBottomControl: widget
        .configuration
        .playerUIVisibilityOptions
        .showGradientBottomControl,
    child:
        widget.configuration.customPlayerWidgets.bottomControlsBar ??
        VideoPlaybackControlBar(
          controller: widget.controller,
          options: widget.configuration,
          callbacks: widget.callbacks,
          onStartInteraction: onStartInteraction,
          onEndInteraction: onEndInteraction,
        ),
  );

  Widget _buildCenterButton(bool isVisible) => PlaybackCenterButton(
    visible: isVisible,
    controller: widget.controller,
    configuration: widget.configuration,
    callbacks: widget.callbacks,
  );

  // 🔄 STATE HELPERS -----------------------------------------------------------

  bool _shouldShowOverlay(
    bool areControlsVisible,
    OmniPlaybackController ctrl,
    PlayerUIVisibilityOptions opts, {
    required bool screenReader,
  }) {
    return ((ctrl.isPlaying || ctrl.isSeeking) &&
            opts.showVideoBottomControlsBar &&
            areControlsVisible &&
            !_isInDoubleTapState) ||
        opts.alwaysShowBottomControlsBar ||
        // With the reader the bar also stays in pause.
        ((opts.showBottomControlsBarOnPause || screenReader) &&
            !ctrl.isPlaying) ||
        (ctrl.isFullScreen &&
            ctrl.isFinished &&
            opts.showBottomControlsBarOnEndedFullscreen);
  }

  bool _shouldShowCenterButton(
    bool areControlsVisible,
    OmniPlaybackController ctrl,
    PlayerUIVisibilityOptions opts,
  ) {
    if (ctrl.usesNativeCenterControls) {
      final atStart = !ctrl.hasStarted && ctrl.isReady && !ctrl.isBuffering;
      final atEnd = ctrl.isFinished;
      return atStart || atEnd;
    }
    return (ctrl.isFinished && !ctrl.isSeeking) ||
        (areControlsVisible &&
            !ctrl.isBuffering &&
            !ctrl.isSeeking &&
            ctrl.isReady &&
            !(ctrl.isFinished && !opts.showReplayButton) &&
            !_isInDoubleTapState);
  }

  bool get _isInDoubleTapState =>
      _tapState == _TapInteractionState.doubleTapForward ||
      _tapState == _TapInteractionState.doubleTapBackward;

  void _onScaleStart(ScaleStartDetails details) => _baseScale = _scale;

  void _onScaleUpdate(ScaleUpdateDetails details) {
    setState(() {
      _scale = (_baseScale * details.scale).clamp(1.0, 5.0);
      if (_scale == 1.0) {
        _offset = Offset.zero;
        return;
      }
      // Pan only once zoomed in, and never past the edges of the video.
      final maxX = (context.size!.width * (_scale - 1)) / 2;
      final maxY = (context.size!.height * (_scale - 1)) / 2;
      _offset += details.focalPointDelta;
      _offset = Offset(
        _offset.dx.clamp(-maxX, maxX),
        _offset.dy.clamp(-maxY, maxY),
      );
    });
  }

  void _handleVerticalDrag(DragUpdateDetails details, BuildContext from) {
    if (details.primaryDelta != null && details.primaryDelta!.abs() > 10) {
      _toggleFullScreen(from);
    }
  }
}

/// Toggles fullscreen from the keys: its action passes a context under the player.
class _FullscreenIntent extends Intent {
  const _FullscreenIntent();
}

// 📚 Interaction states for overlay tap gestures
enum _TapInteractionState {
  idle,
  singleTap,
  doubleTapForward,
  doubleTapBackward,
}
