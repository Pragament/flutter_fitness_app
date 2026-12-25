import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/utils.dart';
import '../utils/workout.dart';
import '../utils/workout_bulk_edit.dart';

Future<WorkoutBulkEdit?> showWorkoutBulkEdit(
        BuildContext context, Workout workout) =>
    showDialog<WorkoutBulkEdit>(
        context: context,
        builder: (_) => WorkoutBulkEditDialog(workout: workout));

class WorkoutBulkEditDialog extends StatefulWidget {
  final Workout workout;
  const WorkoutBulkEditDialog({super.key, required this.workout});
  @override
  State<WorkoutBulkEditDialog> createState() => _WorkoutBulkEditDialogState();
}

class _WorkoutBulkEditDialogState extends State<WorkoutBulkEditDialog> {
  late final TextEditingController _duration;
  late final TextEditingController _repetitions;
  bool _changeDuration = false;
  bool _changeRepetitions = false;
  bool _includeRest = false;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final exercises = widget.workout.sets
        .expand((s) => s.exercises)
        .where((e) => !WorkoutBulkEdit.isRest(e))
        .toList();
    _duration = TextEditingController(
        text: '${exercises.isEmpty ? 30 : exercises.first.duration}');
    _repetitions = TextEditingController(
        text:
            '${widget.workout.sets.isEmpty ? 1 : widget.workout.sets.first.repetitions}');
  }

  @override
  void dispose() {
    _duration.dispose();
    _repetitions.dispose();
    super.dispose();
  }

  WorkoutBulkEdit? get _edit {
    if (!_changeDuration && !_changeRepetitions) return null;
    final duration = int.tryParse(_duration.text);
    final repeats = int.tryParse(_repetitions.text);
    if ((_changeDuration && duration == null) ||
        (_changeRepetitions && repeats == null)) return null;
    final request = WorkoutBulkEdit(
        durationSeconds: _changeDuration ? duration : null,
        setRepetitions: _changeRepetitions ? repeats : null,
        includeRest: _includeRest);
    try {
      request.validate();
      return request;
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = _edit;
    final exerciseCount = request?.affectedExercises(widget.workout) ?? 0;
    return AlertDialog(
      title: const Text('Bulk edit this workout'),
      content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const Text(
                    'Choose which values to replace across this workout. Your changes are saved when you save the workout.'),
                CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Change exercise durations'),
                    value: _changeDuration,
                    onChanged: (v) =>
                        setState(() => _changeDuration = v ?? false)),
                TextField(
                    key: const ValueKey('bulk-duration'),
                    controller: _duration,
                    enabled: _changeDuration,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5)
                    ],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                        labelText: 'Duration (seconds)',
                        helperText: '1–10800 seconds',
                        errorText: _submitted &&
                                _changeDuration &&
                                (int.tryParse(_duration.text) == null ||
                                    (int.tryParse(_duration.text) ?? 0) < 1 ||
                                    (int.tryParse(_duration.text) ?? 0) > 10800)
                            ? 'Enter 1–10800 seconds'
                            : null)),
                CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include rest periods'),
                    value: _includeRest,
                    subtitle: const Text(
                        'Rest entries keep their durations by default.'),
                    onChanged: _changeDuration
                        ? (v) => setState(() => _includeRest = v ?? false)
                        : null),
                CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Change repetitions for every set'),
                    value: _changeRepetitions,
                    onChanged: (v) =>
                        setState(() => _changeRepetitions = v ?? false)),
                TextField(
                    key: const ValueKey('bulk-repetitions'),
                    controller: _repetitions,
                    enabled: _changeRepetitions,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2)
                    ],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                        labelText: 'Set repetitions (timer)',
                        helperText: '1–99 repeats of each whole set',
                        errorText: _submitted &&
                                _changeRepetitions &&
                                (int.tryParse(_repetitions.text) == null ||
                                    (int.tryParse(_repetitions.text) ?? 0) <
                                        1 ||
                                    (int.tryParse(_repetitions.text) ?? 0) > 99)
                            ? 'Enter 1–99 set repetitions'
                            : null)),
                const SizedBox(height: 12),
                const Text(
                    'Timer repetitions repeat the entire exercise/rest sequence in each set. Written reps and hold guidance stays unchanged.'),
                const SizedBox(height: 12),
                if (request != null)
                  Card(
                      child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                              '${request.durationSeconds == null ? 'Exercise durations unchanged' : '$exerciseCount exercise/rest durations selected'}\n'
                              '${request.setRepetitions == null ? 'Set repetitions unchanged' : '${widget.workout.sets.length} set repetition counts selected'}\n'
                              'Workout time: ${Utils.formatSeconds(widget.workout.duration)} → ${Utils.formatSeconds(request.previewDuration(widget.workout))}'))),
                if (_submitted && request == null)
                  const Text('Choose a change and enter valid values.'),
              ]))),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () {
              setState(() => _submitted = true);
              final value = _edit;
              if (value != null) Navigator.pop(context, value);
            },
            child: const Text('Apply changes')),
      ],
    );
  }
}
