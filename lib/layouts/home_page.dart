import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:just_another_workout_timer/layouts/pantry_item1.dart';
import 'package:just_another_workout_timer/layouts/product_item_screen.dart';
import 'package:just_another_workout_timer/layouts/workout_runner.dart';

import '../generated/l10n.dart';
import '../utils/default_workouts.dart';
import 'default_workouts_page.dart';
import '../utils/storage_helper.dart';
import '../utils/utils.dart';
import '../utils/workout.dart';
import '../utils/workout_pdf.dart';
import '../widgets/pdf_export_options.dart';
import 'settings_page.dart';
import 'exercise_library_page.dart';
import 'workout_import_dialog.dart';
import 'workout_builder.dart';

/// Main screen
class HomePage extends StatefulWidget {
  final DefaultWorkoutLibrary? library;
  const HomePage({super.key, this.library});

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  List<Workout> workouts = [];
  DefaultWorkoutLibrary? _library;
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWorkouts();
    });
  }

  /// Offer the default library once on a fresh installation, then load only
  /// enabled defaults alongside personal/imported workouts.
  Future<void> _loadWorkouts() async {
    try {
      final library = widget.library ?? await DefaultWorkoutLibrary.open();
      _library = library;
      var saved = await library.read();
      if (await library.upgradeStoredInstructions(saved))
        saved = await library.read();
      if (!mounted) return;
      if (library.shouldOfferSetup(saved)) {
        await Navigator.of(context).push<bool>(MaterialPageRoute(
            builder: (_) =>
                DefaultWorkoutsPage(firstRun: true, library: library)));
        saved = await library.read();
      } else if (!library.setupComplete) {
        // Upgrades retain the existing library without injecting templates.
        await library.finishSetup();
      }
      if (!mounted) return;
      workouts = saved.where(DefaultWorkoutLibrary.isVisible).toList();
      await _saveSorting();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = null;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          _loading = false;
          _loadError = 'Could not load workouts. Please try again.';
        });
    }
  }

  Future<void> _saveSorting() async {
    for (final workout in workouts.asMap().entries) {
      workout.value.position = workout.key;
      await _library!.save(workout.value);
    }
  }

  Future<void> _manageDefaults() async {
    await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => DefaultWorkoutsPage(library: _library)));
    if (mounted) await _loadWorkouts();
  }

  /// aks user if they want to delete a workout
  _showDeleteDialog(BuildContext context, Workout workout) {
    final isDefault = workout.defaultWorkoutId != null;
    // set up the buttons
    Widget cancelButton = TextButton(
      child: Text(S.of(context).cancel),
      onPressed: () {
        Navigator.of(context).pop();
      },
    );
    Widget continueButton = TextButton(
      child: Text(isDefault ? 'Disable' : S.of(context).delete),
      onPressed: () async {
        if (isDefault) {
          workout.defaultEnabled = false;
          await _library!.save(workout);
        } else {
          await deleteWorkout(workout.title);
        }
        if (!context.mounted) return;
        Navigator.of(context).pop();
        await _loadWorkouts();
      },
    );
    // set up the AlertDialog
    var alert = AlertDialog(
      title:
          Text(isDefault ? 'Disable default workout?' : S.of(context).delete),
      content: Text(isDefault
          ? 'Hide “${workout.title}” from your list? Your edits are kept. Enable it again in Default workouts.'
          : S.of(context).deleteConfirmation(workout.title)),
      actions: [
        cancelButton,
        continueButton,
      ],
    );
    // show the dialog
    showDialog(
      context: context,
      builder: (context) => alert,
    );
  }

  Widget _buildWorkoutList() => ReorderableListView(
        onReorder: (oldIndex, newIndex) {
          if (oldIndex < newIndex) {
            newIndex -= 1;
          }
          setState(() {
            var workout = workouts.removeAt(oldIndex);
            workouts.insert(newIndex, workout);
          });
          _saveSorting();
        },
        children: workouts.map(_buildWorkoutItem).toList(),
      );

  Widget _buildWorkoutItem(Workout workout) => Card(
        key: Key(workout.toJson().toString()),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ReorderableDragStartListener(
                index: workout.position,
                child: const Icon(Icons.drag_handle),
              ),
            ),
            Expanded(
              child: ListTile(
                title: Text(workout.title),
                subtitle: Text(
                  S
                      .of(context)
                      .durationWithTime(Utils.formatSeconds(workout.duration)),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: S.of(context).editWorkout,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        BuilderPage(workout: workout, newWorkout: false),
                  ),
                ).then((value) => _loadWorkouts());
              },
            ),
            IconButton(
              icon: const Icon(Icons.play_circle_fill),
              tooltip: S.of(context).startWorkout,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => WorkoutPage(
                      workout: workout,
                    ),
                  ),
                ).then((value) => _loadWorkouts());
              },
            ),
            IconButton(
              icon: Icon(workout.defaultWorkoutId != null
                  ? Icons.visibility_off
                  : Icons.delete),
              tooltip: workout.defaultWorkoutId != null
                  ? 'Disable default workout'
                  : S.of(context).deleteWorkout,
              onPressed: () {
                _showDeleteDialog(context, workout);
              },
            ),
            PopupMenuButton<String>(
              tooltip: 'Export workout',
              icon: const Icon(Icons.share),
              itemBuilder: (_) => [
                const PopupMenuItem(
                    value: 'pdf', child: Text('Download full workout as PDF')),
                const PopupMenuItem(
                    value: 'json', child: Text('Download JSON')),
                const PopupMenuItem(
                    value: 'share', child: Text('Share workout')),
              ],
              onSelected: (format) async {
                try {
                  if (format == 'pdf') {
                    final columns = await showPdfExportOptions(context);
                    if (columns != null)
                      await exportWorkoutPdf(workout, columns: columns);
                  } else if (format == 'json') {
                    await exportWorkout(workout.title);
                  } else {
                    await shareWorkout(workout.title);
                  }
                } catch (_) {
                  if (context.mounted)
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Could not export the workout. Please try again.')),
                    );
                }
              },
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(S.of(context).workouts),
          actions: [
            IconButton(
                icon: const Icon(Icons.playlist_add),
                tooltip: 'Quick workout / Exercise library',
                onPressed: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ExerciseLibraryPage()));
                  if (mounted) await _loadWorkouts();
                }),
            IconButton(
                icon: const Icon(Icons.checklist),
                tooltip: 'Default workouts',
                onPressed: _manageDefaults),
            IconButton(
              onPressed: () async {
                final count = await showWorkoutImport(context);
                if (count == null || !mounted) return;
                _loadWorkouts();
                if (!context.mounted) return;
                Fluttertoast.showToast(
                  msg: S.of(context).importedCount(count),
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.CENTER,
                );
              },
              icon: const Icon(Icons.upload_file),
              tooltip: S.of(context).import,
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsPage(),
                  ),
                ).then((value) => _loadWorkouts());
              },
            ),
          ],
        ),
        drawer: Drawer(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const DrawerHeader(
                decoration: BoxDecoration(
                  color: Colors.blue,
                ),
                child: Text(
                  'Menu',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.kitchen),
                title: Text('Pantry Items'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PantryItemScreen(),
                    ),
                  );
                },
              ),
              // ListTile(
              //   leading: Icon(Icons.kitchen),
              //   title: Text('Pantry Items'),
              //   onTap: () {
              //     Navigator.push(
              //       context,
              //       MaterialPageRoute(
              //         builder: (context) => const PantryItemScreen(),
              //       ),
              //     );
              //   },
              // ),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_loadError!),
                    TextButton(
                        onPressed: _loadWorkouts, child: const Text('Retry')),
                  ]))
                : workouts.isEmpty
                    ? Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text('No workouts enabled yet.'),
                        TextButton(
                            onPressed: _manageDefaults,
                            child: const Text('Choose default workouts')),
                        const Text('Or add or import your own workout.'),
                      ]))
                    : _buildWorkoutList(),
        floatingActionButton: FloatingActionButton(
          heroTag: 'mainFAB',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BuilderPage(
                  workout: Workout(),
                  newWorkout: true,
                ),
              ),
            ).then((value) => _loadWorkouts());
          },
          tooltip: S.of(context).addWorkout,
          child: const Icon(Icons.add),
        ),
      );
}
