import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';
import 'package:omni_video_player/src/widgets/opaque_control_surfaces.dart';

class LoaderIndicator extends StatelessWidget {
  const LoaderIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    // This is the default loadingWidget, so it can be built outside the
    // player: without a theme it falls back to a bare spinner.
    final theme = OmniVideoPlayerTheme.of(context);
    if (theme == null) {
      return CircularProgressIndicator(
        semanticsLabel: const VideoPlayerAccessibilityTheme().loadingLabel,
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: OpaqueControlSurfaces.of(context)
            ? theme.colors.controlButtonBackground
            : theme.colors.controlButtonBackground.withAlpha(100),
        borderRadius: BorderRadius.circular(200),
      ),
      child: CircularProgressIndicator(
        semanticsLabel: theme.accessibility.loadingLabel,
        strokeWidth: 3,
        valueColor: AlwaysStoppedAnimation<Color>(
          theme.colors.controlButtonIcon ?? theme.colors.icon ?? Colors.white,
        ),
      ),
    );
  }
}

/// Names any loader for the screen reader with the theme's `loadingLabel`, in
/// place of whatever the loader says itself.
class LoadingSemantics extends StatelessWidget {
  const LoadingSemantics({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label:
        (OmniVideoPlayerTheme.of(context)?.accessibility ??
                const VideoPlayerAccessibilityTheme())
            .loadingLabel,
    child: ExcludeSemantics(child: child),
  );
}
