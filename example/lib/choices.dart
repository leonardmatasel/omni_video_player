import 'dart:convert';

import 'package:example/sources.dart';
import 'package:omni_video_player/omni_video_player.dart';

/// The configurator's choices, key → value; a missing key is the default.
class Choices {
  const Choices([this._values = const {}]);

  /// Never throws: an unreadable value takes its default.
  static Choices fromJson(String? json) {
    final Object? decoded;
    try {
      decoded = json == null ? null : jsonDecode(json);
    } on FormatException {
      return const Choices();
    }
    if (decoded is! Map<String, Object?>) return const Choices();
    return Choices({
      for (final MapEntry(:key, :value) in decoded.entries)
        if (_decode(key, value) case final valid?) key: valid,
    });
  }

  /// The valid value for [key], or `null` when the key or the value is unknown.
  static Object? _decode(String key, Object? value) => switch (key) {
    'source' when sourceSamples.any((sample) => sample.id == value) => value,
    _ => null,
  };

  final Map<String, Object> _values;

  Object? operator [](String key) => _values[key];

  String toJson() => jsonEncode(_values);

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

  @override
  bool operator ==(Object other) =>
      other is Choices && differencesFrom(other) == 0;

  @override
  int get hashCode => Object.hashAllUnordered(
    _values.entries.map((entry) => Object.hash(entry.key, entry.value)),
  );

  SourceSample get source => sourceSamples.firstWhere(
    (sample) => sample.id == _values['source'],
    orElse: () => sourceSamples.first,
  );

  VideoPlayerConfiguration toConfiguration() =>
      VideoPlayerConfiguration(videoSourceConfiguration: source.build());
}
