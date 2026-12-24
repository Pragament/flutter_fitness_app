#!/usr/bin/env bash
set -euo pipefail
flutter pub get
# Older dart_pubspec_licenses releases expect Flutter's legacy version file.
# A local temporary SDK view avoids modifying the installed SDK.
dart run intl_utils:generate
dart run build_runner build --delete-conflicting-outputs
python3 tool/generate_licenses.py
