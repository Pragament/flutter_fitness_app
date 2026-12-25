import 'package:flutter/material.dart';
import '../utils/workout.dart';
import '../utils/workout_import.dart';
import '../utils/exercise_library.dart';
import '../utils/tts_helper.dart';
import '../utils/exercise_gif_catalog.dart';
import 'exercise_gif.dart';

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
    if (TTSHelper.instructionOwner.value == widget.exercise.id &&
        !TTSHelper.readingAutomatically) TTSHelper.stopInstructions();
    super.dispose();
  }

  Future<void> _editLibraryInfo() async {
    final category =
        TextEditingController(text: exerciseCategory(widget.exercise));
    final url = TextEditingController(text: widget.exercise.imageUrl ?? '');
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Category & online image'),
              content: Form(
                  key: form,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextFormField(
                        controller: category,
                        maxLength: 60,
                        decoration: const InputDecoration(
                            labelText: 'Category',
                            helperText:
                                'For example Seated, Standing, Supine or Prone')),
                    TextFormField(
                        controller: url,
                        decoration: const InputDecoration(
                            labelText: 'Image URL (optional)',
                            helperText:
                                'Direct HTTPS image/GIF URL; requires internet'),
                        validator: (v) => v == null ||
                                v.trim().isEmpty ||
                                validExerciseImageUrl(v.trim())
                            ? null
                            : 'Enter an absolute HTTPS URL without credentials'),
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
                    child: const Text('Apply'))
              ],
            ));
    if (saved == true && mounted) {
      setState(() {
        widget.exercise.category =
            category.text.trim().isEmpty ? null : category.text.trim();
        widget.exercise.imageUrl =
            url.text.trim().isEmpty ? null : url.text.trim();
      });
      widget.onChanged?.call();
    }
    Future<void>.delayed(const Duration(seconds: 1), () {
      category.dispose();
      url.dispose();
    });
  }

  Future<void> _chooseGifs(List<ExerciseGifEntry> entries) async {
    final selected = widget.exercise.availableGifIds.toSet();
    final ordered = [...entries]..sort((a, b) => a.exerciseKey == b.exerciseKey
        ? a.name.compareTo(b.name)
        : a.exerciseKey.compareTo(b.exerciseKey));
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
                title: const Text('Choose exercise images & GIFs'),
                content: SizedBox(
                    width: 520,
                    height: 380,
                    child: Column(children: [
                      const Text(
                          'Select matching variants. Playback randomly chooses one available image or GIF for each exercise visit.'),
                      const SizedBox(height: 8),
                      Expanded(
                          child: ListView(children: [
                        for (final entry in ordered)
                          CheckboxListTile(
                              key: ValueKey('gif-choice-${entry.id}'),
                              title: Text(entry.name),
                              subtitle: Text(entry.description),
                              value: selected.contains(entry.id),
                              onChanged: (checked) => update(() {
                                    if (checked == true) {
                                      selected.add(entry.id);
                                    } else {
                                      selected.remove(entry.id);
                                    }
                                  })),
                        for (final id in selected
                            .where((id) => !entries.any((e) => e.id == id))
                            .toList())
                          CheckboxListTile(
                              title: Text('Unavailable media: $id'),
                              value: true,
                              onChanged: (_) =>
                                  update(() => selected.remove(id))),
                      ])),
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => update(selected.clear),
                      child: const Text('Clear all')),
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () =>
                          Navigator.pop(context, selected.toList()),
                      child: const Text('Use selection')),
                ],
              )),
    );
    if (result == null || !mounted) return;
    setState(() {
      widget.exercise.gifId = null;
      widget.exercise.gifIds = result;
    });
    widget.onChanged?.call();
  }

  Widget _readButton({String? field}) => ValueListenableBuilder<String?>(
        valueListenable: TTSHelper.instructionOwner,
        builder: (context, owner, _) {
          final reading = owner == widget.exercise.id;
          final hasText = widget.exercise.details.entries.any((entry) =>
              (field == null || entry.key == field) &&
              (entry.value?.trim().isNotEmpty ?? false));
          final enabled = TTSHelper.available && TTSHelper.useTTS && hasText;
          Future<void> activate() async {
            if (reading) {
              await TTSHelper.stopInstructions();
              return;
            }
            final started =
                await TTSHelper.readInstructions(widget.exercise, field: field);
            if (!started && mounted)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text(
                        'Could not read instructions. Check TTS in Settings.')),
              );
          }

          if (field == null)
            return TextButton.icon(
              onPressed: reading || enabled ? activate : null,
              icon: Icon(reading ? Icons.stop : Icons.volume_up),
              label: Text(reading ? 'Stop reading' : 'Read all instructions'),
            );
          return IconButton(
            onPressed: reading || enabled ? activate : null,
            icon: Icon(reading ? Icons.stop : Icons.volume_up),
            tooltip: reading
                ? 'Stop reading'
                : 'Read ${Exercise.detailLabels[field]}',
          );
        },
      );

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
            if (editable)
              TextButton.icon(
                  onPressed: _editLibraryInfo,
                  icon: const Icon(Icons.category),
                  label: Text(
                      'Category & online image • ${exerciseCategory(widget.exercise)}')),
            if (editable)
              FutureBuilder<List<ExerciseGifEntry>>(
                future: ExerciseGifCatalog.load(),
                builder: (context, snapshot) {
                  final entries = snapshot.data;
                  if (entries == null) return const SizedBox.shrink();
                  return OutlinedButton.icon(
                    key: ValueKey('choose-gifs-${widget.exercise.id}'),
                    icon: const Icon(Icons.collections),
                    label: Text(
                        'Exercise images & GIFs (${widget.exercise.availableGifIds.length} selected)'),
                    onPressed: () => _chooseGifs(entries),
                  );
                },
              ),
            ExerciseGif(
                gifIds: widget.exercise.availableGifIds,
                imageUrl: widget.exercise.imageUrl),
            _readButton(),
            if (!editable && TTSHelper.available && TTSHelper.useTTS)
              const Text(
                  'Pause the workout to listen without timer announcements.'),
            if (!TTSHelper.available || !TTSHelper.useTTS)
              const Text(
                  'Enable Text-to-Speech in Settings to read instructions.'),
            for (final field in Exercise.detailLabels.entries)
              if (editable)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: TextFormField(
                    key: ValueKey('${widget.exercise.id}-${field.key}'),
                    initialValue: widget.exercise.details[field.key] ?? '',
                    decoration: InputDecoration(
                        labelText: field.value,
                        suffixIcon: _readButton(field: field.key),
                        alignLabelWithHint: true,
                        border: const OutlineInputBorder()),
                    minLines: 2,
                    maxLines: null,
                    onChanged: (value) {
                      setState(
                          () => widget.exercise.setDetail(field.key, value));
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
                        Row(children: [
                          Expanded(
                              child: Text(field.value,
                                  style:
                                      Theme.of(context).textTheme.titleSmall)),
                          _readButton(field: field.key),
                        ]),
                        Text(widget.exercise.details[field.key]!),
                      ]),
                ),
          ]),
        ),
    ]);
  }
}
