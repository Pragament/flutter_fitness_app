import 'package:flutter/material.dart';
import '../utils/default_workouts.dart';
import '../utils/utils.dart';
import '../utils/workout.dart';

class DefaultWorkoutsPage extends StatefulWidget {
  final bool firstRun;
  final DefaultWorkoutLibrary? library;
  final Future<List<DefaultWorkoutDefinition>> Function()? loadDefinitions;
  const DefaultWorkoutsPage(
      {super.key, this.firstRun = false, this.library, this.loadDefinitions});
  @override
  State<DefaultWorkoutsPage> createState() => _DefaultWorkoutsPageState();
}

class _DefaultWorkoutsPageState extends State<DefaultWorkoutsPage> {
  DefaultWorkoutLibrary? _library;
  List<DefaultWorkoutDefinition>? _definitions;
  final _selected = <String, bool>{};
  bool _saving = false;
  bool _saved = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final library = widget.library ?? await DefaultWorkoutLibrary.open();
      final definitions = await (widget.loadDefinitions?.call() ??
          DefaultWorkoutCatalog.load());
      final saved = await library.read();
      if (!mounted) return;
      setState(() {
        _library = library;
        _definitions = definitions;
        _error = null;
        for (final definition in definitions) {
          final matches =
              saved.where((w) => w.defaultWorkoutId == definition.id);
          _selected[definition.id] =
              matches.isEmpty ? true : matches.first.defaultEnabled;
        }
      });
    } catch (_) {
      if (mounted)
        setState(() =>
            _error = 'Could not load default workouts. Please try again.');
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _library!.applySelection(_definitions!, _selected);
      if (!mounted) return;
      setState(() => _saved = true);
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted)
        setState(() {
          _saving = false;
          _error =
              'Could not save your selection. Your workouts have not been deleted. Please retry.';
        });
    }
  }

  void _showNotes(DefaultWorkoutDefinition definition) {
    final workout = definition.createWorkout();
    showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text(workout.title),
              content: SingleChildScrollView(child: Text(workout.notes)),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'))
              ],
            ));
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: (!widget.firstRun && !_saving) || _saved,
        child: Scaffold(
          appBar: AppBar(
              automaticallyImplyLeading: !widget.firstRun,
              title: Text(widget.firstRun
                  ? 'Choose default workouts'
                  : 'Default workouts')),
          body: _definitions == null
              ? Center(
                  child: _error == null
                      ? const CircularProgressIndicator()
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(_error!)),
                          FilledButton(
                              onPressed: _load, child: const Text('Retry')),
                        ]))
              : Column(children: [
                  Expanded(
                      child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                        Text(
                            widget.firstRun
                                ? 'Start with the workouts you want'
                                : 'Choose what appears in your workout list',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        const Text(
                            'All defaults start enabled. Disable any you do not want; your saved edits are kept. You can change this selection later in Settings → Default workouts.'),
                        const SizedBox(height: 12),
                        Text('Document’s suggested routine',
                            style: Theme.of(context).textTheme.titleMedium),
                        const Text(
                            '5–10 reps per exercise • 1–2 sets\nMuscle-contraction holds: 3–5 seconds',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        const Card(
                            child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                    'These rehabilitation templates reproduce the supplied exercise list. Use only with your surgeon’s or physiotherapist’s clearance. Each exercise has an editable 30-second timer followed by 5 seconds of rest. Review the workout notes before using a routine.'))),
                        Wrap(spacing: 8, children: [
                          TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => setState(() {
                                        for (final definition
                                            in _definitions!) {
                                          _selected[definition.id] = true;
                                        }
                                      }),
                              child: const Text('Enable all')),
                          TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => setState(() {
                                        for (final definition
                                            in _definitions!) {
                                          _selected[definition.id] = false;
                                        }
                                      }),
                              child: const Text('Disable all')),
                        ]),
                        for (final definition in _definitions!)
                          _buildChoice(definition),
                        if (_error != null)
                          Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(_error!,
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error))),
                      ])),
                  SafeArea(
                      top: false,
                      child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                  onPressed: _saving ? null : _save,
                                  child: Text(_saving
                                      ? 'Saving…'
                                      : widget.firstRun
                                          ? 'Continue'
                                          : 'Save selection'))))),
                ]),
        ),
      );

  Widget _buildChoice(DefaultWorkoutDefinition definition) {
    final Workout workout = definition.createWorkout();
    return Card(
        child: CheckboxListTile(
      key: ValueKey('default-${definition.id}'),
      value: _selected[definition.id] ?? true,
      onChanged: _saving
          ? null
          : (value) =>
              setState(() => _selected[definition.id] = value ?? false),
      title: Text(workout.title),
      subtitle: Text(
          '${definition.description}\n${Utils.formatSeconds(workout.duration)} • 30s exercise / 5s rest'),
      isThreeLine: false,
      secondary: IconButton(
          tooltip: 'View workout notes',
          icon: const Icon(Icons.info_outline),
          onPressed: () => _showNotes(definition)),
    ));
  }
}
