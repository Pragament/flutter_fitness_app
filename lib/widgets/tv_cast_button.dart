import 'package:flutter/material.dart';

import '../utils/tv_cast_helper.dart';

class TvCastButton extends StatelessWidget {
  final VoidCallback? onOpenSettings;
  const TvCastButton({super.key, this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    if (!TvCastHelper.supported) return const SizedBox.shrink();
    return IconButton(
      icon: const Icon(Icons.cast),
      tooltip: 'Cast to TV',
      onPressed: () => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Cast to TV'),
          content: const Text(
            'Mirror your phone screen to a compatible TV.\n\n'
            '1. Connect your phone and TV to the same Wi-Fi.\n'
            '2. Open cast settings and select your TV.\n'
            '3. Return to the workout and press Play.\n\n'
            'Your workout will pause while you connect. Keep the app open while playing. '
            'Stop mirroring from Android’s cast controls.\n\n'
            'If your TV is not listed, try your phone’s Screen Cast or Smart View quick setting, '
            'or Google Home’s screen-mirroring option. TV support and audio routing depend on your device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                onOpenSettings?.call();
                Navigator.of(dialogContext).pop();
                final opened = await TvCastHelper.openSettings();
                if (!opened && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Cast settings are unavailable. Use Screen Cast, Smart View, or Google Home to mirror your screen.',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Open cast settings'),
            ),
          ],
        ),
      ),
    );
  }
}
