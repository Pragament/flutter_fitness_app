import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/exercise_library.dart';
import '../utils/exercise_gif_catalog.dart';
import '../utils/storage_helper.dart';
import '../utils/workout.dart';
import '../widgets/exercise_gif.dart';
import 'workout_builder.dart';

class ExerciseLibraryPage extends StatefulWidget {
  final Future<List<LibraryExercise>> Function()? loader;
  final ExerciseLibraryStore? store;
  final ValueChanged<Workout>? onCreate;
  final Future<String?> Function()? readFile;
  final Future<void> Function(String, String)? exportFile;
  const ExerciseLibraryPage(
      {super.key,
      this.loader,
      this.store,
      this.onCreate,
      this.readFile,
      this.exportFile});
  @override
  State<ExerciseLibraryPage> createState() => _ExerciseLibraryPageState();
}

class _ExerciseLibraryPageState extends State<ExerciseLibraryPage> {
  List<LibraryExercise> _rows = [];
  final _selected = <String>[];
  ExerciseLibraryStore? _store;
  bool _loading = true, _busy = false, _selectedOnly = false;
  String _category = 'All', _query = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _store = widget.store ??
          ExerciseLibraryStore(await SharedPreferences.getInstance());
      final rows = widget.loader != null
          ? await widget.loader!()
          : collectLibraryExercises([
              ...await libraryDefaults(),
              ...await getAllWorkouts(),
            ], _store!.read());
      if (!mounted) return;
      setState(() {
        _selected.removeWhere((key) => !rows.any((row) => row.key == key));
        _rows = rows;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = 'Could not load the exercise library.';
        });
    }
  }

  List<LibraryExercise> get _ordered =>
      [for (final key in _selected) _rows.firstWhere((r) => r.key == key)];
  String _notes(Iterable<LibraryExercise> rows) => combineLibraryNotes({
        for (final row in rows) ...row.notes,
        if (rows.any((r) => r.sources.contains('Imported library')) &&
            (_store?.notes.isNotEmpty ?? false))
          _store!.notes,
      });

  Future<void> _import() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final text = await (widget.readFile ?? readWorkoutImport)();
      if (text == null || !mounted) return;
      final incoming = parseExerciseLibrary(text);
      for (final e in incoming) {
        for (final id in e.availableGifIds) {
          if (await ExerciseGifCatalog.find(id) == null)
            throw FormatException('Unknown bundled media ID: $id');
        }
      }
      final notes = jsonDecode(text)['notes'] as String? ?? '';
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                title: Text('Import ${incoming.length} exercises?'),
                content: SizedBox(
                    width: 480,
                    height: 360,
                    child: ListView(children: [
                      const Text(
                          'Adds to your local library. Exact duplicates are skipped. Workouts stay unchanged. Online images load only after import; their hosts receive connection information.'),
                      if (notes.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text('Library notes: $notes')),
                      for (final e in incoming)
                        ListTile(
                            title: Text(e.name),
                            subtitle: Text(
                                '${exerciseCategory(e)} • ${e.duration}s\n${e.imageUrl ?? e.availableGifIds.join(', ')}')),
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Import library'))
                ],
              ));
      if (confirmed != true) return;
      final added = await _store!.merge(incoming, notes: notes);
      await _load();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$added new exercises imported.')));
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted)
        setState(
            () => _error = 'Could not import the library. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export({bool template = false}) async {
    setState(() => _busy = true);
    try {
      final rows = _selected.isEmpty ? _rows : _ordered;
      final text = template
          ? exportExerciseLibrary([
              Exercise(
                  name: 'Seated ankle pumps',
                  category: 'Seated',
                  duration: 30,
                  imageUrl: 'https://example.com/my-exercise.jpg',
                  steps:
                      'Replace this example with your exercise instructions.')
            ])
          : exportExerciseLibrary(rows.map((r) => r.exercise),
              notes: {_notes(rows), for (final r in rows) ...r.guidance}
                  .where((s) => s.isNotEmpty)
                  .join('\n\n'));
      await (widget.exportFile ?? downloadJsonFile)(
          template ? 'exercise-library-template.json' : 'exercise-library.json',
          text);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not export the library.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final title = TextEditingController(text: 'Quick workout');
    final rest = TextEditingController(text: '5');
    final form = GlobalKey<FormState>();
    final result = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Create quick workout'),
              content: Form(
                  key: form,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                        '${_selected.length} exercises in selection order. Review and save on the next screen.'),
                    TextFormField(
                        controller: title,
                        decoration:
                            const InputDecoration(labelText: 'Workout name'),
                        validator: (v) =>
                            v?.trim().isEmpty ?? true ? 'Enter a name' : null),
                    TextFormField(
                        controller: rest,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Rest after each exercise (seconds)'),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          return n == null || n < 0 || n > 3600
                              ? 'Enter 0–3600 seconds'
                              : null;
                        }),
                  ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () {
                      if (form.currentState!.validate())
                        Navigator.pop(context, true);
                    },
                    child: const Text('Review workout'))
              ],
            ));
    if (result == true && mounted) {
      final ordered = _ordered;
      final workout = quickWorkout(ordered.map((r) => r.exercise).toList(),
          title: title.text.trim(),
          restSeconds: int.parse(rest.text),
          notes: _notes(ordered),
          routineGuidance:
              {for (final r in ordered) ...r.guidance}.join('\n\n'));
      if (widget.onCreate != null) {
        widget.onCreate!(workout);
      } else {
        await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    BuilderPage(workout: workout, newWorkout: true)));
        if (mounted) await _load();
      }
    }
    // Dialog routes can still animate after pop; defer controller disposal.
    Future<void>.delayed(const Duration(seconds: 1), () {
      title.dispose();
      rest.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final categories = <String>{for (final r in _rows) r.category}.toList()
      ..sort();
    final visible = (_selectedOnly ? _ordered : _rows)
        .where((r) =>
            (_category == 'All' || r.category == _category) &&
            (!_selectedOnly || _selected.contains(r.key)) &&
            '${r.exercise.name} ${r.category} ${r.exercise.steps ?? ''}'
                .toLowerCase()
                .contains(_query.toLowerCase()))
        .toList();
    return Scaffold(
      appBar: AppBar(
          title: const Text('Quick workout • Exercise library'),
          actions: [
            IconButton(
                tooltip: 'Import exercise library',
                onPressed: _busy ? null : _import,
                icon: const Icon(Icons.upload_file)),
            PopupMenuButton<String>(
                enabled: !_busy,
                onSelected: (v) => _export(template: v == 'template'),
                itemBuilder: (_) => [
                      PopupMenuItem(
                          value: 'export',
                          child: Text(_selected.isEmpty
                              ? 'Export full library'
                              : 'Export selected exercises')),
                      const PopupMenuItem(
                          value: 'template',
                          child: Text('Download library template')),
                    ]),
          ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                MaterialBanner(content: Text(_error!), actions: [
                  TextButton(onPressed: _load, child: const Text('Retry'))
                ]),
              Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                      decoration: const InputDecoration(
                          labelText: 'Search exercises',
                          prefixIcon: Icon(Icons.search)),
                      onChanged: (v) => setState(() => _query = v))),
              SizedBox(
                  height: 48,
                  child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        for (final c in ['All', ...categories])
                          Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                  label: Text(c),
                                  selected: _category == c,
                                  onSelected: (_) =>
                                      setState(() => _category = c)))
                      ])),
              CheckboxListTile(
                  title: Text('Selected only (${_selected.length})'),
                  subtitle: const Text(
                      'Numbers show workout order. Deselecting renumbers later selections.'),
                  value: _selectedOnly,
                  onChanged: (v) => setState(() => _selectedOnly = v ?? false)),
              Expanded(
                  child: visible.isEmpty
                      ? const Center(
                          child: Text(
                              'No matching exercises. Try another filter or import a library.'))
                      : ListView.builder(
                          itemCount: visible.length,
                          itemBuilder: (context, index) {
                            final row = visible[index];
                            final order = _selected.indexOf(row.key);
                            final e = row.exercise;
                            return Card(
                                child: ListTile(
                              key: ValueKey('library-${row.key}'),
                              leading: SizedBox(
                                  width: 76,
                                  height: 64,
                                  child: (e.imageUrl?.isNotEmpty ?? false) ||
                                          e.availableGifIds.isNotEmpty
                                      ? ExerciseGif(
                                          imageUrl: e.imageUrl,
                                          gifIds: e.availableGifIds,
                                          fill: true,
                                          thumbnail: true)
                                      : const Icon(Icons.fitness_center)),
                              title: Text(e.name),
                              subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${row.category} • ${e.duration}s'),
                                    if (e.steps?.isNotEmpty ?? false)
                                      Text(e.steps!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                    Text(row.sources.join(' • '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis),
                                  ]),
                              trailing: order < 0
                                  ? const Icon(Icons.add_circle_outline)
                                  : CircleAvatar(child: Text('${order + 1}')),
                              selected: order >= 0,
                              onTap: () => setState(() {
                                if (order < 0) {
                                  _selected.add(row.key);
                                } else {
                                  _selected.remove(row.key);
                                }
                              }),
                            ));
                          })),
            ]),
      bottomNavigationBar: SafeArea(
          child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                TextButton(
                    onPressed: _selected.isEmpty
                        ? null
                        : () => setState(_selected.clear),
                    child: const Text('Clear')),
                Expanded(
                    child: FilledButton.icon(
                        onPressed: _selected.isEmpty || _busy ? null : _create,
                        icon: const Icon(Icons.playlist_add),
                        label: Text('Create workout (${_selected.length})'))),
              ]))),
    );
  }
}
