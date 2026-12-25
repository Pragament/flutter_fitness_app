import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../utils/storage_helper.dart';
import '../utils/utils.dart';
import '../utils/workout.dart';
import '../utils/exercise_gif_catalog.dart';
import '../widgets/workout_notes.dart';
import '../widgets/exercise_details.dart';
import '../utils/workout_import.dart';

Future<int?> showWorkoutImport(BuildContext context) => showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const WorkoutImportDialog(),
    );

class WorkoutImportDialog extends StatefulWidget {
  const WorkoutImportDialog({super.key});
  @override
  State<WorkoutImportDialog> createState() => _WorkoutImportDialogState();
}

class _WorkoutImportDialogState extends State<WorkoutImportDialog> {
  final _detailsController = DetailsExpansionController();
  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  List<Workout>? _workouts;
  final Map<Workout, String> _originalTitles = {};
  String? _error;
  bool _busy = false;

  Future<void> _chooseFile() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final text = await readWorkoutImport();
      if (text == null) return;
      final workouts = parseWorkoutImport(text);
      final catalogIds =
          (await ExerciseGifCatalog.load()).map((entry) => entry.id).toSet();
      for (final exercise
          in workouts.expand((w) => w.sets).expand((s) => s.exercises)) {
        for (final id in exercise.availableGifIds) {
          if (!catalogIds.contains(id))
            throw FormatException(
                'Unknown media ID: $id. Download the image & GIF catalog for supported IDs.');
        }
      }
      final keys = (await getAllWorkouts())
          .map((w) => Utils.removeSpecialChar(w.title))
          .toSet();
      final originals = <Workout, String>{};
      for (final workout in workouts) {
        final title = workout.title;
        var counter = 2;
        while (!keys.add(Utils.removeSpecialChar(workout.title))) {
          workout.title = '$title(${counter++})';
        }
        if (title != workout.title) originals[workout] = title;
      }
      if (!mounted) return;
      setState(() {
        _workouts = workouts;
        _originalTitles
          ..clear()
          ..addAll(originals);
      });
    } catch (error) {
      if (mounted)
        setState(() {
          _workouts = null;
          _error = error is FormatException
              ? error.message
              : 'Could not read the file. Please try again.';
        });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Recheck storage before writing, in case another tab imported a workout.
      final keys = (await getAllWorkouts())
          .map((w) => Utils.removeSpecialChar(w.title))
          .toSet();
      if (_workouts!
          .any((w) => keys.contains(Utils.removeSpecialChar(w.title)))) {
        setState(() => _error =
            'Workouts changed since this preview. Choose the file again to refresh the preview.');
        return;
      }
      for (final workout in _workouts!) {
        await writeWorkout(workout);
      }
      if (mounted) Navigator.of(context).pop(_workouts!.length);
    } catch (_) {
      if (mounted)
        setState(() => _error =
            'Could not finish saving. Check your workout list before trying again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: AlertDialog(
          title: Text(_workouts == null ? 'Import workouts' : 'Preview import'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                        'Choose a JSON workout or backup file. Review its contents before adding it to your workouts.'),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _chooseFile,
                      icon: const Icon(Icons.upload_file),
                      label: Text(_workouts == null
                          ? 'Choose file'
                          : 'Choose another file'),
                    ),
                    if (_busy) const LinearProgressIndicator(),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                      ),
                    if (_workouts != null) ...[
                      DetailsExpansionButtons(controller: _detailsController),
                      const SizedBox(height: 12),
                      Text(
                          '${_workouts!.length} workout(s) • ${Utils.formatSeconds(_workouts!.fold<int>(0, (sum, w) => sum + w.duration))} total'),
                      const Text(
                          'Existing workouts will be kept. Duplicate names are renamed as shown below.'),
                      for (final workout in _workouts!)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(workout.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  WorkoutNotes(notes: workout.notes),
                                  if (_originalTitles.containsKey(workout))
                                    Text(
                                        'Renamed from “${_originalTitles[workout]}”'),
                                  Text(
                                      '${workout.sets.length} set(s) • ${Utils.formatSeconds(workout.duration)}'),
                                  for (final (index, set)
                                      in workout.sets.indexed) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                        'Set ${index + 1} • ${set.repetitions} repetition(s)'),
                                    for (final exercise in set.exercises)
                                      Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Text(
                                                '${exercise.name} • ${exercise.duration} seconds'),
                                            ExerciseDetails(
                                                exercise: exercise,
                                                controller: _detailsController),
                                          ]),
                                  ],
                                ]),
                          ),
                        ),
                    ],
                    const Divider(height: 24),
                    Text('Workout template',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Text(
                        'Edit titles, exercises, durations in seconds, and set repetitions. Add more entries to the workouts list for a batch import.'),
                    TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              try {
                                await downloadWorkoutTemplate(workoutTemplate);
                              } catch (_) {
                                if (mounted)
                                  setState(() => _error =
                                      'Could not download the template. Please try again.');
                              }
                            },
                      icon: const Icon(Icons.download),
                      label: const Text('Download JSON template'),
                    ),
                    const SizedBox(height: 12),
                    Text('Exercise image & GIF catalog',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Text(
                        'Download the list of bundled image/GIF IDs, filenames, descriptions, and credits. Set gifIds on an exercise to reference one or more matching demos. Playback randomly chooses an available variant. Anatomical illustrations are labelled separately.'),
                    TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              try {
                                await downloadJsonFile(
                                    'exercise-gif-catalog.json',
                                    await ExerciseGifCatalog.exportJson());
                              } catch (_) {
                                if (mounted)
                                  setState(() => _error =
                                      'Could not download the image & GIF catalog. Please try again.');
                              }
                            },
                      icon: const Icon(Icons.download),
                      label: const Text('Download image & GIF catalog'),
                    ),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Browse image & GIF catalog'),
                      children: [
                        FutureBuilder<List<ExerciseGifEntry>>(
                          future: ExerciseGifCatalog.load(),
                          builder: (context, snapshot) => Column(children: [
                            for (final entry
                                in snapshot.data ?? <ExerciseGifEntry>[])
                              ListTile(
                                  title: Text(entry.name),
                                  subtitle: Text(
                                      '${entry.id} • ${entry.fileName}\n${entry.description}\n${entry.json['author']} • ${entry.json['license']}')),
                          ]),
                        )
                      ],
                    ),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Image sources awaiting permission'),
                      subtitle: const Text(
                          'Reference links only; unavailable for playback'),
                      children: [
                        FutureBuilder<List<Map<String, dynamic>>>(
                          future: ExerciseGifCatalog.sourceReferences(),
                          builder: (context, snapshot) => Column(children: [
                            for (final entry
                                in snapshot.data ?? <Map<String, dynamic>>[])
                              ListTile(
                                title: Text(entry['name'] as String),
                                subtitle: Text(
                                    '${entry['description']}\nPermission required — not bundled'),
                                trailing: const Icon(Icons.open_in_new),
                                onTap: () => launchUrlString(
                                    entry['sourceUrl'] as String),
                              ),
                          ]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Create JSON with AI',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Text(
                        'Upload the template and image/GIF catalog to your AI assistant, then paste this prompt and replace the workout request. Exercise names must be 30 characters or fewer.'),
                    TextButton.icon(
                      onPressed: () async {
                        try {
                          await Clipboard.setData(
                              const ClipboardData(text: workoutAiPrompt));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('AI prompt copied')),
                            );
                          }
                        } catch (_) {
                          if (mounted)
                            setState(() => _error =
                                'Could not copy. Select the prompt text below to copy it manually.');
                        }
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy AI prompt'),
                    ),
                    const ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text('Show AI prompt'),
                      children: [SelectableText(workoutAiPrompt)],
                    ),
                    const ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text('Show template'),
                      children: [
                        SelectableText(workoutTemplate,
                            style: TextStyle(
                                fontFamily: 'monospace', fontSize: 12))
                      ],
                    ),
                  ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: _busy || _workouts == null ? null : _confirm,
              child: Text(_workouts == null
                  ? 'Import workouts'
                  : 'Import ${_workouts!.length} workout(s)'),
            ),
          ],
        ),
      );
}
