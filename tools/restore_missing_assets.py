#!/usr/bin/env python3
"""Safely restore missing GDevelop assets from official resource URLs.

Only missing files are written. Existing assets and the project JSON are never changed.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import struct
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

ROOT = Path(__file__).resolve().parent.parent
PROJECT = ROOT / 'living world meow - Fresh.json'
MAX_BYTES = 16 * 1024 * 1024
ALLOWED_HOST = 'asset-resources.gdevelop.io'
OLD_REPO = 'https://raw.githubusercontent.com/SarskaMeow/Living-World/main/'
LEGACY_FILES = {
    'assets/CoinPickUp.wav',
    'assets/Bush1.glb',
    'assets/Bush2.glb',
}


def safe_path(relative: str) -> Path:
    if not isinstance(relative, str) or not relative.startswith('assets/'):
        raise ValueError(f'Not a permitted asset path: {relative!r}')
    target = (ROOT / relative).resolve()
    if not target.is_relative_to((ROOT / 'assets').resolve()):
        raise ValueError(f'Asset path escapes assets/: {relative!r}')
    return target


def source_url(asset: dict) -> str:
    path = asset['file']
    src = (asset.get('origin') or {}).get('identifier', '')
    parsed = urllib.parse.urlsplit(src)
    if parsed.scheme == 'https' and parsed.hostname == ALLOWED_HOST:
        escaped = urllib.parse.quote(parsed.path, safe='/%-_.~')
        return urllib.parse.urlunsplit((parsed.scheme, parsed.netloc, escaped, parsed.query, ''))
    if path in LEGACY_FILES:
        return OLD_REPO + urllib.parse.quote(path, safe='/')
    raise ValueError(f'No approved source URL for {path}')


def download(url: str) -> bytes:
    last_exc = None
    for attempt in range(3):
        try:
            request = urllib.request.Request(url, headers={'User-Agent': 'Living-Universe-GDevelop-Asset-Restore/1.0'})
            with urllib.request.urlopen(request, timeout=45) as response:
                result = response.read(MAX_BYTES + 1)
            if len(result) > MAX_BYTES:
                raise ValueError('Asset exceeds download safety limit')
            return result
        except (OSError, urllib.error.URLError, ValueError) as exc:
            last_exc = exc
            if attempt < 2:
                time.sleep(1 + attempt * 2)
    raise RuntimeError(f'Download failed after three attempts: {last_exc}')


def validate(path: Path, data: bytes) -> None:
    suffix = path.suffix.lower()
    if suffix == '.glb':
        good = len(data) >= 12 and data[:4] == b'glTF' and struct.unpack_from('<I', data, 8)[0] == len(data)
    elif suffix == '.png':
        good = data.startswith(b'\x89PNG\r\n\x1a\n')
    elif suffix in ('.jpg', '.jpeg'):
        good = data.startswith(b'\xff\xd8\xff')
    elif suffix == '.wav':
        good = len(data) >= 12 and data[:4] == b'RIFF' and data[8:12] == b'WAVE'
    else:
        raise ValueError(f'Unsupported file extension: {suffix}')
    if not good:
        raise ValueError(f'Invalid {suffix} file data for {path.name}')


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('--check-only', action='store_true')
    args = parser.parse_args()

    data = json.loads(PROJECT.read_text(encoding='utf-8'))
    resources = data['resources']['resources']
    expected = {item['file']: item for item in resources if item.get('file', '').startswith('assets/')}
    if len(expected) != len(resources):
        raise ValueError('Project contains unexpected non-assets/ resource paths; refusing automatic recovery')

    missing = [(relative, item) for relative, item in expected.items() if not safe_path(relative).is_file()]
    print(f'Expected assets: {len(expected)}; present: {len(expected)-len(missing)}; missing: {len(missing)}', flush=True)
    if args.check_only:
        for rel, _ in missing[:25]:
            print(f'  MISSING {rel}')
        return 0 if not missing else 1

    restored = 0
    failed = []
    for idx, (relative, item) in enumerate(missing, 1):
        dest = safe_path(relative)
        try:
            url = source_url(item)
            content = download(url)
            validate(dest, content)
            dest.parent.mkdir(parents=True, exist_ok=True)
            temporary = dest.with_name(dest.name + '.partial')
            temporary.write_bytes(content)
            temporary.replace(dest)
            restored += 1
            print(f'[{idx}/{len(missing)}] RESTORED {relative} ({len(content)} bytes)', flush=True)
        except Exception as exc:
            failed.append(relative)
            print(f'[{idx}/{len(missing)}] FAILED {relative}: {exc}', flush=True)

    print(f'Restored {restored} asset(s). Remaining missing: {len(failed)}', flush=True)
    if failed:
        print('The workflow will still commit any successfully restored files. Missing files require follow-up.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
