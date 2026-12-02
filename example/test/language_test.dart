import 'package:example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('the system language counts when the app has it', () {
    expect(resolveLanguage(system: const Locale('it', 'IT')), 'it');
    expect(resolveLanguage(system: const Locale('de', 'DE')), 'en');
    expect(resolveLanguage(system: const Locale('ar', 'EG')), 'ar');
    expect(resolveLanguage(system: const Locale('hi', 'IN')), 'hi');
    expect(resolveLanguage(system: const Locale('fr', 'FR')), 'fr');
  });

  test('the saved language wins over the system', () {
    expect(resolveLanguage(saved: 'it', system: const Locale('en')), 'it');
  });

  test('an unknown saved language falls back to the system', () {
    expect(resolveLanguage(saved: 'xx', system: const Locale('it')), 'it');
  });
}
