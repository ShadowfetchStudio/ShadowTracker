"""Check the intended ShadowTracker build independently of signature validation."""
import argparse
import os
from pathlib import Path
import plistlib
from xml.parsers.expat import ExpatError


def verify_bundle(app, *, previous=False):
    build = '4' if previous else os.environ.get('SHADOWTRACKER_EXPECTED_BUILD', '7')
    if not previous and build not in ('6', '7'):
        raise SystemExit('SHADOWTRACKER_EXPECTED_BUILD must be 6 or 7')
    version = '1.3.0' if previous else '1.4.0'
    expected = {
        'CFBundleIdentifier': 'com.shadowfetch.shadowtracker',
        'CFBundleShortVersionString': version,
        'CFBundleVersion': build,
    }
    try:
        info = plistlib.loads((app / 'Contents/Info.plist').read_bytes())
    except (OSError, ValueError, plistlib.InvalidFileException, ExpatError) as error:
        raise SystemExit(f'Cannot read {app.name} metadata: {error}') from error
    if not isinstance(info, dict):
        raise SystemExit('Expected a dictionary in Info.plist')
    for key, value in expected.items():
        if info.get(key) != value:
            raise SystemExit(f'{app.name} requires {key} = {value}')
    print(f'Checked ShadowTracker {version} build {build}', flush=True)
    return build


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('app', type=Path)
    parser.add_argument('--previous', action='store_true')
    args = parser.parse_args()
    verify_bundle(args.app, previous=args.previous)
