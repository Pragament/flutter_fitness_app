import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../utils/exercise_gif_catalog.dart';

class ExerciseGif extends StatefulWidget {
  final String? gifId;
  final List<String> gifIds;
  final double height;
  final bool fill;
  const ExerciseGif(
      {super.key,
      this.gifId,
      this.gifIds = const [],
      this.height = 180,
      this.fill = false});
  @override
  State<ExerciseGif> createState() => _ExerciseGifState();
}

class _ExerciseGifState extends State<ExerciseGif> {
  late Future<ExerciseGifEntry?> _choice;
  List<String> get _ids => <String>{
        if (widget.gifId?.isNotEmpty ?? false) widget.gifId!,
        ...widget.gifIds,
      }.toList();
  @override
  void initState() {
    super.initState();
    _choose();
  }

  void _choose() {
    _choice = ExerciseGifCatalog.pickRandom(_ids);
  }

  @override
  void didUpdateWidget(covariant ExerciseGif oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gifId != widget.gifId ||
        oldWidget.gifIds.join('|') != widget.gifIds.join('|')) _choose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ids.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<ExerciseGifEntry?>(
      future: _choice,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done)
          return const SizedBox.shrink();
        final entry = snapshot.data;
        if (entry == null)
          return const Text('GIF unavailable in this app version.');
        if (widget.fill) {
          return Stack(fit: StackFit.expand, children: [
            Image.asset(
              entry.assetPath,
              key: ValueKey(entry.id),
              fit: BoxFit.contain,
              semanticLabel: entry.description,
              errorBuilder: (_, __, ___) =>
                  const Center(child: Text('GIF could not be loaded.')),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              left: 0,
              child: Align(
                  alignment: Alignment.bottomRight,
                  child: Material(
                    color: Theme.of(context)
                        .colorScheme
                        .surface
                        .withValues(alpha: 0.85),
                    child: TextButton(
                      onPressed: () =>
                          launchUrlString(entry.json['source'] as String),
                      child: Text(
                          '${entry.json['author']} • ${entry.json['license']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall),
                    ),
                  )),
            ),
          ]);
        }
        return Column(children: [
          Image.asset(
            entry.assetPath,
            height: widget.height,
            fit: BoxFit.contain,
            semanticLabel: entry.description,
            errorBuilder: (_, __, ___) =>
                const Text('GIF could not be loaded.'),
          ),
          TextButton(
            onPressed: () => launchUrlString(entry.json['source'] as String),
            child: Text(
                '${entry.name} • ${entry.json['author']} • ${entry.json['license']}',
                style: Theme.of(context).textTheme.bodySmall),
          ),
        ]);
      },
    );
  }
}
