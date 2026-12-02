import 'package:example/parameters.dart';
import 'package:example/strings/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final MapEntry(key: code, value: strings) in Strings.all.entries) {
    test('every parameter has a name and a short help in $code', () {
      for (final p in parameters) {
        final text = strings.parameterTexts[p.key];

        expect(text, isNotNull, reason: p.key);
        expect(text!.name, isNotEmpty, reason: p.key);
        expect(text.help, isNotEmpty, reason: p.key);
        expect(text.help.length, lessThanOrEqualTo(90), reason: p.key);
      }
      expect(strings.colorNames, hasLength(palette.length));
    });
  }
}
