import 'package:flutter/widgets.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';

/// Default error placeholder, shown when playback fails.
/// Styled by [OmniVideoPlayerTheme].
class OmniVideoPlayerErrorView extends StatelessWidget {
  /// Creates the error placeholder widget.
  const OmniVideoPlayerErrorView({super.key, this.isUnavailable = false});

  /// Shows [VideoPlayerLabelTheme.videoUnavailableMessage] instead of the generic error.
  final bool isUnavailable;

  @override
  Widget build(BuildContext context) {
    final theme = OmniVideoPlayerTheme.of(context)!;

    return Container(
      color: theme.colors.backgroundError,
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(theme.icons.error, color: theme.colors.textError, size: 42),
            const SizedBox(height: 16),
            Text(
              isUnavailable
                  ? theme.labels.videoUnavailableMessage
                  : theme.labels.errorMessage,
              style: TextStyle(color: theme.colors.textError),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
