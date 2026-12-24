import 'package:flutter/material.dart';
import '../utils/workout.dart';

/// Keeps one scroll position while active exercises and the viewport change.
class WorkoutExerciseList extends StatefulWidget {
  final Set exerciseSet;
  final Exercise? activeExercise;
  final bool expanded;
  final bool followActive;
  final Widget Function(Exercise exercise, bool active) itemBuilder;
  const WorkoutExerciseList(
      {super.key,
      required this.exerciseSet,
      required this.activeExercise,
      required this.itemBuilder,
      this.expanded = false,
      this.followActive = false});
  @override
  State<WorkoutExerciseList> createState() => _WorkoutExerciseListState();
}

class _WorkoutExerciseListState extends State<WorkoutExerciseList> {
  final _scrollController = ScrollController();
  final _itemKeys = <Exercise, GlobalKey>{};
  bool _followScheduled = false;

  @override
  void initState() {
    super.initState();
    _scheduleFollow();
  }

  @override
  void didUpdateWidget(covariant WorkoutExerciseList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseSet != widget.exerciseSet) _itemKeys.clear();
    if (oldWidget.exerciseSet != widget.exerciseSet ||
        oldWidget.activeExercise != widget.activeExercise ||
        oldWidget.expanded != widget.expanded) _scheduleFollow();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleFollow();
  }

  void _scheduleFollow() {
    if (_followScheduled) return;
    _followScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _followScheduled = false;
      if (!mounted ||
          !widget.followActive ||
          widget.expanded ||
          !_scrollController.hasClients) return;
      final target =
          _itemKeys[widget.activeExercise]?.currentContext?.findRenderObject();
      if (target != null && target.attached) {
        _scrollController.position.ensureVisible(target,
            alignment: 0.1,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(children: [
      for (final exercise in widget.exerciseSet.exercises)
        KeyedSubtree(
          key: _itemKeys.putIfAbsent(exercise, () => GlobalKey()),
          child:
              widget.itemBuilder(exercise, exercise == widget.activeExercise),
        ),
    ]);
    final scrollView = SingleChildScrollView(
      controller: _scrollController,
      primary: false,
      physics: widget.expanded ? const NeverScrollableScrollPhysics() : null,
      child: content,
    );
    return widget.expanded
        ? scrollView
        : SizedBox(height: 217, child: scrollView);
  }
}
