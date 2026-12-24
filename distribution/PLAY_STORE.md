# Android distribution

## Identity

- Public name: **fitness with TechNikh**
- New Android application ID: **com.pragament.fitnesswithtechnikh**
- Initial version: **1.0.0+1**
- Support/privacy email: **support@pragament.com**
- Website: https://pragament.github.io/flutter_fitness_app/
- Privacy: https://pragament.github.io/flutter_fitness_app/privacy.html

This is a new package, not an update to the upstream app. Android gives it separate local storage: export a backup from your previous app before removing it, then import that backup into this app. Workouts do not migrate automatically across package IDs. Package IDs cannot be changed after creating a Play listing. Verify that this ID is available in your Play Console before first upload. Every subsequent upload needs a larger version code.

## Signing and local build

A locally generated upload key is stored in `android/.signing/upload-keystore.jks`; its configuration is `android/key.properties`. Both are excluded from Git. Back up both securely outside this machine before your first upload. Never publish the key, its passwords or a backup containing them.

For another machine, restore your backed-up key and configure `android/key.properties` using `android/key.properties.example`. `storeFile` may be an absolute path. Alternatively set `ANDROID_KEYSTORE_PATH`, `ANDROID_KEY_ALIAS`, `ANDROID_KEYSTORE_PASSWORD` and `ANDROID_KEY_PASSWORD`. Do not generate a replacement key for an already published app without following Play’s upload-key reset procedure.

```sh
bash tool/generate.sh
dart run test/workout_import_check.dart
flutter test
flutter build appbundle --release --build-number 1
jarsigner -verify build/app/outputs/bundle/release/app-release.aab
python3 tool/check_android_bundle.py build/app/outputs/bundle/release/app-release.aab --require-signature
```

Output: `build/app/outputs/bundle/release/app-release.aab`. Archive the matching `build/app/outputs/mapping/release/mapping.txt` if generated. The checker validates 64-bit ELF segment alignment; it does not replace a real 16 KB emulator/device installation and playback test or bundletool-generated APK verification.

A debug build is not a store artifact. Unsigned release verification can be requested explicitly with Gradle property `verifyUnsignedRelease`; never upload that artifact. Releases otherwise require signing.

## GitHub Actions

CI generates metadata, runs tests, builds an ARM64 debug APK and the web app. The **Signed Play Store bundle** workflow runs manually with a positive version code and uses the `play-store` GitHub environment.

Before using that workflow, create the environment and add these environment secrets through your trusted GitHub settings interface:

| Secret | Value |
|---|---|
| `ANDROID_UPLOAD_KEYSTORE_BASE64` | Base64 encoding of the backed-up upload keystore |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Upload key alias (`upload` for the locally generated key) |
| `ANDROID_KEY_PASSWORD` | Key password |

The local key is not uploaded automatically. Restrict environment access to trusted branches/reviewers. The workflow produces a signed bundle and mapping artifact; it does not publish to Play automatically. GitHub artifacts expire, so retain your own release archive.

## Play Console checklist

- Create the new app and enroll in Play App Signing. Keep the upload key backed up.
- Upload the signed AAB to internal testing first. Check target SDK and native-library/page-size reports, then install from Play on supported Android devices.
- Test import preview, existing backups, TTS missing/online/offline voices, six instruction choices, subtitles, orientation changes, rest/no-GIF exercises, PDFs, camera denial and confirmed barcode lookup. Test TV mirroring on compatible hardware.
- Use [STORE_LISTING.md](STORE_LISTING.md), support email and live privacy URL. Capture fresh screenshots with generic sample workouts; do not use private medical workouts or debug/error screenshots. Supply a 512×512 icon and 1024×500 feature graphic in Play’s accepted formats.
- Complete App access (no login), Ads (no app ads), content rating, target audience and the Health apps declaration. This app provides physical-activity/fitness tools; it is not a medical device. Keep the disclaimer in the listing.
- Review [DATA_SAFETY.md](DATA_SAFETY.md) against the exact bundle and current SDK disclosures. Do not select “no data collected” without reviewing ML Kit, online barcode/catalog requests and speech engines. Confirm actual provider retention and server logs.
- Complete developer identity/contact verification and any required closed-testing period shown for your account. Complete any territory-specific disclosures before choosing distribution countries.
- Verify the public website/privacy URL on a phone without logging in. Complete testing, release notes, pricing/countries and rollout review in Play Console.

Preparing an AAB and repository does not complete Play Console forms or constitute Google approval. Current requirements: [target API levels](https://support.google.com/googleplay/android-developer/answer/11926878), [health apps](https://support.google.com/googleplay/android-developer/answer/14738291), [user data policy](https://support.google.com/googleplay/android-developer/answer/10144311), [16 KB page sizes](https://developer.android.com/guide/practices/page-sizes).
