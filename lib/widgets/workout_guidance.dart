import 'package:flutter/material.dart';
import '../utils/workout.dart';

/// Always-visible workout-level reps/holds, separate from timer repetitions.
class WorkoutGuidance extends StatelessWidget {
  final Workout workout;
  final bool compact;
  const WorkoutGuidance(
      {super.key, required this.workout, this.compact = false});
  @override
  Widget build(BuildContext context) {
    final text = workout.routineGuidance?.trim() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();
    final content = Padding(
        padding: EdgeInsets.all(compact ? 6 : 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Reps and holds guidance',
              style: compact
                  ? Theme.of(context).textTheme.labelSmall
                  : Theme.of(context).textTheme.labelLarge),
          Text(text,
              style: TextStyle(
                  fontSize: compact ? 11 : 14, fontWeight: FontWeight.w600)),
        ]));
    return compact
        ? content
        : Card(key: const ValueKey('workout-guidance'), child: content);
  }
}
