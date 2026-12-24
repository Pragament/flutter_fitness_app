import 'package:flutter/material.dart';

class WorkoutNotes extends StatelessWidget {
  final String notes;
  const WorkoutNotes({super.key, required this.notes});
  @override
  Widget build(BuildContext context) => notes.trim().isEmpty
      ? const SizedBox.shrink()
      : ExpansionTile(
          title: const Text('Workout notes'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [SelectableText(notes)],
        );
}
