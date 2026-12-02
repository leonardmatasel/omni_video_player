import 'package:example/sources.dart';
import 'package:omni_video_player/omni_video_player.dart';

/// The configurator's choices, key → value; a missing key is the default.
class Choices {
  const Choices([this._values = const {}]);

  final Map<String, Object> _values;

  Object? operator [](String key) => _values[key];

  /// With `null` the key goes back to its default.
  Choices withValue(String key, Object? value) {
    final values = {..._values}..remove(key);
    if (value != null) values[key] = value;
    return Choices(values);
  }

  int differencesFrom(Choices other) => {
    ..._values.keys,
    ...other._values.keys,
  }.where((key) => _values[key] != other._values[key]).length;

  SourceSample get source => sourceSamples.firstWhere(
    (sample) => sample.id == _values['source'],
    orElse: () => sourceSamples.first,
  );

  VideoPlayerConfiguration toConfiguration() =>
      VideoPlayerConfiguration(videoSourceConfiguration: source.build());
}
