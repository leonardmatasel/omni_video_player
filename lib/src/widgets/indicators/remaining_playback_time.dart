import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player/theme/omni_video_player_theme.dart';

/// Remaining time as `HH:MM:SS` or `MM:SS`, typically in the player UI.
class RemainingPlaybackTime extends StatelessWidget {
  /// Creates a widget to display the remaining video duration.
  const RemainingPlaybackTime({super.key, required this.duration});

  /// The remaining time to be displayed.
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final theme = OmniVideoPlayerTheme.of(context)!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: Text(
        _formatDuration(duration),
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: theme.colors.textDefault),
      ),
    );
  }

  /// Converts a [Duration] into a string like `HH:MM:SS` or `MM:SS`.
  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes % 60;
    final seconds = d.inSeconds % 60;

    if (hours > 0) {
      return '${hours.toTwoDigits()}:${minutes.toTwoDigits()}:${seconds.toTwoDigits()}';
    } else {
      return '${minutes.toTwoDigits()}:${seconds.toTwoDigits()}';
    }
  }
}

/// Extension method for formatting numbers as two-digit strings.
extension on int {
  String toTwoDigits() => this > 9 ? '$this' : '0$this';
}
