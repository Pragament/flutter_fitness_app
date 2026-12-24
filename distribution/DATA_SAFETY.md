# Data flow review for the Play Console owner

Reviewed for the new Android package `com.pragament.fitnesswithtechnikh`. This is an engineering inventory, not a completed Play Data safety submission. Review the exact release, your hosting providers and current Google guidance before answering declarations.

| Feature | Data and destination | Purpose / user control |
|---|---|---|
| Workout library, preferences, pantry entries | Local app storage | Core functionality; clear storage/uninstall. No automatic Pragament workout cloud account. |
| Barcode camera | Frames processed locally by bundled Google ML Kit via `mobile_scanner` | Optional barcode reading; camera permission required only for scanning. Images and decoded content are not uploaded to Google by ML Kit. |
| ML Kit operational metrics | Google: device/app information, per-installation IDs, performance/diagnostics, API configuration and input/output sizes | SDK diagnostics and usage analytics. Local image processing does not mean no SDK data transmission. See linked Google disclosure. |
| Confirmed barcode lookup | Barcode in HTTPS URL path, IP and ordinary network metadata to `expressjs-api-barcode-random.onrender.com` and its hosting provider | Product lookup after confirmation; barcode URLs can appear in server logs. Returned images may load from other hosts. |
| Pantry catalog/images | HTTPS requests to `staticapis.pragament.com`; IP/request metadata | Catalog and images, local cache. Review hosting logs/retention. |
| System TTS | Exercise names and selected instructions passed to the user’s speech engine; online engines may contact their provider | Optional speech; review device/engine terms and use an offline voice if desired. |
| Export/share and AI tools | JSON/PDF to destination chosen by user; AI prompt only copied locally | User-initiated; the app does not call an AI model API. Shared workouts can contain user-entered health information. |
| TV mirroring | Visible screen/audio to system-selected receiver | User initiated through Android settings. |
| Support email | Email address, message and attachments to support mailbox/provider | Respond to requests; deletion requests by email, subject to necessary legal retention. |

No app accounts, advertising SDKs, subscriptions or separate Pragament analytics SDK are implemented. Android backup is disabled. Local workout contents are not automatically transmitted to Pragament.

Potential Play categories to assess include **Device or other IDs**, **App info and performance** (diagnostics and other performance data), and **App activity** for SDK events or submitted barcode interactions, as applicable. User-entered fitness data stays local unless users deliberately share it; evaluate user-initiated transfer exceptions against the official instructions. Network IP processing is not automatically a location declaration: determine whether any provider uses it to infer location. Do not infer “not collected,” “not shared,” ephemeral processing, optionality or retention from this table alone. Confirm these with actual provider behavior and Play’s definitions.

References: [Google ML Kit disclosure](https://developers.google.com/ml-kit/android-data-disclosure), [ML Kit terms](https://developers.google.com/ml-kit/terms), [Play Data safety guidance](https://support.google.com/googleplay/android-developer/answer/10787469). Google’s disclosure covers its latest SDKs; this app currently resolves bundled barcode scanning 17.3.0 through mobile_scanner 6.0.11. Recheck on dependency changes.

The published privacy policy is [docs/privacy.html](../docs/privacy.html). Update both policy and declarations whenever data flows or providers change. Verify barcode-service operator retention and hosting access logs before production rollout; no unsupported promise of immediate third-party log deletion is made.
