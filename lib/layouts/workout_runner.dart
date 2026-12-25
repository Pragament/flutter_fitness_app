import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui' show FontFeature;
import 'package:just_another_workout_timer/utils/timetable.dart';
import 'package:prefs/prefs.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../generated/l10n.dart';
import '../utils/utils.dart';
import '../utils/workout.dart';
import '../utils/tts_helper.dart';
import '../utils/subtitle_appearance.dart';
import '../widgets/exercise_details.dart';
import '../widgets/tv_cast_button.dart';
import '../widgets/exercise_gif.dart';
import '../widgets/workout_exercise_list.dart';
import '../widgets/instruction_subtitles.dart';
import '../widgets/subtitle_appearance_settings.dart';
import '../widgets/workout_notes.dart';
import '../widgets/workout_guidance.dart';

class WorkoutPage extends StatelessWidget {
  final Workout workout;

  const WorkoutPage({super.key, required this.workout});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (context) => Timetable(context, workout),
        child: Consumer<Timetable>(
          builder: (context, timetable, child) =>
              WorkoutPageContent(workout: workout, timetable: timetable),
        ),
      );
}

/// page to do a workout
class WorkoutPageContent extends StatefulWidget {
  final Workout workout;
  final Timetable timetable;

  const WorkoutPageContent({
    super.key,
    required this.workout,
    required this.timetable,
  });

  @override
  WorkoutPageState createState() => WorkoutPageState();
}

class WorkoutPageState extends State<WorkoutPageContent> {
  late final Workout _workout;
  late final Timetable timetable;

  WorkoutPageState();

  final _detailsController = DetailsExpansionController();
  bool? _landscape;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    if (_landscape == landscape) return;
    _landscape = landscape;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _landscape == landscape) {
        SystemChrome.setEnabledSystemUIMode(
            landscape ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
      }
    });
  }

  void _togglePlayback() {
    if (timetable.isActive) {
      timetable.timerStop();
    } else if (timetable.workoutDone) {
      timetable.resetWorkout();
    } else {
      timetable.timerStart();
    }
  }

  Widget _compactControls() =>
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(
            tooltip: 'Previous exercise',
            onPressed: timetable.isActive ? timetable.skipBackward : null,
            icon: const Icon(Icons.skip_previous)),
        IconButton.filled(
            tooltip: timetable.isActive
                ? 'Pause'
                : timetable.workoutDone
                    ? 'Replay'
                    : 'Play',
            onPressed: _togglePlayback,
            icon: Icon(timetable.isActive
                ? Icons.pause
                : timetable.workoutDone
                    ? Icons.replay
                    : Icons.play_arrow)),
        IconButton(
            tooltip: 'Next exercise',
            onPressed: timetable.isActive ? timetable.skipForward : null,
            icon: const Icon(Icons.skip_next)),
      ]);

  void _showWorkoutDetails() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
          child: FractionallySizedBox(
        heightFactor: 0.9,
        child: AnimatedBuilder(
            animation: timetable,
            builder: (_, __) => ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(_workout.title,
                              style: Theme.of(context).textTheme.titleMedium)),
                      IconButton(
                          tooltip: 'Close details',
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close)),
                    ]),
                    WorkoutGuidance(workout: _workout),
                    WorkoutNotes(notes: _workout.notes),
                    const SubtitleAppearanceSettings(),
                    DetailsExpansionButtons(controller: _detailsController),
                    Text(S.of(context).currentSet,
                        style: Theme.of(context).textTheme.titleMedium),
                    _buildCurrentSetList(timetable.currentSet),
                    if (timetable.nextSet != null) ...[
                      Text(S.of(context).nextSet,
                          style: Theme.of(context).textTheme.titleMedium),
                      _buildNextSetList(timetable.nextSet!),
                    ],
                  ],
                )),
      )),
    );
  }

  Widget _buildLandscape() => SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          final sidebarWidth = (constraints.maxWidth * 0.3).clamp(180.0, 280.0);
          final duration = timetable.currentSecond < 10
              ? 10
              : timetable.currentExercise.duration;
          return Row(key: const ValueKey('landscape-player'), children: [
            SizedBox(
                width: sidebarWidth,
                child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Column(children: [
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                                tooltip: 'Back',
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                icon: const Icon(Icons.arrow_back)),
                            IconButton(
                                tooltip: 'Exercise details',
                                onPressed: _showWorkoutDetails,
                                icon: const Icon(Icons.list_alt)),
                            TvCastButton(onOpenSettings: timetable.timerStop),
                          ]),
                      Expanded(
                          child: SingleChildScrollView(
                              child: Column(children: [
                        Text(
                            S.of(context).setOf(
                                _workout.sets.indexOf(timetable.currentSet) + 1,
                                _workout.sets.length),
                            style: Theme.of(context).textTheme.labelLarge),
                        Text(timetable.currentExercise.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.bold)),
                        FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                                Utils.formatSeconds(timetable.remainingSeconds),
                                style: const TextStyle(
                                    fontSize: 54,
                                    fontWeight: FontWeight.bold,
                                    fontFeatures: [
                                      FontFeature.tabularFigures()
                                    ]))),
                        LinearProgressIndicator(
                            value: duration <= 0
                                ? 0
                                : (timetable.remainingSeconds / duration)
                                    .clamp(0.0, 1.0),
                            minHeight: 4),
                        const SizedBox(height: 6),
                        WorkoutGuidance(workout: _workout, compact: true),
                        if (timetable.nextExercise != null)
                          Text(
                              S
                                  .of(context)
                                  .nextExercise(timetable.nextExercise!.name),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                      ]))),
                      _compactControls(),
                    ]))),
            Expanded(
                child: SizedBox.expand(
              key: const ValueKey('landscape-gif-stage'),
              child: Stack(fit: StackFit.expand, children: [
                if (timetable.currentGifId != null ||
                    (timetable.currentExercise.imageUrl?.isNotEmpty ?? false))
                  ExerciseGif(
                      gifId: timetable.currentGifId,
                      imageUrl: timetable.currentExercise.imageUrl,
                      fill: true)
                else
                  Center(
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.self_improvement, size: 72),
                                  Text(timetable.currentExercise.name,
                                      style: const TextStyle(
                                          fontSize: 42,
                                          fontWeight: FontWeight.bold)),
                                  Text(
                                      Utils.formatSeconds(
                                          timetable.remainingSeconds),
                                      style: const TextStyle(
                                          fontSize: 72,
                                          fontWeight: FontWeight.bold)),
                                ]),
                          ))),
                ValueListenableBuilder<SubtitleAppearance>(
                  valueListenable: SubtitleAppearanceStore.current,
                  builder: (_, appearance, __) => Positioned(
                      left: 8,
                      right: 8,
                      top: appearance.position == 'top' ? 8 : null,
                      bottom: appearance.position == 'bottom' ? 40 : null,
                      child: InstructionSubtitles(
                          exerciseId: timetable.currentExercise.id)),
                ),
              ]),
            )),
          ]);
        }),
      );

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _detailsController.dispose();
    timetable.timerStop(notify: false);
    TTSHelper.stopInstructions();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _workout = widget.workout;
    timetable = widget.timetable;
    if (Prefs.getBool('wakelock', true)) WakelockPlus.enable();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) timetable.buildTimetable();
    });
  }

  Widget _buildCurrentSetList(Set set) => WorkoutExerciseList(
        key: const ValueKey('current-exercise-list'),
        exerciseSet: set,
        activeExercise: timetable.currentExercise,
        expanded: Prefs.getBool('expanded_setlist', false),
        followActive: true,
        itemBuilder: _buildSetItem,
      );

  Widget _buildNextSetList(Set set) => WorkoutExerciseList(
        key: const ValueKey('next-exercise-list'),
        exerciseSet: set,
        activeExercise: null,
        itemBuilder: _buildSetItem,
      );

  Widget _buildSetItem(Exercise exercise, bool active) => Column(
        key: ValueKey(exercise),
        children: [
          ListTile(
            tileColor: active
                ? Theme.of(context).primaryColor
                : Theme.of(context).focusColor,
            title: Text(exercise.name),
            subtitle: Text(
              S
                  .of(context)
                  .durationWithTime(Utils.formatSeconds(exercise.duration)),
            ),
          ),
          ExerciseDetails(exercise: exercise, controller: _detailsController),
        ],
      );

  @override
  Widget build(BuildContext context) {
    if (!timetable.isInitialized) {
      return Container();
    }
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return WillPopScope(
      child: Scaffold(
        appBar: landscape
            ? null
            : AppBar(
                title: Text(_workout.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                actions: [TvCastButton(onOpenSettings: timetable.timerStop)],
                scrolledUnderElevation: 1,
                elevation: 1,
              ),
        bottomNavigationBar: landscape
            ? null
            : BottomAppBar(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // left side of footer
                    Expanded(
                      child: ListTile(
                        title: Text(
                          S.of(context).exerciseOf(
                                timetable.currentSet.exercises.indexOf(
                                      timetable.currentExercise,
                                    ) +
                                    1 +
                                    (timetable.currentReps *
                                        timetable.currentSet.exercises.length),
                                timetable.currentSet.exercises.length *
                                    timetable.currentSet.repetitions,
                              ),
                        ),
                        subtitle: Text(
                          S.of(context).repOf(
                                timetable.currentReps + 1,
                                timetable.currentSet.repetitions,
                              ),
                        ),
                      ),
                    ),
                    // right side of footer
                    Expanded(
                      child: ListTile(
                        title: Text(
                          S.of(context).setOf(
                                _workout.sets.indexOf(timetable.currentSet) + 1,
                                _workout.sets.length,
                              ),
                          textAlign: TextAlign.end,
                        ),
                        subtitle: Text(
                          S.of(context).durationLeft(
                                Utils.formatSeconds(
                                  _workout.duration -
                                      timetable.currentSecond +
                                      10,
                                ),
                                Utils.formatSeconds(_workout.duration + 10),
                              ),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        body: landscape
            ? _buildLandscape()
            : ListView(
                key: const PageStorageKey('workout-body'),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  WorkoutGuidance(workout: _workout),
                  WorkoutNotes(notes: _workout.notes),
                  DetailsExpansionButtons(controller: _detailsController),
                  // top card with current exercise
                  Card(
                    key: const ValueKey('workout-summary'),
                    child: Center(
                      child: Column(
                        children: [
                          Text(
                            '${S.of(context).setIndex(_workout.sets.indexOf(timetable.currentSet) + 1)} - ${Utils.formatSeconds(timetable.remainingSeconds)}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: MediaQuery.orientationOf(context) ==
                                      Orientation.landscape
                                  ? 28
                                  : 48,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          LinearProgressIndicator(
                            value: timetable.remainingSeconds /
                                (timetable.currentSecond < 10
                                    ? 10
                                    : timetable.currentExercise.duration),
                            minHeight: 6,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Theme.of(context).colorScheme.secondary,
                            ),
                          ),
                          Text(
                            timetable.currentExercise.name,
                            style: TextStyle(
                              fontSize: MediaQuery.orientationOf(context) ==
                                      Orientation.landscape
                                  ? 28
                                  : 48,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          timetable.nextExercise != null
                              ? Text(
                                  S.of(context).nextExercise(
                                        timetable.nextExercise?.name ?? '',
                                      ),
                                  style: const TextStyle(fontSize: 24),
                                  textAlign: TextAlign.center,
                                )
                              : Container(),
                        ],
                      ),
                    ),
                  ),

                  if (timetable.currentGifId != null ||
                      (timetable.currentExercise.imageUrl?.isNotEmpty ?? false))
                    Card(
                        key: const ValueKey('current-exercise-gif'),
                        child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: ExerciseGif(
                                gifId: timetable.currentGifId,
                                imageUrl: timetable.currentExercise.imageUrl))),
                  // card with current set
                  Card(
                    key: const ValueKey('current-set-card'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            S.of(context).currentSet,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        _buildCurrentSetList(timetable.currentSet),
                      ],
                    ),
                  ),
                  // card with next set
                  timetable.nextSet != null
                      ? Card(
                          key: const ValueKey('next-set-card'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                title: Text(
                                  S.of(context).nextSet,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: timetable.nextSet != null
                                    ? Text(
                                        S.of(context).countRepetitions(
                                              timetable.nextSet!.repetitions,
                                            ),
                                      )
                                    : null,
                              ),
                              _buildNextSetList(timetable.nextSet!),
                            ],
                          ),
                        )
                      : const Column(),
                ],
              ),
        floatingActionButton: landscape
            ? null
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  FloatingActionButton(
                    heroTag: 'FAB1',
                    mini: true,
                    onPressed:
                        timetable.isActive ? timetable.skipBackward : null,
                    child: const Icon(Icons.skip_previous),
                  ),
                  FloatingActionButton(
                    heroTag: 'mainFAB',
                    elevation: 8,
                    child: Icon(
                      timetable.isActive
                          ? Icons.pause
                          : timetable.workoutDone
                              ? Icons.replay
                              : Icons.play_arrow,
                      size: 32,
                    ),
                    onPressed: _togglePlayback,
                  ),
                  FloatingActionButton(
                    heroTag: 'FAB2',
                    mini: true,
                    onPressed:
                        timetable.isActive ? timetable.skipForward : null,
                    child: const Icon(Icons.skip_next),
                  ),
                ],
              ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      ),
      onWillPop: () async {
        // Just pop if the workout wasn't started yet or is already done
        if (timetable.canQuit) {
          return true;
        }

        final value = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(S.of(context).exitCheck),
            actions: <Widget>[
              TextButton(
                child: Text(S.of(context).no),
                onPressed: () {
                  Navigator.of(context).pop(false);
                },
              ),
              TextButton(
                child: Text(S.of(context).yesExit),
                onPressed: () {
                  Navigator.of(context).pop(true);
                },
              ),
            ],
          ),
        );

        return value == true;
      },
    );
  }
}
