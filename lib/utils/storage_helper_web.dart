import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'dart:html' as html;
import 'package:hive/hive.dart';
import 'utils.dart';
import 'workout.dart';

Future<Box<String>> get _box => Hive.openBox<String>('workouts_web');
Future<String> get localPath async => '';
Future<void> writeWorkout(Workout workout, {bool fixDuplicates = false}) async {
  if (fixDuplicates) {
    final title = workout.title;
    var counter = 2;
    while (await workoutExists(workout.title)) {
      workout.title = '$title(${counter++})';
    }
  }
  await (await _box).put(
      Utils.removeSpecialChar(workout.title), jsonEncode(workout.toJson()));
}

Future<bool> workoutExists(String title) async =>
    (await _box).containsKey(Utils.removeSpecialChar(title));
Future<Workout> loadWorkout({String? title}) async => Workout.fromJson(
    jsonDecode((await _box).get(Utils.removeSpecialChar(title!))!));
Future<void> deleteWorkout(String title) async =>
    (await _box).delete(Utils.removeSpecialChar(title));
Future<List<Workout>> getAllWorkouts() async => Utils.sortWorkouts(
    (await _box).values.map((v) => Workout.fromJson(jsonDecode(v))).toList());
Future<void> createBackup() async {
  final box = await Hive.openBox<String>('workouts_backup_web');
  await box.put(
      'backup', jsonEncode(Backup(workouts: await getAllWorkouts()).toJson()));
}

void _download(String name, String data) {
  final url =
      html.Url.createObjectUrlFromBlob(html.Blob([data], 'application/json'));
  html.AnchorElement(href: url)
    ..download = name
    ..click();
  html.Url.revokeObjectUrl(url);
}

Future<void> exportWorkout(String title) async => _download(
    '${Utils.removeSpecialChar(title)}.json',
    jsonEncode(Backup(workouts: [await loadWorkout(title: title)]).toJson()));
Future<void> shareWorkout(String title) => exportWorkout(title);
Future<void> exportAllWorkouts() async => _download('Backup.json',
    jsonEncode(Backup(workouts: await getAllWorkouts()).toJson()));
Future<String?> pickFile() async {
  final input = html.FileUploadInputElement()..accept = '.json';
  final result = Completer<String?>();
  input.onChange.first.then((_) async {
    if (input.files?.isEmpty ?? true) {
      result.complete(null);
      return;
    }
    final reader = html.FileReader()..readAsText(input.files!.first);
    await reader.onLoad.first;
    result.complete(reader.result as String);
  });
  input.addEventListener('cancel', (_) {
    if (!result.isCompleted) result.complete(null);
  });
  input.click();
  return result.future;
}

Future<String?> readWorkoutImport() => pickFile();
Future<void> downloadWorkoutTemplate(String contents) async =>
    _download('workout-template.json', contents);

Future<void> downloadJsonFile(String fileName, String contents) async =>
    _download(fileName, contents);

Future<void> downloadBinaryFile(
    String fileName, Uint8List data, String mimeType) async {
  final url = html.Url.createObjectUrlFromBlob(html.Blob([data], mimeType));
  html.AnchorElement(href: url)
    ..download = fileName
    ..click();
  Future<void>.delayed(
      const Duration(seconds: 1), () => html.Url.revokeObjectUrl(url));
}
