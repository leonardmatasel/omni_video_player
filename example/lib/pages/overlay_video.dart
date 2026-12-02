import 'package:example/strings/strings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';

/// La configurazione del player dell'overlay, con i testi in [strings].
VideoPlayerConfiguration overlayConfiguration(Strings strings) =>
    VideoPlayerConfiguration(
      liveLabel: strings.liveLabel,
      videoSourceConfiguration: VideoSourceConfiguration.network(
        videoUrl: Uri.parse('https://www.w3schools.com/tags/mov_bbb.mp4'),
      ).copyWith(autoPlay: true),
      playerUIVisibilityOptions: PlayerUIVisibilityOptions(
        showFullScreenButton: true,
        showPlaybackSpeedButton: true,
        enableZoom: true,
      ),
      playerTheme: const OmniVideoPlayerThemeData().copyWith(
        labels: strings.playerLabels,
        accessibility: strings.playerAccessibility,
      ),
    );

/// Il player dentro una OverlayEntry del Navigator: vive accanto alla route,
/// non dentro, quindi non ha nessuna ModalRoute sopra di se'.
class OverlayVideo extends StatefulWidget {
  const OverlayVideo({super.key});

  @override
  State<OverlayVideo> createState() => _OverlayVideoState();
}

class _OverlayVideoState extends State<OverlayVideo> {
  // Chiude l'overlay anche se la pagina esce col tasto indietro.
  OverlayEntry? _entry;

  @override
  void dispose() {
    _closeOverlay();
    super.dispose();
  }

  void _openOverlay(Strings strings) {
    final entry = OverlayEntry(
      builder: (_) => _OverlayPlayer(strings: strings, onClose: _closeOverlay),
    );
    _entry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  void _closeOverlay() {
    _entry?.remove();
    _entry = null;
  }

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(Localizations.localeOf(context).languageCode);
    return Scaffold(
      backgroundColor: Colors.indigo.shade900,
      body: Center(
        child: FilledButton.icon(
          onPressed: () => _openOverlay(strings),
          icon: const Icon(Icons.picture_in_picture_alt),
          label: Text(strings.openOverlay),
        ),
      ),
    );
  }
}

class _OverlayPlayer extends StatelessWidget {
  const _OverlayPlayer({required this.strings, required this.onClose});

  final Strings strings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      child: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              // Senza un box vincolato il player prende tutta l'altezza e la
              // barra dei controlli finisce a fondo schermo, lontana dal video.
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: OmniVideoPlayer(
                  callbacks: VideoPlayerCallbacks(),
                  configuration: overlayConfiguration(strings),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
