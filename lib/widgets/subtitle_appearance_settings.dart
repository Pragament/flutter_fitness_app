import 'package:flutter/material.dart';
import '../utils/subtitle_appearance.dart';
import '../utils/tts_helper.dart';
import 'instruction_subtitles.dart';

class SubtitleAppearanceSettings extends StatelessWidget {
  const SubtitleAppearanceSettings({super.key});
  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<SubtitleAppearance>(
        valueListenable: SubtitleAppearanceStore.current,
        builder: (context, value, _) => ListTile(
          title: const Text('Subtitle appearance'),
          subtitle: Text(
              '${value.position == 'top' ? 'Top' : 'Bottom'} • ${value.size.round()} px • ${SubtitleAppearance.fonts[value.font]}${value.bold ? ' • Bold' : ''}'),
          trailing: const Icon(Icons.closed_caption),
          onTap: () => showDialog<void>(
              context: context, builder: (_) => const _AppearanceDialog()),
        ),
      );
}

class _AppearanceDialog extends StatefulWidget {
  const _AppearanceDialog();
  @override
  State<_AppearanceDialog> createState() => _AppearanceDialogState();
}

class _AppearanceDialogState extends State<_AppearanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late SubtitleAppearance _value = SubtitleAppearanceStore.current.value;
  late final _foreground = TextEditingController(text: _hex(_value.foreground));
  late final _background = TextEditingController(text: _hex(_value.background));
  bool _saving = false;
  String? _error;
  static String _hex(Color color) =>
      color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
  Color? _parse(String text) {
    final hex = text.trim().replaceFirst('#', '');
    if (!RegExp(r'^(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$').hasMatch(hex))
      return null;
    return Color(int.parse(hex.length == 6 ? 'FF$hex' : hex, radix: 16));
  }

  @override
  void dispose() {
    _foreground.dispose();
    _background.dispose();
    super.dispose();
  }

  Widget _colorPicker(
      String title, TextEditingController controller, bool foreground) {
    const colors = {
      'White': Colors.white,
      'Black': Colors.black,
      'Yellow': Colors.yellow,
      'Orange': Colors.orange,
      'Red': Colors.red,
      'Green': Colors.green,
      'Blue': Colors.blue,
      'Cyan': Colors.cyan
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 12),
      Text(title, style: Theme.of(context).textTheme.titleSmall),
      Wrap(spacing: 4, children: [
        for (final entry in colors.entries)
          IconButton(
            tooltip: '$title: ${entry.key}',
            icon: Icon(Icons.circle,
                color: entry.value,
                shadows: const [Shadow(color: Colors.grey, blurRadius: 2)]),
            onPressed: _saving
                ? null
                : () => setState(() {
                      controller.text = _hex(entry.value);
                      _value = foreground
                          ? _value.copyWith(foreground: entry.value)
                          : _value.copyWith(background: entry.value);
                    }),
          ),
      ]),
      TextFormField(
        controller: controller,
        decoration: InputDecoration(
            labelText: '$title hex',
            helperText: 'RRGGBB or AARRGGBB (AA controls opacity)'),
        validator: (value) => _parse(value ?? '') == null
            ? 'Enter 6 or 8 hexadecimal digits.'
            : null,
        onChanged: (text) {
          final color = _parse(text);
          if (color != null)
            setState(() => _value = foreground
                ? _value.copyWith(foreground: color)
                : _value.copyWith(background: color));
        },
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Subtitle appearance'),
        scrollable: true,
        content: SizedBox(
            width: 480,
            child: Form(
                key: _formKey,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SubtitlePanel(
                          subtitle: const InstructionSubtitle('Form cues',
                              'Keep your movement controlled and breathe normally.'),
                          appearance: _value),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        key: ValueKey('position-${_value.position}'),
                        initialValue: _value.position,
                        decoration: const InputDecoration(
                            labelText: 'Subtitle position'),
                        items: const [
                          DropdownMenuItem(value: 'top', child: Text('Top')),
                          DropdownMenuItem(
                              value: 'bottom', child: Text('Bottom'))
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() =>
                                _value = _value.copyWith(position: value)),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey('font-${_value.font}'),
                        initialValue: _value.font,
                        decoration: const InputDecoration(labelText: 'Font'),
                        items: [
                          for (final font in SubtitleAppearance.fonts.entries)
                            DropdownMenuItem(
                                value: font.key, child: Text(font.value))
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(
                                () => _value = _value.copyWith(font: value)),
                      ),
                      Text('Text size: ${_value.size.round()} px'),
                      Slider(
                          value: _value.size,
                          min: 12,
                          max: 40,
                          divisions: 28,
                          label: '${_value.size.round()} px',
                          onChanged: _saving
                              ? null
                              : (value) => setState(
                                  () => _value = _value.copyWith(size: value))),
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Bold'),
                          value: _value.bold,
                          onChanged: _saving
                              ? null
                              : (value) => setState(
                                  () => _value = _value.copyWith(bold: value))),
                      _colorPicker('Text color', _foreground, true),
                      _colorPicker('Background color', _background, false),
                      if (_error != null)
                        Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                    ]))),
        actions: [
          TextButton(
              onPressed: _saving
                  ? null
                  : () => setState(() {
                        _value = const SubtitleAppearance();
                        _foreground.text = _hex(_value.foreground);
                        _background.text = _hex(_value.background);
                      }),
              child: const Text('Reset')),
          TextButton(
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: _saving
                  ? null
                  : () async {
                      if (!_formKey.currentState!.validate()) return;
                      setState(() {
                        _saving = true;
                        _error = null;
                      });
                      try {
                        await SubtitleAppearanceStore.save(_value);
                        if (context.mounted) Navigator.of(context).pop();
                      } catch (_) {
                        if (mounted)
                          setState(() {
                            _saving = false;
                            _error = 'Could not save subtitle settings.';
                          });
                      }
                    },
              child: Text(_saving ? 'Saving…' : 'Save')),
        ],
      );
}
