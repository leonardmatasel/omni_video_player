import 'package:example/choices.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The applied choices and the app language, kept across restarts.
class ChoicesStore {
  ChoicesStore([SharedPreferencesAsync? prefs])
    : _prefs = prefs ?? SharedPreferencesAsync();

  static const _choicesKey = 'choices';
  static const _languageKey = 'language';
  // Every read names its keys: the file can hold keys of other plugins.
  static const _keys = {_choicesKey, _languageKey};

  final SharedPreferencesAsync _prefs;

  Future<Choices> loadChoices() async =>
      Choices.fromJson(await _read(_choicesKey));

  Future<void> saveChoices(Choices choices) =>
      _prefs.setString(_choicesKey, choices.toJson());

  Future<String?> loadLanguage() => _read(_languageKey);

  Future<void> saveLanguage(String code) =>
      _prefs.setString(_languageKey, code);

  Future<String?> _read(String key) async {
    final value = (await _prefs.getAll(allowList: _keys))[key];
    return value is String ? value : null;
  }
}
