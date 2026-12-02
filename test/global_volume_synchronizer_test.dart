import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/controllers/global_volume_synchronizer.dart';

import 'support/platform_channel_stubs.dart';

/// Controller reale con volume in memoria, senza WebView: il volume è l'unico
/// membro che il sincronizzatore tocca.
class _VolumeController extends WebmVideoWebViewController {
  _VolumeController({required this.volume})
    : super(
        duration: const Duration(seconds: 10),
        isLive: false,
        size: const Size(640, 360),
        callbacks: const VideoPlayerCallbacks(),
        options: VideoPlayerConfiguration(
          videoSourceConfiguration: VideoSourceConfiguration.network(
            videoUrl: Uri.parse('https://example.com/v.webm'),
          ),
        ),
        videoUrlStr: 'https://example.com/v.webm',
        globalKeyPlayer: GlobalKey<OmniVideoPlayerInitializerState>(),
        isFile: false,
        globalController: null,
      );

  @override
  double volume;

  @override
  bool get isMuted => volume == 0;

  @override
  Future<void> play({bool useGlobalController = true}) async {}
}

void main() {
  setUp(() {
    stubVolumeControllerChannel();
    GlobalPlaybackController().setCurrentVolume(1.0);
  });

  testWidgets('con volume iniziale esplicito, play non lo riscrive', (
    tester,
  ) async {
    final player = _VolumeController(volume: 0.3);
    await tester.pumpWidget(
      GlobalVolumeSynchronizer(
        controller: player,
        preserveInitialVolume: true,
        child: const SizedBox(),
      ),
    );

    await GlobalPlaybackController().requestPlay(player);

    expect(player.volume, 0.3);
  });

  testWidgets('con volume iniziale esplicito, un cambio globale arriva', (
    tester,
  ) async {
    final player = _VolumeController(volume: 0.3);
    await tester.pumpWidget(
      GlobalVolumeSynchronizer(
        controller: player,
        preserveInitialVolume: true,
        child: const SizedBox(),
      ),
    );

    GlobalPlaybackController().setCurrentVolume(0.5);

    expect(player.volume, 0.5);
  });

  testWidgets('senza volume esplicito il player prende il volume globale', (
    tester,
  ) async {
    GlobalPlaybackController().setCurrentVolume(0.6);
    final player = _VolumeController(volume: 0.3);
    await tester.pumpWidget(
      GlobalVolumeSynchronizer(
        controller: player,
        preserveInitialVolume: false,
        child: const SizedBox(),
      ),
    );

    expect(player.volume, 0.6);
  });
}
