import 'package:example/parameters.dart';
import 'package:example/strings/strings.dart';
import 'package:omni_video_player/omni_video_player.dart';

class StringsIt extends Strings {
  const StringsIt();

  @override
  String get languageName => 'Italiano';
  @override
  String get liveLabel => 'IN DIRETTA';
  @override
  VideoPlayerLabelTheme get playerLabels => const VideoPlayerLabelTheme(
    errorMessage: 'Si è verificato un errore nel caricamento del video.',
    videoUnavailableMessage: 'Questo video non è più disponibile.',
    autoQualityLabel: 'auto',
  );
  @override
  VideoPlayerAccessibilityTheme get playerAccessibility =>
      const VideoPlayerAccessibilityTheme(
        playButtonLabel: 'Riproduci il video',
        pauseButtonLabel: 'Metti in pausa il video',
        fullscreenButtonLabel: 'Apri a schermo intero',
        exitFullscreenButtonLabel: 'Esci dallo schermo intero',
        muteButtonLabel: "Disattiva l'audio",
        unmuteButtonLabel: "Riattiva l'audio",
        qualityButtonLabel: 'Cambia la qualità del video',
        playbackSpeedButtonLabel: 'Cambia la velocità di riproduzione',
        replayButtonLabel: 'Riguarda il video',
        nextTrackLabel: 'Video successivo',
        previousTrackLabel: 'Video precedente',
        loadingLabel: 'Caricamento del video',
        thumbnailLabel: 'Anteprima del video',
        seekBarLabel: 'Avanzamento del video',
        volumeSliderLabel: 'Volume',
      );
  @override
  String get title => 'Configuratore';
  @override
  String get source => 'Sorgente';
  @override
  String get fileOnWeb => 'Sul web il browser non dà il percorso del file';
  @override
  String get notAVideo => 'Scegli un video: mp4, mov, m4v, webm o mkv';
  @override
  String pendingChanges(int count) => count == 1
      ? '1 modifica da applicare: il video riparte'
      : '$count modifiche da applicare: il video riparte';
  @override
  String get discard => 'Annulla';
  @override
  String get apply => 'Applica';
  @override
  String get dartCode => 'Codice Dart';
  @override
  String get copy => 'Copia';
  @override
  String get codeCopied => 'Codice copiato';
  @override
  String get playlist => 'Playlist';
  @override
  String get overlay => 'Overlay';
  @override
  String get openOverlay => 'Apri il video in overlay';
  @override
  String get previousSong => 'Brano precedente';
  @override
  String get nextSong => 'Brano successivo';
  @override
  String groupName(ParameterGroup group) => switch (group) {
    ParameterGroup.video => 'Video e riproduzione',
    ParameterGroup.controls => 'Controlli',
    ParameterGroup.screen => 'Schermo e formato',
    ParameterGroup.colors => 'Colori e forme',
  };
  @override
  String changedCount(int count) =>
      count == 1 ? '1 modificato' : '$count modificati';
  @override
  String defaultIs(String value) => 'Default: $value';
  @override
  String get yes => 'Sì';
  @override
  String get no => 'No';
  @override
  String seconds(int count) => '$count s';
  @override
  String get packageDefault => 'Predefinito';
  @override
  String get notSet => 'non impostato';
  @override
  String unavailable(Unavailable reason) => switch (reason) {
    Unavailable.noQualities => 'Questo video non ha qualità fra cui scegliere',
    Unavailable.vimeoPreferredOnly => 'Vimeo usa solo la qualità preferita',
    Unavailable.onlyYoutube => 'Solo per i video di YouTube',
    Unavailable.webEmbed => 'Sul web YouTube e Vimeo usano il loro player',
    Unavailable.noEffectOnAndroid => 'Su Android non ha effetto',
    Unavailable.onlyLinks => 'Solo per i link mp4, webm e HLS',
    Unavailable.webDoesNotTurn => 'Sul web lo schermo non ruota',
  };
  @override
  String get notAmongAvailable => 'Non è fra le qualità disponibili';
  @override
  String get notAmongAvailableSpeeds => 'Non è fra le velocità disponibili';
  @override
  String get language => 'Lingua';
  @override
  String get pendingTag => 'da applicare';
  @override
  List<String> get colorNames => const [
    'Bianco',
    'Nero',
    'Blu',
    'Rosso',
    'Arancione',
    'Giallo',
    'Verde',
    'Viola',
  ];
  @override
  Map<String, ParameterText> get parameterTexts => const {
    'autoPlay': (
      name: 'Avvio automatico',
      help: 'Il video parte da solo appena è pronto.',
    ),
    'autoMuteOnStart': (
      name: 'Parte senza audio',
      help: 'Il video parte senza suono.',
    ),
    'initialVolume': (
      name: 'Volume iniziale',
      help:
          'Quanto è alto il volume alla partenza; se non impostato, segue gli '
          'altri player.',
    ),
    'initialPosition': (
      name: 'Parti da',
      help: 'Il secondo da cui parte il video.',
    ),
    'availablePlaybackSpeed': (
      name: 'Velocità offerte',
      help: 'Le velocità che puoi scegliere dal menu della velocità.',
    ),
    'initialPlaybackSpeed': (
      name: 'Velocità iniziale',
      help: 'Quanto va veloce il video quando parte.',
    ),
    'availableQualities': (
      name: 'Qualità offerte',
      help: 'Le qualità che il player può usare; se non impostate, tutte.',
    ),
    'preferredQualities': (
      name: 'Qualità preferite',
      help: 'Le qualità che il player prova per prime, se il video le ha.',
    ),
    'allowSeeking': (
      name: 'Salti permessi',
      help: 'Puoi saltare a un altro punto del video.',
    ),
    'timeoutDuration': (
      name: 'Attesa massima',
      help: 'Quanto aspetta il player il video prima di mostrare un errore.',
    ),
    'synchronizeMuteAcrossPlayers': (
      name: 'Muto condiviso',
      help:
          'Togliere il suono a questo video lo toglie anche agli altri player.',
    ),
    'mixWithOthers': (
      name: 'Insieme alle altre app',
      help: 'La musica delle altre app continua sotto il suono del video.',
    ),
    'pauseWhenOutOfView': (
      name: 'Pausa fuori vista',
      help: 'Il video si ferma quando lo scorri fuori dallo schermo.',
    ),
    'keepAlive': (
      name: 'Tieni in vita',
      help: 'Il video tiene il punto quando il player esce dalla pagina.',
    ),
    'autoFullScreenAtStart': (
      name: 'Schermo intero alla partenza',
      help: 'Il video si apre a schermo intero appena è pronto.',
    ),
    'youtubeWebView.forceWebViewOnly': (
      name: 'Solo il player web di YouTube',
      help: 'I video di YouTube vanno sempre nel player web di YouTube.',
    ),
    'youtubeWebView.enableFallback': (
      name: 'Player web di YouTube di riserva',
      help: 'Se un video di YouTube non si carica, subentra il player web.',
    ),
    'youtubeWebView.useNativeControls': (
      name: 'I bottoni di YouTube',
      help: 'Nel player web di YouTube, il play e il doppio tocco di YouTube.',
    ),
    'enableBackgroundOverlayClip': (
      name: 'Alone arrotondato',
      help: "L'alone sfocato dietro il video resta dentro gli angoli arrotondati.",
    ),
    'thumbnailFit': (
      name: "Adattamento dell'anteprima",
      help: "Come l'immagine di anteprima riempie il player prima del video.",
    ),
    'showSeekBar': (
      name: 'Barra di avanzamento',
      help: 'La barra che mostra quanto video è già passato.',
    ),
    'showCurrentTime': (
      name: 'Tempo trascorso',
      help: 'Il minuto e il secondo a cui è arrivato il video.',
    ),
    'showDurationTime': (
      name: 'Durata totale',
      help: 'Quanto dura il video intero.',
    ),
    'showRemainingTime': (
      name: 'Tempo rimanente',
      help: 'Quanto manca alla fine.',
    ),
    'showLiveIndicator': (
      name: 'Etichetta della diretta',
      help: "Un'etichetta che dice che il video è in diretta.",
    ),
    'showLoadingWidget': (
      name: 'Rotella di caricamento',
      help: 'Una rotella mentre il video si carica o si ferma a caricare.',
    ),
    'showSeekingIndicator': (
      name: 'Rotella del salto',
      help: 'Una rotella sul video mentre salta a un altro punto.',
    ),
    'showErrorPlaceholder': (
      name: "Messaggio d'errore",
      help: 'Un messaggio al posto del video quando non si può riprodurre.',
    ),
    'showReplayButton': (
      name: 'Bottone per riguardare',
      help: 'Un bottone per riguardare il video quando finisce.',
    ),
    'showThumbnailAtStart': (
      name: 'Anteprima alla partenza',
      help: "L'immagine di anteprima mostrata prima che il video parta.",
    ),
    'showVideoBottomControlsBar': (
      name: 'Barra in basso',
      help: 'La barra con i bottoni e i tempi sotto il video.',
    ),
    'showBottomControlsBarOnEndedFullscreen': (
      name: 'Barra in basso alla fine, a schermo intero',
      help:
          'A schermo intero, la barra in basso torna quando il video finisce.',
    ),
    'alwaysShowBottomControlsBar': (
      name: 'Barra in basso sempre visibile',
      help: 'La barra in basso non si nasconde mai, neanche prima del video.',
    ),
    'showBottomControlsBarOnPause': (
      name: 'Barra in basso in pausa',
      help: 'La barra in basso resta sullo schermo mentre il video è in pausa.',
    ),
    'showFullScreenButton': (
      name: 'Bottone dello schermo intero',
      help: 'Apre il video a schermo intero.',
    ),
    'showMuteUnMuteButton': (
      name: 'Bottone del muto',
      help: 'Spegne e riaccende il suono.',
    ),
    'showPlayPauseReplayButton': (
      name: 'Play al centro',
      help:
          'Il grande bottone play e pausa al centro, fuori dallo schermo '
          'intero.',
    ),
    'showSwitchVideoQuality': (
      name: 'Bottone della qualità',
      help: 'Apre il menu per cambiare la qualità del video.',
    ),
    'showSwitchWhenOnlyAuto': (
      name: 'Bottone della qualità con solo Auto',
      help: "Il bottone della qualità c'è anche se Auto è l'unica scelta.",
    ),
    'showPlaybackSpeedButton': (
      name: 'Bottone della velocità',
      help: 'Apre il menu per cambiare velocità; mai nelle dirette.',
    ),
    'showGradientBottomControl': (
      name: 'Sfumatura sotto i controlli',
      help: 'Scurisce il fondo del video perché i controlli restino leggibili.',
    ),
    'useSafeAreaForBottomControls': (
      name: 'Barra in basso lontana dai bordi',
      help: 'Tiene la barra in basso lontana da notch e barra dei gesti.',
    ),
    'showScrubbingThumbnailPreview': (
      name: 'Anteprima mentre trascini',
      help: 'Un fotogramma del video sopra la barra mentre la trascini.',
    ),
    'enableForwardGesture': (
      name: 'Doppio tocco avanti',
      help: 'Un doppio tocco a destra va avanti.',
    ),
    'enableBackwardGesture': (
      name: 'Doppio tocco indietro',
      help: 'Un doppio tocco a sinistra torna indietro.',
    ),
    'enableZoom': (
      name: 'Pizzica per ingrandire',
      help: 'Pizzicando lo schermo il video si ingrandisce.',
    ),
    'enableExitFullscreenOnVerticalSwipe': (
      name: 'Scorri giù per uscire',
      help:
          'A schermo intero, scorrere verso il basso riporta il video nella '
          'pagina.',
    ),
    'enableOrientationLock': (
      name: 'Ruota col video',
      help: 'A schermo intero, lo schermo ruota come il video e resta così.',
    ),
    'fitVideoToBounds': (
      name: 'Player grande come il video',
      help: 'Il player prende la misura del video invece di tutto lo spazio.',
    ),
    'videoFit': (
      name: 'Adattamento del video',
      help: 'Come il video riempie il player: intero, tagliato o stirato.',
    ),
    'customAspectRatioNormal': (
      name: 'Forma nella pagina',
      help: 'Il rapporto fra larghezza e altezza del player nella pagina.',
    ),
    'customAspectRatioFullScreen': (
      name: 'Forma a schermo intero',
      help: 'Il rapporto fra larghezza e altezza del video a schermo intero.',
    ),
    'controlsPersistenceDuration': (
      name: 'I controlli restano per',
      help: "Quanto restano i controlli sullo schermo dopo l'ultimo tocco.",
    ),
    'fullscreenOrientation': (
      name: 'Orientamento a schermo intero',
      help:
          'Come ruota lo schermo a schermo intero; se non impostato, come il '
          'video.',
    ),
    'restoreOrientationsAfterFullscreen': (
      name: 'Orientamenti dopo lo schermo intero',
      help: 'Come può ruotare lo schermo finito lo schermo intero.',
    ),
    'colors.active': (
      name: 'Avanzamento',
      help: 'Il colore della parte già vista sulla barra di avanzamento.',
    ),
    'colors.thumb': (
      name: 'Cursore della barra',
      help: 'Il colore del pallino che trascini sulla barra di avanzamento.',
    ),
    'colors.inactive': (
      name: 'Resto della barra',
      help: 'Il colore della parte della barra non ancora vista.',
    ),
    'colors.backgroundThumbnail': (
      name: 'Sfondo della copertina',
      help:
          "Il colore dietro l'immagine di copertina prima che il video parta.",
    ),
    'colors.controlButtonIcon': (
      name: 'Icona del play',
      help: 'Il colore delle icone di play, pausa e riguarda.',
    ),
    'colors.controlButtonBackground': (
      name: 'Sfondo del play',
      help: 'Il colore del cerchio dietro le icone di play, pausa e riguarda.',
    ),
    'colors.liveIndicator': (
      name: 'Etichetta della diretta',
      help: "Il colore dell'etichetta che segna un video in diretta.",
    ),
    'colors.icon': (
      name: 'Icone',
      help: 'Il colore delle icone sulla barra dei controlli.',
    ),
    'colors.backgroundError': (
      name: "Sfondo dell'errore",
      help: 'Il colore dietro il messaggio quando il video non si può vedere.',
    ),
    'colors.textError': (
      name: "Testo dell'errore",
      help: 'Il colore del messaggio quando il video non si può vedere.',
    ),
    'colors.textDefault': (
      name: 'Testo',
      help: 'Il colore dei tempi e degli altri testi sul video.',
    ),
    'colors.menuBackground': (
      name: 'Sfondo dei menu',
      help: 'Il colore dietro i menu della qualità e della velocità.',
    ),
    'colors.menuText': (
      name: 'Testo dei menu',
      help: 'Il colore delle voci nei menu della qualità e della velocità.',
    ),
    'colors.menuTextSelected': (
      name: 'Voce scelta',
      help: 'Il colore della voce scelta nei menu della qualità e della velocità.',
    ),
    'colors.menuIconSelected': (
      name: 'Spunta dei menu',
      help: 'Il colore della spunta accanto alla voce scelta nei menu.',
    ),
    'colors.volumeOverlayBackground': (
      name: 'Sfondo del volume',
      help: 'Il colore dietro il cursore del volume.',
    ),
    'colors.volumeColorActiveSlider': (
      name: 'Livello del volume',
      help: "Il colore del cursore del volume mentre c'è suono.",
    ),
    'colors.volumeColorInactiveSlider': (
      name: 'Volume a zero',
      help: 'Il colore del cursore del volume quando il suono è spento.',
    ),
    'shapes.borderRadius': (
      name: 'Angoli del player',
      help: 'Quanto sono arrotondati gli angoli del player.',
    ),
    'shapes.menuBorderRadius': (
      name: 'Angoli dei menu',
      help:
          'Quanto sono arrotondati gli angoli dei menu di qualità, velocità e '
          'volume.',
    ),
    'backdrop.backgroundColor': (
      name: 'Alone dietro',
      help:
          "Il colore dell'alone sfocato intorno al player; se non impostato, "
          'niente alone.',
    ),
    'backdrop.alpha': (
      name: "Intensità dell'alone",
      help: "Quanto è coprente l'alone intorno al player, da 0 a 255.",
    ),
  };
}
