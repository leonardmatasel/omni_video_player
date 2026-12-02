import 'package:example/choices.dart';
import 'package:example/parameters.dart';
import 'package:example/sources.dart';
import 'package:flutter/services.dart';
import 'package:omni_video_player/omni_video_player.dart';

const _pageWidth = 80;
const _textsNote =
    "// Player texts are the package's English defaults: translate them with "
    'VideoPlayerLabelTheme and VideoPlayerAccessibilityTheme.';

/// [head], its [items] and [close]: on one line when it fits, else one item
/// per line with a trailing comma, as `dart format` does.
class _Group {
  const _Group(this.head, this.items, [this.close = ')']);

  final String head;

  /// Each a `String` or a [_Group].
  final List<Object> items;
  final String close;

  _Group named(String name) => _Group('$name: $head', items, close);
}

Object _arg(String name, Object value) =>
    value is _Group ? value.named(name) : '$name: $value';

String _flat(Object node) => switch (node) {
  final _Group g => '${g.head}${g.items.map(_flat).join(', ')}${g.close}',
  _ => node as String,
};

void _write(StringBuffer out, Object node, int indent, String end) {
  final flat = _flat(node);
  final pad = ' ' * indent;
  if (node is! _Group || indent + flat.length + end.length <= _pageWidth) {
    out.writeln('$pad$flat$end');
    return;
  }
  out.writeln('$pad${node.head}');
  for (final item in node.items) {
    _write(out, item, indent + 2, ',');
  }
  out.writeln('$pad${node.close}$end');
}

/// The [applied] choices as a Dart file that compiles as it is: see
/// [Choices.forCode].
String dartCode(Choices applied) {
  final choices = applied.forCode();
  final chosen = [
    for (final parameter in parameters)
      if (choices[parameter.key] case final value?) (parameter, value),
  ];
  final kind = choices.source.kind;
  final orientations = chosen.any(
    (c) => c.$2 is List && (c.$2 as List).any((e) => e is DeviceOrientation),
  );
  List<Object> args(bool Function(Parameter) where) => [
    for (final (parameter, value) in chosen)
      if (where(parameter))
        _arg(
          parameter.key.split('.').last,
          value is List
              ? _Group('[', [
                  for (final Object element in value) parameter.dart(element),
                ], ']')
              : parameter.dart(value),
        ),
  ];

  bool inPrefix(Parameter p, String prefix) => p.key.startsWith('$prefix.');
  final sourceArgs = args(
    (p) =>
        p.group == ParameterGroup.video &&
        !p.key.contains('.') &&
        p.key != 'thumbnailFit' &&
        p.key != 'enableBackgroundOverlayClip',
  );
  final uiArgs = args(
    (p) =>
        p.group == ParameterGroup.controls || p.group == ParameterGroup.screen,
  );
  final themeArgs = [
    for (final (prefix, type) in [
      ('colors', 'VideoPlayerColorScheme'),
      ('shapes', 'VideoPlayerShapeTheme'),
      ('backdrop', 'VideoPlayerBackdropTheme'),
    ])
      if (args((p) => inPrefix(p, prefix)) case final items
          when items.isNotEmpty)
        _Group('$type(', items).named(prefix),
  ];
  final widgetArgs = args((p) => p.key == 'thumbnailFit');
  final clipArgs = args((p) => p.key == 'enableBackgroundOverlayClip');

  final file = kind == SourceKind.file;
  final source = _source(
    choices,
    choices.toCodeConfiguration().videoSourceConfiguration,
  );
  final player = _Group('return OmniVideoPlayer(', [
    _Group('configuration: VideoPlayerConfiguration(', [
      _arg(
        'videoSourceConfiguration',
        sourceArgs.isEmpty ? 'source' : _Group('source.copyWith(', sourceArgs),
      ),
      if (uiArgs.isNotEmpty)
        _Group(
          'const PlayerUIVisibilityOptions(',
          uiArgs,
        ).named('playerUIVisibilityOptions'),
      if (themeArgs.isNotEmpty)
        _Group(
          'const OmniVideoPlayerThemeData(',
          themeArgs,
        ).named('playerTheme'),
      if (widgetArgs.isNotEmpty)
        _Group(
          'const CustomPlayerWidgets(',
          widgetArgs,
        ).named('customPlayerWidgets'),
      ...clipArgs,
    ]),
    'callbacks: const VideoPlayerCallbacks()',
  ]);

  final out = StringBuffer()
    ..writeln(_textsNote)
    ..writeln();
  if (file) out.writeln("import 'dart:io';\n");
  if (orientations) out.writeln("import 'package:flutter/services.dart';");
  out
    ..writeln("import 'package:flutter/widgets.dart';")
    ..writeln("import 'package:omni_video_player/omni_video_player.dart';")
    ..writeln()
    ..writeln('Widget videoPlayer() {');
  _write(out, _Group('final source = ${source.head}', source.items), 2, ';');
  _write(out, player, 2, ';');
  out.writeln('}');
  return out.toString();
}

/// The catalog entry's factory; [applied] gives its WebView flags.
_Group _source(Choices choices, VideoSourceConfiguration applied) {
  final sample = choices.source.build();
  _Group uri(Uri? url) => _Group('Uri.parse(', ["'$url'"]).named('videoUrl');
  const webDefaults = YoutubeWebViewConfiguration();
  final webView = applied.youtubeWebView;
  final webViewArgs = [
    if (webView.forceWebViewOnly != webDefaults.forceWebViewOnly)
      'forceWebViewOnly: ${webView.forceWebViewOnly}',
    if (webView.enableFallback != webDefaults.enableFallback)
      'enableFallback: ${webView.enableFallback}',
    if (webView.useNativeControls != webDefaults.useNativeControls)
      'useNativeControls: ${webView.useNativeControls}',
  ];
  final (factory, args) = switch (sample.videoSourceType) {
    VideoSourceType.youtube => (
      'youtube',
      [
        uri(sample.videoUrl),
        if (webViewArgs.isNotEmpty)
          _Group(
            'const YoutubeWebViewConfiguration(',
            webViewArgs,
          ).named('webView'),
      ],
    ),
    VideoSourceType.vimeo => ('vimeo', ["videoId: '${sample.videoId}'"]),
    VideoSourceType.network => ('network', [uri(sample.videoUrl)]),
    VideoSourceType.asset => (
      'asset',
      ["videoDataSource: '${sample.videoDataSource}'"],
    ),
    VideoSourceType.file => (
      'file',
      [
        _Group('File(', ["'${sample.videoFile!.path}'"]).named('videoFile'),
      ],
    ),
  };
  return _Group('VideoSourceConfiguration.$factory(', args);
}
