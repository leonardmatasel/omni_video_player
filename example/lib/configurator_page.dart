import 'dart:async';
import 'dart:io';

import 'package:example/choices.dart';
import 'package:example/choices_store.dart';
import 'package:example/dart_code.dart';
import 'package:example/parameters.dart';
import 'package:example/sources.dart';
import 'package:example/strings/strings.dart';
import 'package:example/pages/overlay_video.dart';
import 'package:example/pages/playlist.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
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

const _videoExtensions = {'mp4', 'mov', 'm4v', 'webm', 'mkv'};

/// The player on top and its parameters below: a video plays at once,
/// the settings wait for «Apply».
class ConfiguratorPage extends StatefulWidget {
  const ConfiguratorPage({
    super.key,
    required this.store,
    this.playerBuilder = defaultPlayer,
    this.initialChoices = const Choices(),
    this.platform,
    this.onLanguageChanged,
  });

  final ChoicesStore store;
  final PlayerBuilder playerBuilder;
  final Choices initialChoices;

  /// The language is the app's locale; without this the menu is off.
  final ValueChanged<String>? onLanguageChanged;

  /// The platform the rules read; `null` is the one the app runs on.
  final AppPlatform? platform;

  @override
  State<ConfiguratorPage> createState() => _ConfiguratorPageState();
}

class _ConfiguratorPageState extends State<ConfiguratorPage> {
  late final AppPlatform _platform = widget.platform ?? currentPlatform();
  late Choices _applied = widget.initialChoices;
  late Choices _pending = _applied;
  late VideoPlayerConfiguration _configuration;
  // A new key per «Apply» or language: the player re-initializes from scratch.
  int _generation = 0;
  // A new key puts the source menu back on the pending source.
  int _sourceMenu = 0;
  String? _language;

  Strings get _strings => Strings.of(_language!);

  // The pending changes stay: only the player's texts change.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language == _language) return;
    _language = language;
    _configuration = _toConfiguration(_applied);
    _generation++;
  }

  VideoPlayerConfiguration _toConfiguration(Choices choices) =>
      choices.toConfiguration(strings: _strings, platform: _platform);

  void _apply(Choices choices) {
    setState(() {
      _applied = _pending = choices;
      _configuration = _toConfiguration(choices);
      _generation++;
    });
    unawaited(widget.store.saveChoices(choices));
  }

  /// The pending settings stay pending.
  void _chooseSource(Object source) {
    setState(() {
      _applied = _applied.withValue('source', source);
      _pending = _pending.withValue('source', source);
      _configuration = _toConfiguration(_applied);
      _generation++;
    });
    unawaited(widget.store.saveChoices(_applied));
  }

  /// The applied choices as code; «Copy» closes the sheet and confirms.
  void _showDartCode() {
    final code = dartCode(_applied);
    final theme = Theme.of(context);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: FilledButton(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await Clipboard.setData(ClipboardData(text: code));
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(_strings.codeCopied)),
                    );
                  },
                  child: Text(_strings.copy),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: SelectableText(
                    code,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _choose(String key, Object? value) =>
      setState(() => _pending = _pending.withValue(key, value));

  /// A video plays at once; anything else leaves the source as it was.
  Future<void> _pickFile() async {
    final picked = await FilePicker.pickFile();
    if (!mounted) return;

    setState(() => _sourceMenu++);
    final path = picked?.path;
    if (path == null) return;

    // The picker does not filter by type: on iOS, .webm has no video UTI.
    if (!_videoExtensions.contains(picked!.extension?.toLowerCase())) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_strings.notAVideo)));
      return;
    }

    _chooseSource(File(path));
  }

  ExpansionPanelRadio _groupPanel(BuildContext context, ParameterGroup group) {
    final members = parameters.where((p) => p.group == group);
    final changed = members.where((p) => _pending[p.key] != null).length;
    return ExpansionPanelRadio(
      value: group,
      canTapOnHeader: true,
      headerBuilder: (context, isExpanded) => ListTile(
        leading: Icon(switch (group) {
          ParameterGroup.video => Icons.play_circle,
          ParameterGroup.controls => Icons.tune,
          ParameterGroup.screen => Icons.aspect_ratio,
          ParameterGroup.colors => Icons.palette,
        }),
        title: Text(_strings.groupName(group)),
        trailing: !isExpanded && changed > 0
            ? Text(_strings.changedCount(changed))
            : null,
      ),
      body: Column(
        children: [for (final parameter in members) _row(context, parameter)],
      ),
    );
  }

  /// Name, help and key; the control beside (switch) or below; «Default: X».
  /// Off, with the reason, where it does nothing.
  Widget _row(BuildContext context, Parameter parameter) {
    final text = _strings.parameterTexts[parameter.key]!;
    final chosen = _pending[parameter.key];
    final theme = Theme.of(context);
    final off = parameter.unavailableFor(_pending.source.kind, _platform);
    final ValueChanged<Object?>? choose = off == null
        ? (value) => _choose(parameter.key, value)
        : null;
    final rejected = _pending.rejected(_platform).contains(parameter.key);
    final warning = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.error,
    );
    final title = Row(
      children: [
        if (chosen != null) ...[
          // The «Default» button below says it to screen readers.
          Icon(Icons.circle, size: 8, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
        ],
        Flexible(child: Text(text.name)),
        if (_pending.differsAt(parameter.key, _applied)) ...[
          const SizedBox(width: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
              child: Text(
                _strings.pendingTag,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ],
      ],
    );
    final subtitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text.help, style: const TextStyle(fontStyle: FontStyle.italic)),
        const SizedBox(height: 4),
        // Inline code: monospace on its own background.
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              parameter.key,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
        if (off != null) Text(_strings.unavailable(off)),
        if (rejected)
          Text(
            parameter.key == 'initialPlaybackSpeed'
                ? _strings.notAmongAvailableSpeeds
                : _strings.notAmongAvailable,
            style: warning,
          ),
      ],
    );
    final control = _control(parameter, chosen, choose);
    return Column(
      key: ValueKey(parameter.key),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (control == null)
          SwitchListTile(
            value: (chosen ?? _pending.defaultOf(parameter.key))! as bool,
            onChanged: choose,
            title: title,
            subtitle: subtitle,
          )
        else ...[
          ListTile(enabled: off == null, title: title, subtitle: subtitle),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            // Every kind of control is read with the parameter's name.
            child: Semantics(container: true, label: text.name, child: control),
          ),
        ],
        if (chosen != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: TextButton.icon(
                onPressed: choose == null ? null : () => choose(null),
                icon: const Icon(Icons.undo),
                label: Text(
                  _strings.defaultIs(_label(_pending.defaultOf(parameter.key))),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// The control under the row; `null` for a switch, which sits beside it.
  /// Without [choose] the control is off.
  Widget? _control(
    Parameter parameter,
    Object? chosen,
    ValueChanged<Object?>? choose,
  ) {
    // `null` while off: the control shows disabled, to screen readers too.
    ValueChanged<T>? on<T>(Object? Function(T) value) =>
        choose == null ? null : (input) => choose(value(input));
    // Takes the key out: offered where the package default is null.
    Widget unset() => ChoiceChip(
      label: Text(_strings.packageDefault),
      selected: chosen == null,
      onSelected: on((bool _) => null),
    );
    return switch (parameter) {
      BoolParameter() => null,
      DoubleParameter() => Row(
        children: [
          if (parameter.defaultValue == null) unset(),
          Expanded(
            child: _slider(
              value: chosen as double? ?? parameter.unsetValue,
              shown: _label(chosen ?? parameter.unsetValue),
              min: parameter.min,
              max: parameter.max,
              divisions: parameter.divisions,
              onChanged: on(parameter.snap),
            ),
          ),
        ],
      ),
      DurationParameter() => _slider(
        value: (chosen as Duration? ?? parameter.defaultValue).inSeconds
            .toDouble(),
        shown: _label(chosen ?? parameter.defaultValue),
        min: parameter.minSeconds.toDouble(),
        max: parameter.maxSeconds.toDouble(),
        divisions: parameter.maxSeconds - parameter.minSeconds,
        onChanged: on((double value) => Duration(seconds: value.round())),
      ),
      IntParameter() => _slider(
        value: (chosen as int? ?? parameter.defaultValue).toDouble(),
        shown: _label(chosen ?? parameter.defaultValue),
        min: parameter.min.toDouble(),
        max: parameter.max.toDouble(),
        divisions: parameter.max - parameter.min,
        onChanged: on((double value) => value.round()),
      ),
      RatioParameter() => SegmentedButton<double?>(
        segments: [
          ButtonSegment(value: null, label: Text(_strings.packageDefault)),
          for (final MapEntry(:key, :value) in RatioParameter.ratios.entries)
            ButtonSegment(value: value, label: Text(key)),
        ],
        selected: {chosen as double?},
        showSelectedIcon: false,
        onSelectionChanged: on((Set<double?> selected) => selected.single),
      ),
      OptionParameter() => _menu(
        parameter,
        chosen ?? parameter.defaultValue,
        choose,
      ),
      ListParameter() => _chips(
        parameter,
        chosen as List<Object>?,
        unset,
        choose,
      ),
      ColorParameter() => _dots(parameter, chosen as Color?, choose),
    };
  }

  /// The [options] the parameter at [within] leaves, all without it.
  List<Object> _offered(List<Object> options, String? within) {
    if (within == null) return options;
    final limit =
        (_pending[within] ?? parameterOf(within)!.defaultValue) as List?;
    return limit == null ? options : options.where(limit.contains).toList();
  }

  /// A dot per palette color; «Default» is on while the value is not a dot.
  Widget _dots(
    ColorParameter parameter,
    Color? chosen,
    ValueChanged<Color?>? choose,
  ) {
    final current = (chosen ?? parameter.defaultValue)?.toARGB32();
    final outline = Theme.of(context).colorScheme.outline;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ChoiceChip(
          label: Text(_strings.packageDefault),
          selected: palette.every((c) => c.toARGB32() != current),
          onSelected: choose == null ? null : (_) => choose(null),
        ),
        for (final (i, color) in palette.indexed)
          // One node: the color's name, button and selected together.
          MergeSemantics(
            child: Semantics(
              selected: color.toARGB32() == current,
              child: IconButton(
                tooltip: _strings.colorNames[i],
                onPressed: choose == null ? null : () => choose(color),
                icon: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: outline,
                      width: color.toARGB32() == current ? 4 : 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _slider({
    required double value,
    required String shown,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double>? onChanged,
  }) => Row(
    children: [
      Expanded(
        child: Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          label: shown,
          onChanged: onChanged,
        ),
      ),
      Text(shown),
    ],
  );

  Widget _menu(
    OptionParameter parameter,
    Object? current,
    ValueChanged<Object?>? choose,
  ) {
    final offered = _offered(parameter.options, parameter.within);
    return DropdownButton<Object>(
      value: offered.contains(current) ? current : null,
      // With the value unset the button shows this, and the item resets it.
      hint: parameter.defaultValue == null
          ? Text(_strings.packageDefault)
          : null,
      items: [
        if (parameter.defaultValue == null)
          DropdownMenuItem(child: Text(_strings.packageDefault)),
        for (final option in offered)
          DropdownMenuItem(value: option, child: Text(_label(option))),
      ],
      onChanged: choose,
    );
  }

  /// Values out of the offered ones are dropped by the next tap.
  Widget _chips(
    ListParameter parameter,
    List<Object>? chosen,
    Widget Function() unset,
    ValueChanged<List<Object>>? choose,
  ) {
    final offered = _offered(parameter.options, parameter.within);
    final current = (chosen ?? parameter.defaultValue ?? const [])
        .where(offered.contains)
        .toList();
    return Wrap(
      spacing: 8,
      children: [
        if (parameter.defaultValue == null) unset(),
        for (final option in offered)
          FilterChip(
            label: Text(_label(option)),
            selected: current.contains(option),
            // The last one stays on: an empty list is not a choice.
            onSelected:
                choose == null ||
                    current.length == 1 && current.contains(option)
                ? null
                : (_) => choose(parameter.toggle(current, option)),
          ),
      ],
    );
  }

  String _label(Object? value) => switch (value) {
    null => _strings.notSet,
    bool() => value ? _strings.yes : _strings.no,
    Duration() => _strings.seconds(value.inSeconds),
    double() when value == value.truncateToDouble() => '${value.toInt()}',
    OmniVideoQuality() => value.qualityString,
    Color() => _colorName(value),
    Enum() => value.name,
    List() => value.map(_label).join(', '),
    _ => '$value',
  };

  // A default off the palette has no name: its hex code.
  String _colorName(Color color) {
    final argb = color.toARGB32();
    final i = palette.indexWhere((c) => c.toARGB32() == argb);
    return i >= 0 ? _strings.colorNames[i] : '#${argbHex(color)}';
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
    final web = _platform == AppPlatform.web;
    return Scaffold(
      appBar: AppBar(
        title: Text(_strings.title),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.translate),
            tooltip: _strings.language,
            enabled: widget.onLanguageChanged != null,
            onSelected: widget.onLanguageChanged,
            itemBuilder: (_) => [
              for (final MapEntry(:key, :value) in Strings.all.entries)
                CheckedPopupMenuItem(
                  value: key,
                  checked: key == _language,
                  child: Text(value.languageName),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.code),
            tooltip: _strings.dartCode,
            onPressed: _showDartCode,
          ),
          PopupMenuButton<VoidCallback>(
            icon: const Icon(Icons.more_vert),
            onSelected: (open) => open(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: () => _openPage(_strings.playlist, const Playlist()),
                child: Text(_strings.playlist),
              ),
              PopupMenuItem(
                value: () => _openPage(_strings.overlay, const OverlayVideo()),
                child: Text(_strings.overlay),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: MediaQuery.sizeOf(context).height * 0.4,
            child: widget.playerBuilder(
              key: ValueKey(_generation),
              configuration: _configuration,
            ),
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
                      // The package would throw on these qualities.
                      onPressed: _pending.rejected(_platform).isNotEmpty
                          ? null
                          : () => _apply(_pending),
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
                  key: ValueKey(_sourceMenu),
                  initialValue: _pending.source.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _strings.source,
                    helperText: web ? _strings.fileOnWeb : null,
                  ),
                  items: [
                    for (final sample in sourceSamples)
                      DropdownMenuItem(
                        value: sample.id,
                        enabled: !web || sample != fileSource,
                        child: Text(sample.label),
                      ),
                  ],
                  onChanged: (id) => id == fileSource.id
                      ? unawaited(_pickFile())
                      : _chooseSource(id!),
                ),
                const SizedBox(height: 16),
                ExpansionPanelList.radio(
                  // The header stays where it was when its group opens.
                  expandedHeaderPadding: EdgeInsets.zero,
                  materialGapSize: 0,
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
