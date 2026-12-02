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
}
