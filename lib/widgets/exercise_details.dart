import 'package:flutter/material.dart';
import '../utils/workout.dart';

class DetailsExpansionController extends ChangeNotifier {
  bool expanded = false;
  void expandAll() {
    expanded = true;
    notifyListeners();
  }

  void collapseAll() {
    expanded = false;
    notifyListeners();
  }
}

class DetailsExpansionButtons extends StatelessWidget {
  final DetailsExpansionController controller;
  const DetailsExpansionButtons({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => Wrap(children: [
        TextButton.icon(
            onPressed: controller.expandAll,
            icon: const Icon(Icons.unfold_more),
            label: const Text('Expand all')),
        TextButton.icon(
            onPressed: controller.collapseAll,
            icon: const Icon(Icons.unfold_less),
            label: const Text('Collapse all')),
      ]);
}

class ExerciseDetails extends StatefulWidget {
  final Exercise exercise;
  final DetailsExpansionController controller;
  final VoidCallback? onChanged;
  const ExerciseDetails(
      {super.key,
      required this.exercise,
      required this.controller,
      this.onChanged});
  @override
  State<ExerciseDetails> createState() => _ExerciseDetailsState();
}

class _ExerciseDetailsState extends State<ExerciseDetails> {
  bool _expanded = false;
  void _sync() {
    setState(() => _expanded = widget.controller.expanded);
  }

  @override
  void initState() {
    super.initState();
    _expanded = widget.controller.expanded;
    widget.controller.addListener(_sync);
  }

  @override
  void didUpdateWidget(covariant ExerciseDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_sync);
      widget.controller.addListener(_sync);
      _expanded = widget.controller.expanded;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editable = widget.onChanged != null;
    if (!editable && !widget.exercise.hasDetails)
      return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        button: true,
        expanded: _expanded,
        child: InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Expanded(
                  child: Text(editable
                      ? 'Exercise details (optional)'
                      : 'Exercise details')),
              Icon(_expanded ? Icons.expand_less : Icons.expand_more),
            ]),
          ),
        ),
      ),
      if (_expanded)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final field in Exercise.detailLabels.entries)
              if (editable)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: TextFormField(
                    key: ValueKey('${widget.exercise.id}-${field.key}'),
                    initialValue: widget.exercise.details[field.key] ?? '',
                    decoration: InputDecoration(
                        labelText: field.value,
                        alignLabelWithHint: true,
                        border: const OutlineInputBorder()),
                    minLines: 2,
                    maxLines: null,
                    onChanged: (value) {
                      widget.exercise.setDetail(field.key, value);
                      widget.onChanged!();
                    },
                  ),
                )
              else if (widget.exercise.details[field.key]?.trim().isNotEmpty ??
                  false)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(field.value,
                            style: Theme.of(context).textTheme.titleSmall),
                        Text(widget.exercise.details[field.key]!),
                      ]),
                ),
          ]),
        ),
    ]);
  }
}
