import 'dart:async';

import 'package:example/choices.dart';
import 'package:example/choices_store.dart';
import 'package:example/configurator_page.dart';
import 'package:example/strings/strings.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = ChoicesStore();
  final choices = await store.loadChoices();
  final language = resolveLanguage(
    saved: await store.loadLanguage(),
    system: WidgetsBinding.instance.platformDispatcher.locale,
  );
  runApp(
    ConfiguratorApp(store: store, initialChoices: choices, language: language),
  );
}

/// The first of [saved] and [system] the app has, English otherwise.
String resolveLanguage({String? saved, required Locale system}) => [
  ?saved,
  system.languageCode,
].firstWhere(Strings.all.containsKey, orElse: () => 'en');

/// The language sits above the page: [MaterialApp] turns it into the locale.
class ConfiguratorApp extends StatefulWidget {
  const ConfiguratorApp({
    super.key,
    required this.store,
    required this.language,
    this.initialChoices = const Choices(),
    this.playerBuilder = defaultPlayer,
  });

  final ChoicesStore store;

  /// The language code at start, one of [Strings.all].
  final String language;
  final Choices initialChoices;
  final PlayerBuilder playerBuilder;

  @override
  State<ConfiguratorApp> createState() => _ConfiguratorAppState();
}

class _ConfiguratorAppState extends State<ConfiguratorApp> {
  late String _language = widget.language;

  void _changeLanguage(String code) {
    setState(() => _language = code);
    unawaited(widget.store.saveLanguage(code));
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF00BCD4),
        brightness: Brightness.dark,
      ),
    ),
    locale: Locale(_language),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: [for (final code in Strings.all.keys) Locale(code)],
    home: ConfiguratorPage(
      store: widget.store,
      initialChoices: widget.initialChoices,
      playerBuilder: widget.playerBuilder,
      onLanguageChanged: _changeLanguage,
    ),
  );
}
