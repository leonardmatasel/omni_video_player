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

  test('the 12 sources have distinct ids', () {
    expect(sourceSamples.map((s) => s.id).toSet(), hasLength(12));
  });
}
