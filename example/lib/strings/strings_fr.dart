import 'package:example/parameters.dart';
import 'package:example/strings/strings.dart';
import 'package:omni_video_player/omni_video_player.dart';

class StringsFr extends Strings {
  const StringsFr();

  @override
  String get languageName => 'Français';
  @override
  String get liveLabel => 'EN DIRECT';
  @override
  VideoPlayerLabelTheme get playerLabels => const VideoPlayerLabelTheme(
    errorMessage: 'Une erreur est survenue lors du chargement de la vidéo.',
    videoUnavailableMessage: "Cette vidéo n'est plus disponible.",
    autoQualityLabel: 'auto',
  );
  @override
  VideoPlayerAccessibilityTheme get playerAccessibility =>
      const VideoPlayerAccessibilityTheme(
        playButtonLabel: 'Lire la vidéo',
        pauseButtonLabel: 'Mettre la vidéo en pause',
        fullscreenButtonLabel: 'Passer en plein écran',
        exitFullscreenButtonLabel: 'Quitter le plein écran',
        muteButtonLabel: 'Couper le son',
        unmuteButtonLabel: 'Remettre le son',
        qualityButtonLabel: 'Changer la qualité de la vidéo',
        playbackSpeedButtonLabel: 'Changer la vitesse de lecture',
        replayButtonLabel: 'Revoir la vidéo',
        nextTrackLabel: 'Vidéo suivante',
        previousTrackLabel: 'Vidéo précédente',
        loadingLabel: 'Chargement de la vidéo',
        thumbnailLabel: 'Aperçu de la vidéo',
        seekBarLabel: 'Progression de la vidéo',
        volumeSliderLabel: 'Volume',
      );
  @override
  String get title => 'Configurateur';
  @override
  String get source => 'Source';
  @override
  String get fileOnWeb =>
      'Sur le web, le navigateur ne donne pas le chemin du fichier';
  @override
  String get notAVideo => 'Choisissez une vidéo : mp4, mov, m4v, webm ou mkv';
  @override
  String pendingChanges(int count) => count == 1
      ? '1 modification à appliquer : la vidéo redémarre'
      : '$count modifications à appliquer : la vidéo redémarre';
  @override
  String get discard => 'Ignorer';
  @override
  String get apply => 'Appliquer';
  @override
  String get dartCode => 'Code Dart';
  @override
  String get copy => 'Copier';
  @override
  String get codeCopied => 'Code copié';
  @override
  String get playlist => 'Playlist';
  @override
  String get overlay => 'Overlay';
  @override
  String get openOverlay => 'Ouvrir la vidéo en overlay';
  @override
  String get previousSong => 'Morceau précédent';
  @override
  String get nextSong => 'Morceau suivant';
  @override
  String groupName(ParameterGroup group) => switch (group) {
    ParameterGroup.video => 'Vidéo et lecture',
    ParameterGroup.controls => 'Commandes',
    ParameterGroup.screen => 'Écran et format',
    ParameterGroup.colors => 'Couleurs et formes',
  };
  @override
  String changedCount(int count) =>
      count == 1 ? '1 modifié' : '$count modifiés';
  @override
  String defaultIs(String value) => 'Par défaut : $value';
  @override
  String get yes => 'Oui';
  @override
  String get no => 'Non';
  @override
  String seconds(int count) => '$count s';
  @override
  String get packageDefault => 'Par défaut';
  @override
  String get notSet => 'non défini';
  @override
  String unavailable(Unavailable reason) => switch (reason) {
    Unavailable.noQualities => "Cette vidéo n'a pas de qualités au choix",
    Unavailable.vimeoPreferredOnly => 'Vimeo ne prend que la qualité préférée',
    Unavailable.onlyYoutube => 'Uniquement pour les vidéos YouTube',
    Unavailable.webEmbed =>
      'Sur le web, YouTube et Vimeo utilisent leur propre lecteur',
    Unavailable.noEffectOnAndroid => "Sur Android, cela n'a aucun effet",
    Unavailable.onlyLinks => 'Uniquement pour les liens mp4, webm et HLS',
    Unavailable.webDoesNotTurn => "Sur le web, l'écran ne pivote pas",
  };
  @override
  String get notAmongAvailable => "Ne fait pas partie des qualités disponibles";
  @override
  String get notAmongAvailableSpeeds =>
      'Ne fait pas partie des vitesses disponibles';
  @override
  String get language => 'Langue';
  @override
  String get pendingTag => 'à appliquer';
  @override
  List<String> get colorNames => const [
    'Blanc',
    'Noir',
    'Bleu',
    'Rouge',
    'Orange',
    'Jaune',
    'Vert',
    'Violet',
  ];
  @override
  Map<String, ParameterText> get parameterTexts => const {
    'autoPlay': (
      name: 'Lecture automatique',
      help: 'La vidéo démarre seule dès qu’elle est prête.',
    ),
    'autoMuteOnStart': (
      name: 'Démarrer sans son',
      help: 'La vidéo démarre sans le son.',
    ),
    'initialVolume': (
      name: 'Volume de départ',
      help: 'Le volume au démarrage ; non défini, il suit les autres lecteurs.',
    ),
    'initialPosition': (
      name: 'Démarrer à',
      help: 'La seconde à laquelle la vidéo démarre.',
    ),
    'availablePlaybackSpeed': (
      name: 'Vitesses proposées',
      help: 'Les vitesses que l’on peut choisir dans le menu des vitesses.',
    ),
    'initialPlaybackSpeed': (
      name: 'Vitesse de départ',
      help: 'La vitesse de lecture au démarrage de la vidéo.',
    ),
    'availableQualities': (
      name: 'Qualités proposées',
      help: 'Les qualités que le lecteur peut utiliser ; non défini, toutes.',
    ),
    'preferredQualities': (
      name: 'Qualités préférées',
      help: 'Les qualités que le lecteur essaie d’abord, si la vidéo les a.',
    ),
    'allowSeeking': (
      name: 'Déplacement autorisé',
      help: 'On peut sauter à un autre moment de la vidéo.',
    ),
    'timeoutDuration': (
      name: 'Délai de chargement',
      help: 'Le temps d’attente de la vidéo avant d’afficher une erreur.',
    ),
    'synchronizeMuteAcrossPlayers': (
      name: 'Sourdine partagée',
      help: 'Couper le son de cette vidéo le coupe aussi dans les autres lecteurs.',
    ),
    'mixWithOthers': (
      name: 'Mélanger avec les autres apps',
      help: 'La musique des autres apps continue sous le son de la vidéo.',
    ),
    'pauseWhenOutOfView': (
      name: 'Pause hors de l’écran',
      help: 'La vidéo s’arrête quand on la fait défiler hors de l’écran.',
    ),
    'keepAlive': (
      name: 'Garder en vie',
      help: 'La vidéo garde sa position quand le lecteur quitte la page.',
    ),
    'autoFullScreenAtStart': (
      name: 'Plein écran au démarrage',
      help: 'La vidéo s’ouvre en plein écran dès qu’elle est prête.',
    ),
    'youtubeWebView.forceWebViewOnly': (
      name: 'Lecteur web YouTube seulement',
      help:
          'Les vidéos YouTube passent toujours par le lecteur web de YouTube.',
    ),
    'youtubeWebView.enableFallback': (
      name: 'Lecteur web YouTube en secours',
      help: 'Si une vidéo YouTube ne charge pas, le lecteur web de YouTube prend le relais.',
    ),
    'youtubeWebView.useNativeControls': (
      name: 'Boutons de YouTube',
      help:
          'Dans le lecteur web, le bouton lecture et le double tap de YouTube.',
    ),
    'enableBackgroundOverlayClip': (
      name: 'Fond arrondi',
      help: 'Le halo flou derrière la vidéo reste dans ses coins arrondis.',
    ),
    'thumbnailFit': (
      name: 'Ajustement de la miniature',
      help: 'Comment l’image d’aperçu remplit le lecteur avant la vidéo.',
    ),
    'showSeekBar': (
      name: 'Barre de progression',
      help: 'La barre qui montre où en est la vidéo.',
    ),
    'showCurrentTime': (
      name: 'Temps écoulé',
      help: 'La minute et la seconde atteintes par la vidéo.',
    ),
    'showDurationTime': (
      name: 'Durée totale',
      help: 'La durée de la vidéo entière.',
    ),
    'showRemainingTime': (
      name: 'Temps restant',
      help: 'Ce qu’il reste avant la fin.',
    ),
    'showLiveIndicator': (
      name: 'Badge direct',
      help: 'Un badge qui indique que le flux est en direct.',
    ),
    'showLoadingWidget': (
      name: 'Indicateur de chargement',
      help: 'Un indicateur pendant le chargement ou la mise en mémoire.',
    ),
    'showSeekingIndicator': (
      name: 'Indicateur de déplacement',
      help:
          'Un indicateur sur la vidéo pendant qu’elle saute à un autre moment.',
    ),
    'showErrorPlaceholder': (
      name: 'Message d’erreur',
      help:
          'Un message à la place de la vidéo quand elle ne peut pas être lue.',
    ),
    'showReplayButton': (
      name: 'Bouton revoir',
      help: 'Un bouton pour revoir la vidéo une fois finie.',
    ),
    'showThumbnailAtStart': (
      name: 'Miniature au départ',
      help: 'L’image d’aperçu montrée avant que la vidéo démarre.',
    ),
    'showVideoBottomControlsBar': (
      name: 'Barre du bas',
      help: 'La barre avec les boutons et les temps sous la vidéo.',
    ),
    'showBottomControlsBarOnEndedFullscreen': (
      name: 'Barre du bas à la fin en plein écran',
      help: 'En plein écran, la barre du bas revient à la fin de la vidéo.',
    ),
    'alwaysShowBottomControlsBar': (
      name: 'Barre du bas toujours visible',
      help: 'La barre du bas ne se cache jamais, même avant le démarrage.',
    ),
    'showBottomControlsBarOnPause': (
      name: 'Barre du bas en pause',
      help: 'La barre du bas reste à l’écran pendant la pause.',
    ),
    'showFullScreenButton': (
      name: 'Bouton plein écran',
      help: 'Ouvre la vidéo en plein écran.',
    ),
    'showMuteUnMuteButton': (
      name: 'Bouton sourdine',
      help: 'Coupe et remet le son.',
    ),
    'showPlayPauseReplayButton': (
      name: 'Bouton lecture central',
      help: 'Le grand bouton lecture et pause au centre, hors plein écran.',
    ),
    'showSwitchVideoQuality': (
      name: 'Bouton qualité',
      help: 'Ouvre le menu pour changer la qualité de la vidéo.',
    ),
    'showSwitchWhenOnlyAuto': (
      name: 'Bouton qualité avec Auto seul',
      help: 'Le bouton qualité s’affiche même si Auto est le seul choix.',
    ),
    'showPlaybackSpeedButton': (
      name: 'Bouton vitesse',
      help: 'Ouvre le menu des vitesses ; jamais sur les directs.',
    ),
    'showGradientBottomControl': (
      name: 'Dégradé sous les commandes',
      help: 'Assombrit le bas de la vidéo pour que les commandes restent lisibles.',
    ),
    'useSafeAreaForBottomControls': (
      name: 'Barre du bas hors des encoches',
      help: 'Éloigne la barre du bas des encoches et de la barre des gestes.',
    ),
    'showScrubbingThumbnailPreview': (
      name: 'Aperçu pendant le glissement',
      help: 'Une petite image de la vidéo au-dessus de la barre quand on la glisse.',
    ),
    'enableForwardGesture': (
      name: 'Double tap pour avancer',
      help: 'Un double tap à droite avance.',
    ),
    'enableBackwardGesture': (
      name: 'Double tap pour reculer',
      help: 'Un double tap à gauche recule.',
    ),
    'enableZoom': (
      name: 'Pincer pour zoomer',
      help: 'Pincer l’écran agrandit la vidéo.',
    ),
    'enableExitFullscreenOnVerticalSwipe': (
      name: 'Glisser vers le bas pour quitter',
      help: 'En plein écran, un glissement vers le bas ramène la vidéo dans la page.',
    ),
    'enableOrientationLock': (
      name: 'Pivoter avec la vidéo',
      help: 'En plein écran, l’écran pivote selon la vidéo et y reste.',
    ),
    'fitVideoToBounds': (
      name: 'Lecteur à la taille de la vidéo',
      help: 'Le lecteur prend la taille de la vidéo au lieu de tout l’espace.',
    ),
    'videoFit': (
      name: 'Ajustement de la vidéo',
      help: 'Comment la vidéo remplit le lecteur : entière, rognée ou étirée.',
    ),
    'customAspectRatioNormal': (
      name: 'Forme dans la page',
      help: 'Le rapport largeur sur hauteur du lecteur dans la page.',
    ),
    'customAspectRatioFullScreen': (
      name: 'Forme en plein écran',
      help: 'Le rapport largeur sur hauteur de la vidéo en plein écran.',
    ),
    'controlsPersistenceDuration': (
      name: 'Durée des commandes',
      help: 'Combien de temps les commandes restent après le dernier toucher.',
    ),
    'fullscreenOrientation': (
      name: 'Orientation en plein écran',
      help: 'Le sens de l’écran en plein écran ; non défini, comme la vidéo.',
    ),
    'restoreOrientationsAfterFullscreen': (
      name: 'Orientations après le plein écran',
      help: 'Les sens que l’écran peut prendre une fois sorti du plein écran.',
    ),
    'colors.active': (
      name: 'Progression',
      help: 'La couleur de la partie lue de la barre de progression.',
    ),
    'colors.thumb': (
      name: 'Curseur de la barre',
      help: 'La couleur du point que l’on glisse sur la barre de progression.',
    ),
    'colors.inactive': (
      name: 'Reste de la barre',
      help: 'La couleur de la partie de la barre pas encore lue.',
    ),
    'colors.backgroundThumbnail': (
      name: 'Fond de la couverture',
      help: 'La couleur derrière l’image de couverture avant la vidéo.',
    ),
    'colors.controlButtonIcon': (
      name: 'Icône du bouton lecture',
      help: 'La couleur des icônes lecture, pause et revoir.',
    ),
    'colors.controlButtonBackground': (
      name: 'Fond du bouton lecture',
      help:
          'La couleur du cercle derrière les icônes lecture, pause et revoir.',
    ),
    'colors.liveIndicator': (
      name: 'Badge direct',
      help: 'La couleur du badge qui marque une vidéo en direct.',
    ),
    'colors.icon': (
      name: 'Icônes',
      help: 'La couleur des icônes de la barre de commandes.',
    ),
    'colors.backgroundError': (
      name: 'Fond de l’erreur',
      help:
          'La couleur derrière le message quand la vidéo ne peut pas être lue.',
    ),
    'colors.textError': (
      name: 'Texte de l’erreur',
      help: 'La couleur du message quand la vidéo ne peut pas être lue.',
    ),
    'colors.textDefault': (
      name: 'Texte',
      help: 'La couleur des temps et des autres textes sur la vidéo.',
    ),
    'colors.menuBackground': (
      name: 'Fond des menus',
      help: 'La couleur derrière les menus de qualité et de vitesse.',
    ),
    'colors.menuText': (
      name: 'Texte des menus',
      help: 'La couleur des choix dans les menus de qualité et de vitesse.',
    ),
    'colors.menuTextSelected': (
      name: 'Choix du menu',
      help:
          'La couleur du choix actuel dans les menus de qualité et de vitesse.',
    ),
    'colors.menuIconSelected': (
      name: 'Coche du menu',
      help: 'La couleur de la coche à côté du choix actuel dans les menus.',
    ),
    'colors.volumeOverlayBackground': (
      name: 'Fond du volume',
      help: 'La couleur derrière le curseur du volume.',
    ),
    'colors.volumeColorActiveSlider': (
      name: 'Niveau du volume',
      help: 'La couleur du curseur du volume quand il y a du son.',
    ),
    'colors.volumeColorInactiveSlider': (
      name: 'Volume coupé',
      help: 'La couleur du curseur du volume quand le son est coupé.',
    ),
    'shapes.borderRadius': (
      name: 'Coins du lecteur',
      help: 'L’arrondi des coins du lecteur.',
    ),
    'shapes.menuBorderRadius': (
      name: 'Coins des menus',
      help:
          'L’arrondi des coins des menus de qualité, de vitesse et du volume.',
    ),
    'backdrop.backgroundColor': (
      name: 'Halo derrière',
      help: 'La couleur du halo flou autour du lecteur ; non défini, pas de halo.',
    ),
    'backdrop.alpha': (
      name: 'Intensité du halo',
      help: 'L’opacité du halo autour du lecteur, de 0 à 255.',
    ),
  };
}
