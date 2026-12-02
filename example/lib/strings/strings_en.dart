import 'package:example/strings/strings.dart';

class StringsEn extends Strings {
  const StringsEn();

  @override
  String get title => 'Configurator';
  @override
  String get source => 'Source';
  @override
  String pendingChanges(int count) => count == 1
      ? '1 change to apply: the video restarts'
      : '$count changes to apply: the video restarts';
  @override
  String get discard => 'Discard';
  @override
  String get apply => 'Apply';
  @override
  String get playlist => 'Playlist';
  @override
  String get overlay => 'Overlay';
}
