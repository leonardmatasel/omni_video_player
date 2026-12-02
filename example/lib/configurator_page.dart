import 'dart:async';

import 'package:example/choices.dart';
import 'package:example/choices_store.dart';
import 'package:example/parameters.dart';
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

  void _choose(String key, Object? value) =>
      setState(() => _pending = _pending.withValue(key, value));

  ExpansionPanelRadio _groupPanel(BuildContext context, ParameterGroup group) {
    final members = parameters.where((p) => p.group == group);
    final changed = members.where((p) => _pending[p.key] != null).length;
    return ExpansionPanelRadio(
      value: group,
      canTapOnHeader: true,
      headerBuilder: (context, isExpanded) => ListTile(
        title: Text(_strings.groupName(group)),
        trailing: !isExpanded && changed > 0
            ? Text(_strings.changedCount(changed))
            : null,
      ),
      body: Column(
        children: [
          for (final parameter in members)
            switch (parameter) {
              BoolParameter() => _switchRow(context, parameter),
            },
        ],
      ),
    );
  }

  Widget _switchRow(BuildContext context, BoolParameter parameter) {
    final text = _strings.parameterTexts[parameter.key]!;
    final chosen = _pending[parameter.key] as bool?;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          value: chosen ?? parameter.defaultValue,
          onChanged: (value) => _choose(parameter.key, value),
          title: Row(
            children: [
              if (chosen != null) ...[
                // The «Default» button below says it to screen readers.
                Icon(Icons.circle, size: 8, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
              ],
              Flexible(child: Text(text.name)),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text.help),
              Text(
                parameter.key,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
        if (chosen != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: TextButton.icon(
              onPressed: () => _choose(parameter.key, null),
              icon: const Icon(Icons.undo),
              label: Text(
                _strings.defaultIs(
                  parameter.defaultValue ? _strings.yes : _strings.no,
                ),
              ),
            ),
          ),
      ],
    );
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
                  onChanged: (id) => _choose('source', id),
                ),
                const SizedBox(height: 16),
                ExpansionPanelList.radio(
                  children: [
                    for (final group in ParameterGroup.values)
                      _groupPanel(context, group),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
