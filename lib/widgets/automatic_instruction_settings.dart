import 'package:flutter/material.dart';
import 'package:prefs/prefs.dart';
import '../utils/workout.dart';
import '../utils/tts_helper.dart';

class AutomaticInstructionSettings extends StatefulWidget {
  const AutomaticInstructionSettings({super.key});
  @override
  State<AutomaticInstructionSettings> createState() =>
      _AutomaticInstructionSettingsState();
}

class _AutomaticInstructionSettingsState
    extends State<AutomaticInstructionSettings> {
  Future<void> _chooseFields() async {
    final selection = TTSHelper.automaticInstructionFields.toSet();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
                title: const Text('Automatic instruction playback'),
                content: SizedBox(
                    width: 420,
                    child: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text(
                          'Read the selected fields when each exercise starts. Empty fields are skipped. Enable Use Text-to-Speech in Settings. Timer announcements take priority.'),
                      Wrap(children: [
                        TextButton(
                            onPressed: () => update(() =>
                                selection.addAll(Exercise.detailLabels.keys)),
                            child: const Text('Select all')),
                        TextButton(
                            onPressed: () => update(selection.clear),
                            child: const Text('Clear all')),
                      ]),
                      for (final entry in Exercise.detailLabels.entries)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(entry.value),
                          value: selection.contains(entry.key),
                          onChanged: (value) => update(() {
                            if (value == true) {
                              selection.add(entry.key);
                            } else {
                              selection.remove(entry.key);
                            }
                          }),
                        ),
                    ]))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Save')),
                ],
              )),
    );
    if (confirmed != true) return;
    for (final field in Exercise.detailLabels.keys) {
      await Prefs.setBool('tts_auto_$field', selection.contains(field));
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final selected = TTSHelper.automaticInstructionFields;
    return ListTile(
      title: const Text('Automatic instruction playback'),
      subtitle: Text(selected.isEmpty
          ? 'Off • Choose fields to read at each exercise start'
          : selected.map((field) => Exercise.detailLabels[field]!).join(', ')),
      trailing: const Icon(Icons.checklist),
      onTap: _chooseFields,
    );
  }
}
