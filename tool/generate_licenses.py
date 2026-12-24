#!/usr/bin/env python3
"""Generate dependency licenses without editing the installed Flutter SDK."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
from urllib.parse import unquote, urlparse

root = Path(__file__).resolve().parents[1]
config = json.loads((root / '.dart_tool/package_config.json').read_text())
flutter = next(package for package in config['packages'] if package['name'] == 'flutter')
flutter_package = Path(unquote(urlparse(flutter['rootUri']).path))
sdk = flutter_package.parents[1]
version = json.loads((sdk / 'bin/cache/flutter.version.json').read_text())['flutterVersion']
generator = next(package for package in config['packages'] if package['name'] == 'flutter_oss_licenses')
generator_root = Path(unquote(urlparse(generator['rootUri']).path))
with tempfile.TemporaryDirectory(prefix='workout-licenses-') as temp:
    view = Path(temp)
    (view / 'packages').symlink_to(sdk / 'packages', target_is_directory=True)
    (view / 'bin').symlink_to(sdk / 'bin', target_is_directory=True)
    (view / 'LICENSE').symlink_to(sdk / 'LICENSE')
    (view / 'version').write_text(version)
    output = view / 'oss_licenses.dart'
    env = dict(os.environ, FLUTTER_ROOT=str(view))
    subprocess.run([str(sdk / 'bin/cache/dart-sdk/bin/dart'),
                    '--packages=' + str(root / '.dart_tool/package_config.json'),
                    str(generator_root / 'bin/generate.dart'), '--output', str(output)],
                   cwd=root, env=env, check=True)
    if not output.exists() or 'allDependencies' not in output.read_text():
        raise SystemExit('License generation failed; no valid output was produced.')
    (root / 'lib/oss_licenses.dart').write_bytes(output.read_bytes())
