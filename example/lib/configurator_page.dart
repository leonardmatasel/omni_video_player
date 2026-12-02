import 'dart:async';

import 'package:example/choices.dart';
import 'package:example/choices_store.dart';
import 'package:example/sources.dart';
import 'package:example/strings/strings_en.dart';
import 'package:example/tabs/overlay_video.dart';
import 'package:example/tabs/playlist.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';

typedef PlayerBuilder = Widget Function({
  required Key key,
  required VideoPlayerConfiguration configuration,
});

Widget defaultPlayer({
  required Key key,
  required VideoPlayerConfiguration configuration,
}) => OmniVideoPlayer(
  key: key,
  configuration: configuration,
  callbacks: const VideoPlayerCallbacks(),
);

/// The player on top and its parameters below; changes wait for «Apply».
class ConfiguratorPage extends StatefulWidget {
  const ConfiguratorPage({
    super.key,
    required this.store,
    this.playerBuilder = defaultPlayer,
    this.initialChoices = const Choices(),
  });

  final ChoicesStore store;
  final PlayerBuilder playerBuilder;
  final Choices initialChoices;

  @override
  State<ConfiguratorPage> createState() => _ConfiguratorPageState();
}

class _ConfiguratorPageState extends State<ConfiguratorPage> {
  static const _strings = StringsEn();

  late Choices _applied = widget.initialChoices;
  late Choices _pending = _applied;
  late VideoPlayerConfiguration _configuration = _applied.toConfiguration();
  // A new key per «Apply»: the player re-initializes from scratch.
  int _generation = 0;

  void _apply() {
    setState(() {
      _applied = _pending;
      _configuration = _applied.toConfiguration();
      _generation++;
    });
    unawaited(widget.store.saveChoices(_applied));
  }

  void _openPage(String title, Widget body) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: body,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final pendingCount = _pending.differencesFrom(_applied);
    return Scaffold(
      appBar: AppBar(
        title: Text(_strings.title),
        actions: [
          TextButton(
            onPressed: () => _openPage(_strings.playlist, const Playlist()),
            child: Text(_strings.playlist),
          ),
          TextButton(
            onPressed: () => _openPage(_strings.overlay, const OverlayVideo()),
            child: Text(_strings.overlay),
          ),
        ],
      ),
      body: Column(
        children: [
          widget.playerBuilder(
            key: ValueKey(_generation),
            configuration: _configuration,
          ),
          if (pendingCount > 0)
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(_strings.pendingChanges(pendingCount)),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _pending = _applied),
                      child: Text(_strings.discard),
                    ),
                    FilledButton(
                      onPressed: _apply,
                      child: Text(_strings.apply),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _pending.source.id,
                  decoration: InputDecoration(labelText: _strings.source),
                  items: [
                    for (final sample in sourceSamples)
                      DropdownMenuItem(
                        value: sample.id,
                        child: Text(sample.label),
                      ),
                  ],
                  onChanged: (id) => setState(
                    () => _pending = _pending.withValue('source', id),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
