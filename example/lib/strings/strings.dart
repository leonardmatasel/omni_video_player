import 'package:example/parameters.dart';

/// A parameter's name and what it does, in one sentence.
typedef ParameterText = ({String name, String help});

/// The configurator's texts; one subclass per language.
abstract class Strings {
  const Strings();

  String get title;
  String get source;
  String pendingChanges(int count);
  String get discard;
  String get apply;
  String get playlist;
  String get overlay;
  String groupName(ParameterGroup group);
  String changedCount(int count);
  String defaultIs(String value);
  String get yes;
  String get no;
  Map<String, ParameterText> get parameterTexts;
}
