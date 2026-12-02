import 'package:example/choices.dart';
import 'package:example/sources.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty choices give the first source with no other parameter', () {
    final configuration = const Choices().toConfiguration();

    expect(configuration.videoSourceConfiguration, sourceSamples.first.build());
  });

  test('the source choice picks that source', () {
    final choices = const Choices().withValue('source', sourceSamples[3].id);

    expect(
      choices.toConfiguration().videoSourceConfiguration,
      sourceSamples[3].build(),
    );
  });

  test('differencesFrom counts the keys that differ', () {
    const applied = Choices();
    final pending = applied.withValue('source', sourceSamples[3].id);

    expect(pending.differencesFrom(applied), 1);
    expect(pending.withValue('source', null).differencesFrom(applied), 0);
  });

  group('JSON', () {
    final saved = const Choices().withValue('source', sourceSamples[3].id);

    test('choices survive the round trip', () {
      expect(Choices.fromJson(saved.toJson()), saved);
    });

    test('null, broken JSON or not an object give the defaults', () {
      expect(Choices.fromJson(null), const Choices());
      expect(Choices.fromJson('{'), const Choices());
      expect(Choices.fromJson('[]'), const Choices());
    });

    test('an invalid source falls back to the default', () {
      expect(Choices.fromJson('{"source":"nope"}'), const Choices());
      expect(Choices.fromJson('{"source":3}'), const Choices());
    });

    test('an unknown key is ignored', () {
      final json = '{"source":"${sourceSamples[3].id}","x":1}';

      expect(Choices.fromJson(json), saved);
    });
  });

  test('the 12 sources have distinct ids', () {
    expect(sourceSamples.map((s) => s.id).toSet(), hasLength(12));
  });
}
