import 'package:flutter/material.dart';
import '../utils/tts_helper.dart';
import '../utils/subtitle_appearance.dart';

class SubtitlePanel extends StatelessWidget {
  final InstructionSubtitle subtitle;
  final SubtitleAppearance appearance;
  const SubtitlePanel(
      {super.key, required this.subtitle, required this.appearance});
  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('subtitle-panel'),
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: appearance.background,
            borderRadius: BorderRadius.circular(8)),
        child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Text(subtitle.field,
                  style: TextStyle(
                      color: appearance.foreground,
                      fontFamily: appearance.fontFamily,
                      fontSize: (appearance.size - 2).clamp(12, 40),
                      fontWeight: appearance.bold
                          ? FontWeight.bold
                          : FontWeight.normal)),
              Text(subtitle.text,
                  style: TextStyle(
                      color: appearance.foreground,
                      fontFamily: appearance.fontFamily,
                      fontSize: appearance.size,
                      fontWeight: appearance.bold
                          ? FontWeight.bold
                          : FontWeight.normal)),
            ])),
      );
}

class InstructionSubtitles extends StatelessWidget {
  final String exerciseId;
  const InstructionSubtitles({super.key, required this.exerciseId});
  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<InstructionSubtitle?>(
        valueListenable: TTSHelper.instructionSubtitle,
        builder: (context, subtitle, _) {
          if (subtitle == null ||
              TTSHelper.instructionOwner.value != exerciseId)
            return const SizedBox.shrink();
          return ValueListenableBuilder<SubtitleAppearance>(
            valueListenable: SubtitleAppearanceStore.current,
            builder: (_, appearance, __) => Semantics(
                key: const ValueKey('instruction-subtitles'),
                liveRegion: true,
                child:
                    SubtitlePanel(subtitle: subtitle, appearance: appearance)),
          );
        },
      );
}
