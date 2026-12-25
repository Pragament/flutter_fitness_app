import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../utils/workout.dart';
import 'utils.dart';

Future<String> get localPath async {
  final directory = await getExternalStorageDirectory();
  await Directory('${directory!.path}/workouts').create();

  return directory.path;
}

Future<File> _loadWorkoutFile(String title) async {
  final path = await localPath;
  return File('$path/workouts/${Utils.removeSpecialChar(title)}.json');
}

Future<void> exportWorkout(String title) async {
  var workout = await loadWorkout(title: title);
  var backup = Backup(workouts: [workout]);
  final params = SaveFileDialogParams(
    data: Uint8List.fromList(jsonEncode(backup.toJson()).codeUnits),
    fileName: '${Utils.removeSpecialChar(title)}.json',
  );
  await FlutterFileDialog.saveFile(params: params);
}

Future<void> shareWorkout(String title) async {
  final path = await localPath;
  Share.shareXFiles(
    [XFile('$path/workouts/${Utils.removeSpecialChar(title)}.json')],
    text: title,
  );
}

Future<void> exportAllWorkouts() async {
  var backup = Backup(workouts: await getAllWorkouts());
  final params = SaveFileDialogParams(
    data: Uint8List.fromList(jsonEncode(backup.toJson()).codeUnits),
    fileName: 'Backup.json',
  );
  await FlutterFileDialog.saveFile(params: params);
}

Future<String?> pickFile() async {
  const params = OpenFileDialogParams(
    dialogType: OpenFileDialogType.document,
    fileExtensionsFilter: ['json'],
    allowEditing: false,
  );
  return FlutterFileDialog.pickFile(params: params);
}

Future<String?> readWorkoutImport() async {
  final path = await pickFile();
  if (path == null || path.isEmpty) return null;
  return utf8.decode(await File(path).readAsBytes(), allowMalformed: true);
}

Future<void> downloadWorkoutTemplate(String contents) async {
  await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
    data: Uint8List.fromList(utf8.encode(contents)),
    fileName: 'workout-template.json',
  ));
}

Future<void> writeWorkout(Workout workout, {bool fixDuplicates = false}) async {
  if (fixDuplicates) {
    var counter = 2;
    var newTitle = workout.title;

    while (await workoutExists(newTitle)) {
      newTitle = '${workout.title}($counter)';
      counter++;
    }
    workout.title = newTitle;
  }

  final file = await _loadWorkoutFile(workout.title);

  await file.writeAsString(jsonEncode(workout.toJson()), flush: true);
}

Future<bool> workoutExists(String title) async {
  final file = await _loadWorkoutFile(title);
  return file.exists();
}

Future<Workout> loadWorkout({String? title, File? workoutFile}) async {
  final file = workoutFile ?? await _loadWorkoutFile(title!);
  var contents = await file.readAsString();

  return Workout.fromJson(jsonDecode(contents));
}

Future<void> deleteWorkout(String title) async {
  try {
    final file = await _loadWorkoutFile(title);
    await file.delete();
    // ignore: empty_catches
  } on Exception {}
}

Future<void> createBackup() async {
  final path = await localPath;

  var dir = Directory('$path/workouts');
  var dirbak = Directory('$path/backup');
  try {
    dirbak.deleteSync();
  } on Exception catch (_) {}
  dirbak.createSync();

  Utils.copyDirectory(dir, dirbak);
  var backup = Backup(workouts: await getAllWorkouts());
  var backupfile = File('${dirbak.path}/backup.json');
  backupfile.writeAsBytesSync(
    Uint8List.fromList(jsonEncode(backup.toJson()).codeUnits),
  );
}

Future<List<Workout>> getAllWorkouts() async {
  final path = await localPath;

  var dir = Directory('$path/workouts');
  var titles = dir
      .listSync()
      .map((e) => e.path.split("/").last.split(".").first)
      .toList();
  var list =
      (await Future.wait(titles.map((t) async => await loadWorkout(title: t))));
  return Utils.sortWorkouts(list);
}

Future<void> downloadJsonFile(String fileName, String contents) async {
  await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
    data: Uint8List.fromList(utf8.encode(contents)),
    fileName: fileName,
  ));
}

Future<void> downloadBinaryFile(
    String fileName, Uint8List data, String mimeType) async {
  await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(data: data, fileName: fileName));
}
