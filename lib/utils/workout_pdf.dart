import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'workout_import.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'exercise_gif_catalog.dart';
import 'storage_helper.dart';
import 'utils.dart';
import 'workout.dart';

String _printText(String text) =>
    text.replaceAll(RegExp('[\u2011\u2013\u2014]'), '-');
Iterable<String> _paragraphs(String text) sync* {
  for (var line in _printText(text).split('\n')) {
    while (line.length > 400) {
      var end = line.lastIndexOf(' ', 400);
      if (end < 1) end = 400;
      yield line.substring(0, end);
      line = line.substring(end).trimLeft();
    }
    if (line.isNotEmpty) yield line;
  }
}

/// Stills export once; animations use composited first and middle frames.
List<Uint8List> workoutGifFrames(Uint8List bytes) {
  img.Image? animation;
  try {
    animation = img.decodeImage(bytes);
  } catch (_) {
    return [];
  }
  if (animation == null || animation.frames.isEmpty) return [];
  if (animation.frames.length == 1) {
    return [Uint8List.fromList(img.encodePng(animation, singleFrame: true))];
  }
  return [
    Uint8List.fromList(
        img.encodePng(animation.frames.first, singleFrame: true)),
    Uint8List.fromList(img.encodePng(
        animation.frames[animation.frames.length ~/ 2],
        singleFrame: true)),
  ];
}

/// Flutter's codec covers still-image variants unsupported by the PDF decoder.
Future<List<Uint8List>> workoutMediaFrames(Uint8List bytes) async {
  final frames = workoutGifFrames(bytes);
  if (frames.isNotEmpty) return frames;
  ui.Codec? codec;
  ui.Image? image;
  try {
    codec = await ui.instantiateImageCodec(bytes);
    image = (await codec.getNextFrame()).image;
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return png == null
        ? []
        : [png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes)];
  } catch (_) {
    return [];
  } finally {
    image?.dispose();
    codec?.dispose();
  }
}

Future<Uint8List?> loadRemoteExerciseImage(String url,
    {http.Client? imageClient}) async {
  if (!validExerciseImageUrl(url)) return null;
  final client = imageClient ?? http.Client();
  try {
    return await (() async {
      final response = await client
          .send(http.Request('GET', Uri.parse(url))..followRedirects = false);
      if (response.statusCode != 200 ||
          (response.contentLength ?? 0) > 8 * 1024 * 1024) return null;
      final bytes = BytesBuilder();
      await for (final chunk in response.stream) {
        bytes.add(chunk);
        if (bytes.length > 8 * 1024 * 1024) return null;
      }
      return bytes.takeBytes();
    })()
        .timeout(const Duration(seconds: 10));
  } catch (_) {
    return null;
  } finally {
    client.close();
  }
}

class _Block {
  final pw.Widget widget;
  final bool keepNext;
  _Block(this.widget, {this.keepNext = false});
}

Future<Uint8List> buildWorkoutPdf(Workout workout,
    {int columns = 2, Future<Uint8List?> Function(String)? imageLoader}) async {
  if (columns < 1 || columns > 3)
    throw ArgumentError.value(columns, 'columns', 'Choose 1, 2, or 3');
  final regular =
      pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
  final bold =
      pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));
  final theme = pw.ThemeData.withFont(base: regular, bold: bold);
  final doc = pw.Document(
      title: _printText(workout.title),
      author: 'fitness with TechNikh',
      compress: true);
  final accent = PdfColor.fromHex('#205C66');
  final previews = <String, List<pw.MemoryImage>>{};
  final credits = <String, ExerciseGifEntry>{};
  final previewIds = <Exercise, String>{};
  for (final exercise in workout.sets.expand((set) => set.exercises)) {
    final remote = exercise.imageUrl;
    if (remote?.isNotEmpty ?? false) {
      previewIds[exercise] = remote!;
      if (!previews.containsKey(remote)) {
        final bytes = await (imageLoader ?? loadRemoteExerciseImage)(remote);
        previews[remote] = bytes == null
            ? []
            : (await workoutMediaFrames(bytes))
                .map(pw.MemoryImage.new)
                .toList();
      }
      continue;
    }
    final choices =
        await ExerciseGifCatalog.availableEntries(exercise.availableGifIds);
    if (choices.isEmpty) continue;
    final entry = choices.first;
    final id = entry.id;
    previewIds[exercise] = id;
    if (previews.containsKey(id)) continue;
    final data = await rootBundle.load(entry.assetPath);
    previews[id] = (await workoutMediaFrames(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes)))
        .map((frame) => pw.MemoryImage(frame))
        .toList();
    credits[id] = entry;
  }
  const margin = 24.0;
  const gap = 12.0;
  final pageFormat = PdfPageFormat.a4;
  final columnWidth =
      (pageFormat.width - margin * 2 - gap * (columns - 1)) / columns;
  final bodySize = columns == 1
      ? 9.5
      : columns == 2
          ? 8.5
          : 7.5;
  final blocks = <_Block>[];
  void text(String value, {bool heading = false, bool keepNext = false}) {
    blocks.add(_Block(
        pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Text(_printText(value),
                style: pw.TextStyle(
                    fontSize: bodySize,
                    fontWeight:
                        heading ? pw.FontWeight.bold : pw.FontWeight.normal,
                    color: heading ? accent : PdfColors.black,
                    lineSpacing: 1))),
        keepNext: keepNext));
  }

  if (workout.routineGuidance?.trim().isNotEmpty ?? false) {
    text('Reps and holds guidance', heading: true, keepNext: true);
    for (final paragraph in _paragraphs(workout.routineGuidance!))
      text(paragraph);
    blocks.add(_Block(pw.SizedBox(height: 5)));
  }
  if (workout.notes.trim().isNotEmpty) {
    text('Workout notes', heading: true, keepNext: true);
    for (final paragraph in _paragraphs(workout.notes)) text(paragraph);
    blocks.add(_Block(pw.SizedBox(height: 5)));
  }
  for (final (setIndex, set) in workout.sets.indexed) {
    blocks.add(_Block(
        pw.Container(
            width: columnWidth,
            margin: const pw.EdgeInsets.only(top: 4, bottom: 5),
            padding: const pw.EdgeInsets.all(5),
            color: PdfColor.fromHex('#EAF2F3'),
            child: pw.Text(
                'SET ${setIndex + 1} | ${set.repetitions} repetition(s) | ${Utils.formatSeconds(set.duration)}',
                style: pw.TextStyle(
                    fontSize: bodySize + 1,
                    fontWeight: pw.FontWeight.bold,
                    color: accent))),
        keepNext: true));
    for (final (exerciseIndex, exercise) in set.exercises.indexed) {
      text(
          '${setIndex + 1}.${exerciseIndex + 1} ${exercise.name} - ${Utils.formatSeconds(exercise.duration)}',
          heading: true,
          keepNext: exercise.hasDetails);
      final frames = previews[previewIds[exercise]];
      if (frames != null && frames.isNotEmpty) {
        blocks.add(_Block(pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.Row(children: [
              for (final (index, frame) in frames.indexed)
                pw.Expanded(
                    child: pw.Column(children: [
                  pw.Image(frame,
                      width: columnWidth / frames.length - 3,
                      height: columns == 1 ? 65 : 50,
                      fit: pw.BoxFit.contain),
                  pw.Text(
                      frames.length == 1
                          ? 'Image'
                          : (index == 0 ? 'First frame' : 'Middle frame'),
                      style: const pw.TextStyle(
                          fontSize: 6, color: PdfColors.grey600)),
                ])),
            ]))));
      } else if (exercise.imageUrl?.isNotEmpty ?? false) {
        text('Online image unavailable: ${exercise.imageUrl}');
      } else if (exercise.availableGifIds.isNotEmpty) {
        text('Media: ${exercise.availableGifIds.join(', ')}');
      }
      if (exercise.availableGifIds.length > 1) {
        text('Media alternatives: ${exercise.availableGifIds.join(', ')}');
      }
      if (exercise.imageUrl?.isNotEmpty ?? false)
        text('Image source: ${exercise.imageUrl}');
      for (final field in Exercise.detailLabels.entries) {
        final value = exercise.details[field.key];
        if (value == null || value.trim().isEmpty) continue;
        final parts = _paragraphs(value).toList();
        for (final (index, paragraph) in parts.indexed) {
          blocks.add(_Block(pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.RichText(
                  text: pw.TextSpan(
                style: pw.TextStyle(fontSize: bodySize, lineSpacing: 1),
                children: [
                  if (index == 0)
                    pw.TextSpan(
                        text: '${field.value}: ',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, color: accent)),
                  pw.TextSpan(text: paragraph),
                ],
              )))));
        }
      }
      blocks.add(_Block(pw.SizedBox(height: 4)));
    }
  }
  if (credits.isNotEmpty) {
    text('Illustration credits', heading: true, keepNext: true);
    text('Still images shown once; GIFs show first and middle frames.');
    for (final entry in credits.values)
      text(
          '${entry.name} (${entry.id}) - ${entry.json['author']}, ${entry.json['license']}.\nSource: ${entry.json['source']}\nLicense: ${entry.json['licenseUrl']}');
  }
  // Measure and fill each column top-to-bottom before moving to the next.
  // Small breakable paragraphs prevent large instruction fields overflowing.
  final context = pw.Context(document: doc.document).inheritFrom(theme);
  final heights = <double>[];
  for (final block in blocks) {
    block.widget.layout(context,
        pw.BoxConstraints(minWidth: columnWidth, maxWidth: columnWidth));
    heights.add(block.widget.box!.height);
  }
  final pages = <List<List<pw.Widget>>>[];
  var cursor = 0;
  while (cursor < blocks.length) {
    final page = <List<pw.Widget>>[];
    final contentHeight = pageFormat.height - margin * 2 - 62;
    for (var column = 0; column < columns; column++) {
      final children = <pw.Widget>[];
      var used = 0.0;
      while (cursor < blocks.length) {
        var needed = heights[cursor];
        var next = cursor;
        while (blocks[next].keepNext && next + 1 < blocks.length) {
          needed += heights[++next];
        }
        if (used + needed > contentHeight && children.isNotEmpty) break;
        if (heights[cursor] > contentHeight)
          throw StateError(
              'Instruction paragraph is too large for the selected layout.');
        children.add(blocks[cursor].widget);
        used += heights[cursor++];
      }
      page.add(children);
    }
    pages.add(page);
  }
  if (pages.isEmpty) pages.add(List.generate(columns, (_) => <pw.Widget>[]));
  for (final (index, page) in pages.indexed) {
    doc.addPage(pw.Page(
      pageFormat: pageFormat,
      margin: const pw.EdgeInsets.all(margin),
      theme: theme,
      build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.SizedBox(
                height: 42,
                child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(_printText(workout.title),
                          maxLines: 1,
                          style: pw.TextStyle(
                              fontSize: 13,
                              fontWeight: pw.FontWeight.bold,
                              color: accent)),
                      pw.Text(
                          '${workout.sets.length} sets | ${Utils.formatSeconds(workout.duration)} total | $columns column(s)',
                          style: const pw.TextStyle(fontSize: 8)),
                    ])),
            pw.Expanded(
                child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                  for (final (column, children) in page.indexed) ...[
                    if (column > 0) pw.SizedBox(width: gap),
                    pw.SizedBox(
                        width: columnWidth,
                        child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                            children: children)),
                  ],
                ])),
            pw.SizedBox(
                height: 20,
                child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('fitness with TechNikh',
                          style: const pw.TextStyle(
                              fontSize: 7, color: PdfColors.grey600)),
                      pw.Text('${index + 1} / ${pages.length}',
                          style: const pw.TextStyle(
                              fontSize: 7, color: PdfColors.grey600)),
                    ])),
          ]),
    ));
  }
  return doc.save();
}

Future<void> exportWorkoutPdf(Workout workout, {int columns = 2}) async =>
    downloadBinaryFile(
      '${Utils.removeSpecialChar(workout.title)}-${columns}col.pdf',
      await buildWorkoutPdf(workout, columns: columns),
      'application/pdf',
    );
