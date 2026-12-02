import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:omni_video_player/src/_webm/webm_webview_controller.dart';
import 'package:omni_video_player/src/widgets/controls/video_play_pause_button.dart';

import 'support/platform_channel_stubs.dart';

/// Un controller reale che registra play e pause invece di parlare con una
/// WebView che nei test non esiste.
///
/// Estende il controller WebM perché è quello con il costruttore più semplice:
/// così i quaranta membri dell'interfaccia arrivano gratis e restano da
/// sovrascrivere solo i due che ci interessa osservare.
class _RecordingController extends WebmVideoWebViewController {
  _RecordingController({required this._volume, super.globalController})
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
      );

  double _volume;
  final List<String> calls = [];

  @override
  double get volume => _volume;

  @override
  set volume(double value) => _volume = value;

  @override
  bool get isMuted => _volume == 0;

  @override
  Future<void> play({bool useGlobalController = true}) async =>
      calls.add('play');

  @override
  Future<void> pause({bool useGlobalController = true}) async =>
      calls.add('pause');
}

/// Una dispose che non finisce finché non si apre il cancello: serve a vedere
/// se releaseAllResources la aspetta davvero.
class _SlowDisposeController extends WebmVideoWebViewController {
  _SlowDisposeController(this.gate)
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

  final Completer<void> gate;
  bool disposed = false;

  @override
  Future<void> dispose() async {
    await gate.future;
    disposed = true;
    await super.dispose();
  }
}

void main() {
  setUp(() async {
    stubVolumeControllerChannel();
    // Il controller globale è un singleton condiviso fra i test del file.
    await GlobalPlaybackController().requestPause();
  });

  test('due player muti riproducono insieme, fuori da Android', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final global = GlobalPlaybackController();
    final first = _RecordingController(volume: 0);
    final second = _RecordingController(volume: 0);

    await global.requestPlay(first);
    await global.requestPlay(second);

    // Il caso del report: il secondo che entra nel viewport metteva in pausa il
    // primo, quindi due GIF non potevano animarsi insieme.
    expect(first.calls, ['play']);
    expect(second.calls, ['play']);
  });

  test(
    'un player muto non diventa il player corrente, fuori da Android',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final global = GlobalPlaybackController();
      final muted = _RecordingController(volume: 0);

      await global.requestPlay(muted);

      expect(global.currentVideoPlaying, isNull);
    },
  );

  test('su Android anche i muti si escludono a vicenda', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final global = GlobalPlaybackController();
    final first = _RecordingController(volume: 0);
    final second = _RecordingController(volume: 0);

    await global.requestPlay(first);
    await global.requestPlay(second);

    // La' la risorsa scarsa e' il decoder hardware, non l'audio.
    expect(first.calls, ['play', 'pause']);
    expect(second.calls, ['play']);
    expect(global.currentVideoPlaying, same(second));
  });

  test('un player audibile mette in pausa l\'audibile precedente', () async {
    final global = GlobalPlaybackController();
    final first = _RecordingController(volume: 1);
    final second = _RecordingController(volume: 1);

    await global.requestPlay(first);
    await global.requestPlay(second);

    expect(first.calls, ['play', 'pause']);
    expect(second.calls, ['play']);
    expect(global.currentVideoPlaying, same(second));
  });

  test(
    'un player audibile non mette in pausa i muti, fuori da Android',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final global = GlobalPlaybackController();
      final muted = _RecordingController(volume: 0);
      final audible = _RecordingController(volume: 1);

      await global.requestPlay(muted);
      await global.requestPlay(audible);

      expect(muted.calls, ['play']);
    },
  );

  test('avviare la riproduzione non tocca il volume', () async {
    final global = GlobalPlaybackController();
    global.setCurrentVolume(1);
    final silent = _RecordingController(volume: 0);

    await global.requestPlay(silent);

    // Prima del fix `requestPlay` chiamava `unMute()`, rendendo audibile un
    // player creato di proposito muto.
    expect(silent.volume, 0);
  });

  test('alzare il volume da muto con la freccia o lo slider prende l\'esclusività senza toccare il volume condiviso', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final global = GlobalPlaybackController();
    global.setCurrentVolume(0.3);
    final audible = _RecordingController(volume: 1);
    final muted = _RecordingController(volume: 0);

    await global.requestPlay(audible);
    await global.requestPlay(muted);
    await setPlayerVolume(muted, 0.5);

    expect(global.currentVideoPlaying, same(muted));
    expect(audible.calls, ['play', 'pause']);
    expect(global.currentVolume, 0.3);
  });

  test(
    'smutare un player in riproduzione lo fa entrare nell\'esclusività',
    () async {
      final global = GlobalPlaybackController();
      final audible = _RecordingController(volume: 1);
      final wasMuted = _RecordingController(volume: 0);

      await global.requestPlay(audible);
      await global.requestPlay(wasMuted);

      wasMuted.volume = 1;
      await global.handleVolumeChanged(wasMuted);

      expect(global.currentVideoPlaying, same(wasMuted));
      expect(audible.calls, ['play', 'pause']);
    },
  );

  test('mutare il player corrente lo fa uscire dall\'esclusività, fuori da Android', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final global = GlobalPlaybackController();
    final audible = _RecordingController(volume: 1);

    await global.requestPlay(audible);
    audible.volume = 0;
    await global.handleVolumeChanged(audible);

    expect(global.currentVideoPlaying, isNull);
  });

  test(
    'scendere a zero dallo slider lascia l\'esclusività e segnala il muto',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final global = GlobalPlaybackController();
      final audible = _RecordingController(volume: 1);
      final muteEvents = <bool>[];

      await global.requestPlay(audible);
      await setPlayerVolume(audible, 0, onMuteToggled: muteEvents.add);

      expect(global.currentVideoPlaying, isNull);
      expect(muteEvents, [true]);
    },
  );

  test(
    'il callback di mute vede il volume nuovo sia andando a zero sia uscendone',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final global = GlobalPlaybackController();
      final player = _RecordingController(volume: 1);
      final seen = <double>[];

      await global.requestPlay(player);
      await setPlayerVolume(
        player,
        0,
        onMuteToggled: (_) => seen.add(player.volume),
      );
      await setPlayerVolume(
        player,
        0.5,
        onMuteToggled: (_) => seen.add(player.volume),
      );

      expect(seen, [0, 0.5]);
    },
  );

  test('su Android mutare il player corrente non libera il posto', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final global = GlobalPlaybackController();
    final first = _RecordingController(volume: 1);
    final second = _RecordingController(volume: 1);

    await global.requestPlay(first);
    first.volume = 0;
    await global.handleVolumeChanged(first);
    await global.requestPlay(second);

    expect(first.calls, ['play', 'pause']);
    expect(second.calls, ['play']);
  });

  test(
    'requestPause dal player muto mette in pausa lui, non l\'audibile',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final global = GlobalPlaybackController();
      final audible = _RecordingController(volume: 1);
      final muted = _RecordingController(volume: 0);

      await global.requestPlay(audible);
      await global.requestPlay(muted);
      await global.requestPause(controller: muted);

      expect(muted.calls, ['play', 'pause']);
      expect(audible.calls, ['play']);
      expect(global.currentVideoPlaying, same(audible));
    },
  );

  test('requestPause dal player corrente lo ferma e libera il posto', () async {
    final global = GlobalPlaybackController();
    final audible = _RecordingController(volume: 1);

    await global.requestPlay(audible);
    await global.requestPause(controller: audible);

    expect(audible.calls, ['play', 'pause']);
    expect(global.currentVideoPlaying, isNull);
  });

  test('un cambio di fullscreen ri-valuta il wakelock', () async {
    // Il tap su fullscreen lo gestisce il singolo controller: senza il
    // listener registrato in registerController nessuno ri-valuterebbe.
    // Osservare *quale* decisione prende richiederebbe
    // WakelockPlusPlatformInterface, dipendenza scartata; senza stub
    // `WakelockPlus.enable()` fallisce sul canale e `_syncWakelock` logga,
    // quindi il log è la prova che il predicato è stato ri-eseguito.
    final messages = <String>[];
    final originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) messages.add(message);
    };
    addTearDown(() => debugPrint = originalDebugPrint);

    final global = GlobalPlaybackController();
    final controller = _RecordingController(
      volume: 0,
      globalController: global,
    );
    addTearDown(controller.dispose);

    // In riproduzione ma muto e non fullscreen: non merita il wakelock.
    controller.isPlaying = true;
    await pumpEventQueue();
    messages.clear();

    // Muto ma ora fullscreen: il predicato passa da false a true — un video
    // mutato guardato a schermo intero non deve far spegnere lo schermo.
    controller.isFullScreen = true;
    await pumpEventQueue();

    expect(
      messages.any((m) => m.contains('Failed to update wakelock')),
      isTrue,
      reason: 'nessun tentativo verso WakelockPlus dopo il fullscreen',
    );
  });

  test('releaseAllResources aspetta che ogni dispose sia finita', () async {
    final global = GlobalPlaybackController();
    final gate = Completer<void>();
    final slow = _SlowDisposeController(gate);
    global.registerController(slow);

    var released = false;
    unawaited(global.releaseAllResources().then((_) => released = true));
    await pumpEventQueue();

    // Il decoder nativo torna disponibile solo quando la dispose e' completata:
    // chi apre la fotocamera subito dopo lo troverebbe ancora occupato.
    expect(slow.disposed, isFalse);
    expect(released, isFalse);

    gate.complete();
    await pumpEventQueue();

    expect(slow.disposed, isTrue);
    expect(released, isTrue);
  });

  test('il volume di sistema che risale da zero lascia udibile solo l\'ultimo partito', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final global = GlobalPlaybackController();
    final first = _RecordingController(volume: 0);
    final second = _RecordingController(volume: 0);

    // Il sincronizzatore del volume, senza il widget: ogni player segue il
    // volume condiviso.
    void syncVolume() {
      for (final player in [first, second]) {
        player.volume = global.currentVolume;
      }
    }

    global.registerController(first);
    global.registerController(second);
    global.addListener(syncVolume);
    addTearDown(() {
      global.removeListener(syncVolume);
      global.unregisterController(first);
      global.unregisterController(second);
    });

    await global.handleSystemVolume(0);
    await global.requestPlay(first);
    first.isPlaying = true;
    await global.requestPlay(second);
    second.isPlaying = true;

    await global.handleSystemVolume(0.5);

    expect(first.calls, ['play', 'pause']);
    expect(second.calls, ['play']);
    expect(global.currentVideoPlaying, same(second));
  });
}
