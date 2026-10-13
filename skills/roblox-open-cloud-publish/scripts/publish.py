#!/usr/bin/env python3
"""Guarded upload of an existing game build; credentials never enter files."""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

API_HOST = 'https://apis.roblox.com'

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise RuntimeError('upload redirect refused')

def settings(target, environment):
    if target not in ('staging', 'production'):
        raise ValueError('unknown target')
    if target == 'production' and environment.get('OPEN_CLOUD_CONFIRM') != 'publish-production':
        raise ValueError('production requires explicit OPEN_CLOUD_CONFIRM=publish-production')
    prefix = 'ROBLOX_' + target.upper() + '_'
    universe, place = environment.get(prefix + 'UNIVERSE', ''), environment.get(prefix + 'PLACE', '')
    if not re.fullmatch(r'[1-9][0-9]*', universe) or not re.fullmatch(r'[1-9][0-9]*', place):
        raise ValueError('set positive decimal target identifiers in the environment')
    key = environment.get('ROBLOX_OPEN_CLOUD_KEY')
    if not key:
        try:
            key = subprocess.check_output(['security', 'find-generic-password', '-s',
                                          'roblox-open-cloud-' + target, '-w'],
                                         stderr=subprocess.DEVNULL, text=True).strip()
        except (OSError, subprocess.CalledProcessError) as exc:
            raise ValueError('key unavailable in environment or OS keychain') from exc
    if not key or any(ord(c) < 33 or ord(c) > 126 for c in key):
        raise ValueError('invalid credential format')
    return universe, place, key

def publish(target, artifact, *, environment=None, root=None, gate_runner=subprocess.run,
            opener=None):
    environment = dict(os.environ if environment is None else environment)
    universe, place, key = settings(target, environment)
    root = Path.cwd() if root is None else Path(root)
    gate = root / 'tools' / 'check.sh'
    if not gate.is_file():
        raise ValueError('game tools/check.sh is required')
    gate_runner(['sh', str(gate)], cwd=root, check=True)
    artifact = Path(artifact)
    if not artifact.is_absolute():
        artifact = root / artifact
    if artifact.suffix not in ('.rbxl', '.rbxlx'):
        raise ValueError('artifact must be rbxl or rbxlx')
    payload = artifact.read_bytes()
    if not payload:
        raise ValueError('artifact is empty')
    url = f'{API_HOST}/universes/v1/{universe}/places/{place}/versions?versionType=Published'
    request = urllib.request.Request(url, data=payload, method='POST', headers={
        'x-api-key': key,
        'Content-Type': 'application/xml' if artifact.suffix == '.rbxlx' else 'application/octet-stream',
    })
    transport = opener or urllib.request.build_opener(NoRedirect())
    with transport.open(request, timeout=30) as response:
        result = json.load(response)
    version = result.get('versionNumber')
    if not isinstance(version, int) or isinstance(version, bool) or version <= 0:
        raise RuntimeError('upload response lacks a valid versionNumber; inspect target before retry')
    return {'target': target, 'versionNumber': version,
            'artifact_sha256': hashlib.sha256(payload).hexdigest()}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--target', choices=('staging', 'production'), default='staging')
    parser.add_argument('--artifact', default='build/example.rbxlx')
    args = parser.parse_args()
    try:
        result = publish(args.target, args.artifact)
    except urllib.error.HTTPError as exc:
        print(f'publish refused/failed: HTTP {exc.code}; no automatic retry', file=sys.stderr)
        return 1
    except (ValueError, RuntimeError, OSError, subprocess.CalledProcessError):
        # Avoid exception bodies that might include private configuration or secrets.
        print('publish refused/failed: check target, confirmation, credentials, gate and artifact', file=sys.stderr)
        return 1
    print(json.dumps(result))
    return 0

if __name__ == '__main__': sys.exit(main())
