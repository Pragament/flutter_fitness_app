# fitness with TechNikh

A configurable Flutter workout timer by Pragament. Create timed workouts with repeated sets, rest periods, optional exercise GIFs and movement instructions. Follow spoken instructions and customizable subtitles, use landscape fullscreen or Android screen mirroring, and export compact PDFs.

[App website](https://pragament.github.io/flutter_fitness_app/) · [Privacy policy](https://pragament.github.io/flutter_fitness_app/privacy.html) · [Support](mailto:support@pragament.com)

## Features

- Fresh-install default-workout checklist, with all templates enabled initially and persistent enable/disable controls. Includes the supplied L4–L5 exercise list as complete, prone, side-lying and supine templates; see [template details](assets/default_workouts/README.md). Suggested reps/holds remain visible separately from editable timers.

- Bulk duration and timer set-repeat editing with a preview and optional rest-period inclusion.
- Workout editor, local storage, backups and JSON import with a preview before saving.
- Downloadable JSON template, image/GIF catalog and copyable AI prompt; exercise names limited to 30 characters.
- Multiple selectable GIF variants per exercise (`gifIds`), with a random available demo per visit and legacy `gifId` support.
- Optional Setup, Steps, Form cues, Common mistakes, Sets and reps, and Making it harder sections. Expand or collapse all; collapsed by default.
- Automatic instruction playback with multiple selections. TTS availability depends on installed engines and voices.
- Subtitle position, foreground/background colors, size, font and bold settings.
- Portrait and landscape playback, licensed bundled GIFs, Android system screen mirroring.
- PDF export with 1–3 columns and first/middle GIF frames.
- Optional pantry and barcode product lookup, with confirmation before sending a scanned barcode online.

Workout planning and playback work locally. Online product services, some system voices and mirroring have their own network requirements. See the privacy policy for data flows and SDK diagnostics.

## Development

Use Flutter **3.47.9**, Java 21 for Gradle, Android SDK 36 and NDK 28.2.13676358. Dart package imports retain the upstream name `just_another_workout_timer`; the new Android application ID is `com.pragament.fitnesswithtechnikh`.

```sh
bash tool/generate.sh
dart run test/workout_import_check.dart
flutter test
flutter run
# Web preview
flutter run -d chrome
```

`tool/generate.sh` resolves dependencies and generates localizations, serializers and dependency licenses. Its license helper uses a temporary SDK view for compatibility with modern Flutter; it does not edit your SDK.

```sh
flutter build web --release --no-wasm-dry-run
# Configure upload signing before building a release:
flutter build appbundle --release
python3 tool/check_android_bundle.py build/app/outputs/bundle/release/app-release.aab --require-signature
```

Debug builds use the `.debug` package suffix. Release builds fail if upload signing is absent; they never fall back to a debug signing key. [Release instructions and Play Console checklist](distribution/PLAY_STORE.md), [store listing](distribution/STORE_LISTING.md), and [data flow review](distribution/DATA_SAFETY.md).

## Website

`docs/` is a standalone static website for GitHub Pages, published from the `dev` branch’s `/docs` directory. It has no build step, external fonts or analytics scripts. Preview with `python3 -m http.server 8081 --directory docs`.

## License and credits

App source is licensed under **GNU AGPL-3.0**, as provided in [LICENSE](LICENSE). This project builds on [Just Another Workout Timer](https://github.com/blockbasti/just_another_workout_timer) by blockbasti and its contributors. The Dart package name and existing attribution are retained.

Most exercise GIFs: Laurent Wu’s [Open Exercises Dataset](https://github.com/laurentwu/open-exercises-dataset), **CC BY 4.0**. The additional breathing illustration is John Pierce / CC0; the CDC bridge animation is public domain. [Additional source notices](assets/exercise_gifs/ADDITIONAL-SOURCES.md). Per-file attribution is in [the catalog](assets/exercise_gifs/catalog.json). Noto Sans fonts use **SIL OFL 1.1**. Third-party dependency notices appear in app settings; the vendored Soundpool plugin retains its original license.

This is a general fitness timer, not a medical device. It does not diagnose, treat, cure or prevent medical conditions. Seek qualified medical advice when appropriate.

The exercise catalog supports bundled GIF, JPEG, PNG and WebP assets. The import screen also lists permission-pending NHS standing-image source links separately from selectable media. See [media catalog notes](assets/exercise_gifs/README.md).

### Exercise library and quick workouts

Open **Quick workout / Exercise library** from the workouts toolbar. It combines all built-in workout exercises (including disabled defaults), saved custom workouts and imported exercise libraries. Search or filter by category, tap exercises in workout order, and check their numbered badges. “Selected only” displays that order. Create a workout with editable rest intervals, then review and save in the workout editor. Exact duplicates merge; different instructions, timing or media stay as separate variants. Categories are inferred from position unless explicitly set in exercise details or JSON.

Import/export library JSON from this screen. Imports preview before merging and never alter existing workouts. With selections, export includes those exercises in order; without selections, it exports the full library. [Library JSON template](docs/assets/exercise-library-template.json). Exercise `imageUrl` accepts a direct HTTPS JPG/PNG/WebP/GIF URL; `category` is optional text. Bundled media IDs continue to use `gifId`/`gifIds`. `imageUrl` takes precedence over bundled media when both are set. Online images need internet, can be blocked by the host/browser, and disclose connection information to their hosts. Use media you have permission to use. PDFs include online images when accessible, otherwise a source URL; timers continue without an image.
