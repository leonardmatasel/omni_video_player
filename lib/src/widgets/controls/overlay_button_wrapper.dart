import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Widget wrapper generico per overlay legati a un pulsante
class OverlayButtonWrapper extends StatefulWidget {
  const OverlayButtonWrapper({
    super.key,
    required this.childBuilder,
    required this.overlayBuilder,
    required this.onStartInteraction,
    required this.onEndInteraction,
    this.targetAnchor = Alignment.topCenter,
    this.followerAnchor = Alignment.bottomCenter,
  });

  /// Builds the button. When the panel closes, [focusNode] takes the focus
  /// back if it was opened with the screen reader; otherwise focus returns to
  /// where it was before opening.
  final Widget Function(
    VoidCallback toggleOverlay,
    bool expanded,
    FocusNode focusNode,
  )
  childBuilder;

  /// Builder dell'overlay, riceve una funzione dismiss per chiuderlo
  final Widget Function(VoidCallback dismissOverlay) overlayBuilder;

  final Alignment targetAnchor;

  final Alignment followerAnchor;

  final VoidCallback onStartInteraction;
  final VoidCallback onEndInteraction;

  @override
  State<OverlayButtonWrapper> createState() => _OverlayButtonWrapperState();
}

class _OverlayButtonWrapperState extends State<OverlayButtonWrapper> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  final FocusNode _buttonFocus = FocusNode();
  FocusNode? _focusBeforeOpen;
  bool _openedWithReader = false;

  void _dismissOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    // The reader goes back to the button; touch and keys to where they were.
    (_openedWithReader ? _buttonFocus : _focusBeforeOpen)?.requestFocus();
    _focusBeforeOpen = null;
    widget.onEndInteraction();
    setState(() {});
  }

  void _toggleOverlay() {
    if (_overlayEntry != null) {
      _dismissOverlay();
      return;
    }

    _focusBeforeOpen = FocusManager.instance.primaryFocus;
    _openedWithReader = MediaQuery.accessibleNavigationOf(context);
    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            // Closes on a tap outside; the reader sees only the panel and Dismiss.
            Positioned.fill(
              child: ModalBarrier(
                onDismiss: _dismissOverlay,
                semanticsLabel: MaterialLocalizations.of(
                  context,
                ).modalBarrierDismissLabel,
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor: widget.targetAnchor,
              followerAnchor: widget.followerAnchor,
              child: Material(
                color: Colors.transparent,
                // Web maps the arrows to scrolling: here they move between items.
                child: Shortcuts(
                  shortcuts: const {
                    SingleActivator(LogicalKeyboardKey.arrowUp):
                        DirectionalFocusIntent(TraversalDirection.up),
                    SingleActivator(LogicalKeyboardKey.arrowDown):
                        DirectionalFocusIntent(TraversalDirection.down),
                    SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
                  },
                  child: Actions(
                    actions: {
                      DismissIntent: CallbackAction<DismissIntent>(
                        onInvoke: (_) => _dismissOverlay(),
                      ),
                    },
                    child: FocusScope(
                      child: InheritedTheme.captureAll(
                        this.context,
                        widget.overlayBuilder(_dismissOverlay),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    widget.onStartInteraction();
    Overlay.of(context, rootOverlay: true).insert(_overlayEntry!);
    setState(() {});
  }

  @override
  void dispose() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      widget.onEndInteraction();
    }
    _buttonFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: widget.childBuilder(
        _toggleOverlay,
        _overlayEntry != null,
        _buttonFocus,
      ),
    );
  }
}
