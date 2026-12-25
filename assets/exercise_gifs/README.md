# Bundled exercise GIFs

These Flutter assets are packaged into the Android APK and work offline.

Open Exercises Dataset by Laurent Wu: https://github.com/laurentwu/open-exercises-dataset
Laurent Wu data and animations are licensed under CC BY 4.0: https://creativecommons.org/licenses/by/4.0/
Additional Wikimedia animations use CC0 or public-domain status; see ADDITIONAL-SOURCES.md.
GIF files are bundled without modification. Catalog descriptions are app-specific summaries.
See LICENSE-CC-BY-4.0.txt and each catalog entry for sources and attribution.

Use `gifId` on an exercise to reference the matching `id` in catalog.json.
For example: {"name":"Glute bridge","duration":30,"gifId":"glute-bridge"}.
Omit gifId if there is no exact movement match. A demonstration is not a clinical prescription.

To add a GIF, place the licensed .gif in this directory and add a unique ID,
name, fileName, description, author, source, sourceUrl, license, licenseUrl,
and modified flag to catalog.json. Rebuild the app to bundle new assets.
The import screen downloads this same catalog, so its IDs stay in sync.

## Position-specific additions

- `heel-slide`: supine heel slide.
- `supine-pelvic-tilt`: knees-bent supine pelvic tilt.
- `prone-on-elbows`: forearm-supported prone position; the unmodified source asset is named `sphinx-stretch.gif`.
- `ankle-pump`: **seated on the floor**, legs extended.
- `ankle-circle`: **seated in a chair**, one foot raised.

The seated ankle GIFs demonstrate ankle movement, not the same movement in prone,
side-lying or supine positions. Do not automatically assign them to a different
position. A machine leg curl is not a substitute for unweighted prone knee bending;
a bridge march is not a substitute for feet-on-floor supine marching.

There are no bundled matching demonstrations yet for prone lying, position-specific
abdominal bracing or gluteal squeezes, unweighted prone knee bending, prone ankle
pumps, prone hip extension, side-lying hip extension or ankle movements,
a supine-position diaphragmatic breathing demonstration, supine marching, bent-knee fallout, supine ankle
pumps/dorsiflexion, or isolated great-toe extension. Omit `gifId` for these until a
matching asset with verified redistribution rights is available.

## Multiple variants

Use `"gifIds": ["glute-bridge", "glute-bridge-cdc"]` to associate multiple
matching animations. Legacy `gifId` is also supported; if both fields exist,
unique IDs from both are used. `exerciseKey` groups catalog variants of the same
movement. Selecting IDs explicitly controls which variants may play.

The editor supports multiple selection. Playback randomly selects one available
GIF when an exercise is visited and retains it across timer ticks, pauses and
orientation changes. Repeating/revisiting the exercise selects again; random
selection may choose the same variant. Unknown/missing local assets are skipped.
Duplicate IDs do not give a GIF extra weight. PDF exports use the first available
selected GIF (first/middle frames), and list the alternative IDs.

`diaphragmatic-breathing` is an anatomical illustration by John Pierce (CC0),
not a posture demonstration or a breathing-pace guide. `glute-bridge-cdc` is a
public-domain alternate bridge demonstration. See ADDITIONAL-SOURCES.md for
source links, status notices and attribution. Remaining posture-specific gaps
still require suitable licensed assets; a still photograph is not an animation.
