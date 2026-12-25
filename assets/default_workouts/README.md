# Built-in default workouts

`catalog.json` contains the supplied general L4–L5 physiotherapy exercise list as four editable templates: complete, prone, side-lying (both sides) and supine. It is an exercise-list conversion, not a newly prescribed rehabilitation protocol. The source's clearance requirement and shared precautions are retained once per workout in notes.

The user selected 30-second exercise windows followed by 5-second rests. Suggested **5–10 repetitions, 1–2 sets and 3–5-second muscle-contraction holds** are displayed prominently as guidance, rather than converted into automatic repetition/hold playback. A timer set initially runs once; its repeat count and durations remain editable. Left/right side labels mean the side the person lies on.

The complete template has 7 prone, 10 side-lying and 11 supine exercise windows. Each exercise is followed by a rest. Movement demos use position-matched GIFs; diaphragmatic breathing uses a clearly labelled anatomical illustration. Glute bridges select randomly between two demos; seated ankle examples are intentionally omitted from lying exercises.

Fresh installs show the selection screen with all templates checked. Saved selections survive restarting, including an all-disabled choice. Disabled templates retain edits. Existing users are not automatically given extra workouts; they can choose defaults from the workout-screen checklist button or Settings → Default workouts. Personal/imported workouts are independent of the defaults selection. Imported backups become independent editable copies.

Default IDs must remain stable across updates. Template changes do not overwrite existing edited copies. Content version 2 performs a one-time enrichment of missing/unchanged default instruction text; custom movement descriptions, custom notes and all timer/GIF settings are kept. New template definitions appear in the selection screen and start checked when not previously saved. Do not change IDs to force an update of user data.

## Exercise instructions

Each movement has position-specific setup, steps, form cues and common mistakes. Sets-and-reps fields explain how to count that movement rather than repeating the shared dose. Optional progression fields are present only where a movement-specific technique progression is provided. Passive positions and rest periods are not padded with generic progressions or duplicated precautions. See INSTRUCTION-SOURCES.md for source context and technique references.

In the workout editor, **Bulk edit exercises** can update active exercise durations and/or the timer repeat count of every set. Rest durations are excluded unless explicitly included. A preview shows affected counts and the resulting duration; applying does not save until the workout is saved. These repeat counts control playback of whole sets, separately from the written physical-repetition/hold guidance.
