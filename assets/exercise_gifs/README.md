# Bundled exercise GIFs

These Flutter assets are packaged into the Android APK and work offline.

Open Exercises Dataset by Laurent Wu: https://github.com/laurentwu/open-exercises-dataset
Data and animations licensed under CC BY 4.0: https://creativecommons.org/licenses/by/4.0/
GIF files are bundled without modification. Catalog descriptions are app-specific summaries.
See LICENSE-CC-BY-4.0.txt and each catalog entry for sources and attribution.

Use `gifId` on an exercise to reference the matching `id` in catalog.json.
For example: {"name":"Glute bridge","duration":30,"gifId":"glute-bridge"}.
Omit gifId if there is no exact movement match. A demonstration is not a clinical prescription.

To add a GIF, place the licensed .gif in this directory and add a unique ID,
name, fileName, description, author, source, sourceUrl, license, licenseUrl,
and modified flag to catalog.json. Rebuild the app to bundle new assets.
The import screen downloads this same catalog, so its IDs stay in sync.
