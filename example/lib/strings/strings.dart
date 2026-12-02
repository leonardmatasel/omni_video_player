import 'package:example/parameters.dart';
import 'package:example/strings/strings_ar.dart';
import 'package:example/strings/strings_en.dart';
import 'package:example/strings/strings_fr.dart';
import 'package:example/strings/strings_hi.dart';
import 'package:example/strings/strings_it.dart';
import 'package:omni_video_player/omni_video_player.dart';

/// A parameter's name and what it does, in one sentence.
typedef ParameterText = ({String name, String help});

/// The configurator's texts; one subclass per language.
abstract class Strings {
  const Strings();

  /// The app's languages by code, in the language menu's order.
  static const all = <String, Strings>{
    'en': StringsEn(),
    'it': StringsIt(),
    'fr': StringsFr(),
    'ar': StringsAr(),
    'hi': StringsHi(),
  };

  static Strings of(String code) => all[code]!;

  /// The language's name in itself, for the language menu.
  String get languageName;

  /// The player's texts, passed through its configuration and theme.
  String get liveLabel;
  VideoPlayerLabelTheme get playerLabels;
  VideoPlayerAccessibilityTheme get playerAccessibility;

  String get title;
  String get source;

  /// Beside the phone file entry, off on the web.
  String get fileOnWeb;

  /// When the chosen phone file is not a video.
  String get notAVideo;
  String pendingChanges(int count);
  String get discard;
  String get apply;

  String get dartCode;
  String get copy;

  /// The message after «Copy».
  String get codeCopied;
  String get playlist;
  String get overlay;
  String get openOverlay;

  /// The playlist's custom track labels, on the player's buttons.
  String get previousSong;
  String get nextSong;
  String groupName(ParameterGroup group);
  String changedCount(int count);
  String defaultIs(String value);
  String get yes;
  String get no;
  String seconds(int count);

  /// The option that leaves a parameter to the package.
  String get packageDefault;

  /// The default of a parameter the package leaves unset.
  String get notSet;

  /// Why a parameter is off for the chosen source or this platform.
  String unavailable(Unavailable reason);

  /// Under the preferred qualities when one is not available.
  String get notAmongAvailable;

  /// Under the starting speed when it is not available.
  String get notAmongAvailableSpeeds;

  /// The name of the language menu, for screen readers.
  String get language;

  /// Beside a parameter changed and not applied yet.
  String get pendingTag;

  /// The names of the `palette` colors, in its order.
  List<String> get colorNames;
  Map<String, ParameterText> get parameterTexts;
}
