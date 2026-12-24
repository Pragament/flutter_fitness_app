import 'package:flutter/material.dart';
import 'package:prefs/prefs.dart';

class SubtitleAppearance {
  final String position;
  final Color foreground;
  final Color background;
  final double size;
  final String font;
  final bool bold;
  const SubtitleAppearance(
      {this.position = 'bottom',
      this.foreground = Colors.white,
      this.background = const Color(0xCC000000),
      this.size = 16,
      this.font = 'default',
      this.bold = false});
  static const fonts = {
    'default': 'Default',
    'WorkoutNotoSans': 'Noto Sans',
    'serif': 'Serif',
    'monospace': 'Monospace'
  };
  String? get fontFamily => font == 'default' ? null : font;
  SubtitleAppearance copyWith(
          {String? position,
          Color? foreground,
          Color? background,
          double? size,
          String? font,
          bool? bold}) =>
      SubtitleAppearance(
          position: position ?? this.position,
          foreground: foreground ?? this.foreground,
          background: background ?? this.background,
          size: size ?? this.size,
          font: font ?? this.font,
          bold: bold ?? this.bold);
}

class SubtitleAppearanceStore {
  static final current =
      ValueNotifier<SubtitleAppearance>(const SubtitleAppearance());
  static void load() {
    final size = Prefs.getDouble('subtitle_size', 16);
    final font = Prefs.getString('subtitle_font', 'default');
    current.value = SubtitleAppearance(
      position: Prefs.getString('subtitle_position', 'bottom') == 'top'
          ? 'top'
          : 'bottom',
      foreground: Color(Prefs.getInt('subtitle_foreground', 0xFFFFFFFF)),
      background: Color(Prefs.getInt('subtitle_background', 0xCC000000)),
      size: size.isFinite ? size.clamp(12, 40) : 16,
      font: SubtitleAppearance.fonts.containsKey(font) ? font : 'default',
      bold: Prefs.getBool('subtitle_bold', false),
    );
  }

  static Future<void> save(SubtitleAppearance value) async {
    await Prefs.setString('subtitle_position', value.position);
    await Prefs.setInt('subtitle_foreground', value.foreground.toARGB32());
    await Prefs.setInt('subtitle_background', value.background.toARGB32());
    await Prefs.setDouble('subtitle_size', value.size);
    await Prefs.setString('subtitle_font', value.font);
    await Prefs.setBool('subtitle_bold', value.bold);
    current.value = value;
  }
}
