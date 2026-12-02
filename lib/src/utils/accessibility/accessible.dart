import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';

/// A tappable area the screen reader announces as a button, on every platform.
/// With keyboard focus it shows a 2 px ring in the control icon color.
class Accessible extends StatefulWidget {
  const Accessible.clickable({
    super.key,
    this.label,
    this.expanded,
    this.selected,
    this.autofocus = false,
    this.focusNode,
    this.onTap,
    this.splashBorderRadius,
    required this.child,
  });

  final String? label;
  final bool? expanded;
  final bool? selected;
  final bool autofocus;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final BorderRadius? splashBorderRadius;
  final Widget child;

  @override
  State<Accessible> createState() => _AccessibleState();
}

class _AccessibleState extends State<Accessible> {
  bool _showRing = false;

  @override
  Widget build(BuildContext context) {
    final ring = OmniVideoPlayerTheme.of(context)?.colors.controlButtonIcon;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      // TalkBack and VoiceOver ignore `expanded`, so the state goes in the value.
      // The hints are swapped on purpose: collapsedHint reads "Expanded".
      value: switch (widget.expanded) {
        true => MaterialLocalizations.of(context).collapsedHint,
        false => MaterialLocalizations.of(context).expandedHint,
        null => null,
      },
      child: InkWell(
        borderRadius: widget.splashBorderRadius,
        onTap: widget.onTap,
        autofocus: widget.autofocus,
        focusNode: widget.focusNode,
        // Like Material focus highlights: keyboard only, not after a touch.
        onFocusChange: (focused) => setState(
          () => _showRing =
              focused &&
              FocusManager.instance.highlightMode ==
                  FocusHighlightMode.traditional,
        ),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: widget.splashBorderRadius,
            border: _showRing
                ? Border.all(color: ring ?? Colors.white, width: 2)
                : null,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
