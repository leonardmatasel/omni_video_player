import 'package:example/choices_store.dart';
import 'package:example/configurator_page.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = ChoicesStore();
  final choices = await store.loadChoices();
  runApp(
    MaterialApp(
      home: ConfiguratorPage(store: store, initialChoices: choices),
    ),
  );
}
