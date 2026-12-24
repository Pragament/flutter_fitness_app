import 'package:flutter/material.dart';

Future<int?> showPdfExportOptions(BuildContext context) => showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Download workout PDF'),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
                'Includes all instructions and first + middle GIF frames. Choose a layout:'),
          ),
          for (final option in [
            (1, '1 column - larger text'),
            (2, '2 columns - compact'),
            (3, '3 columns - most compact')
          ])
            SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(option.$1),
                child: Text(option.$2)),
          SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
        ],
      ),
    );
