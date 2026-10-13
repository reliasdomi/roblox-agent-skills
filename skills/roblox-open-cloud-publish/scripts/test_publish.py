import io
import os
import subprocess
import tempfile
from pathlib import Path
from unittest.mock import patch
from publish import API_HOST, NoRedirect, publish, settings

def main():
    env = {'ROBLOX_STAGING_UNIVERSE': '1', 'ROBLOX_STAGING_PLACE': '2',
           'ROBLOX_OPEN_CLOUD_KEY': 'fixture-only-key', 'OPEN_CLOUD_API_HOST': 'https://example.invalid'}
    for target, values in [('production', env), ('other', env), ('staging', {}),
                           ('staging', dict(env, ROBLOX_STAGING_PLACE='0')),
                           ('staging', dict(env, ROBLOX_OPEN_CLOUD_KEY='bad\nheader'))]:
        try: settings(target, values)
        except ValueError: pass
        else: raise AssertionError('unsafe settings accepted')
    no_key = {key: value for key, value in env.items() if key != 'ROBLOX_OPEN_CLOUD_KEY'}
    with patch('publish.subprocess.check_output', side_effect=OSError('no keychain')):
        try: settings('staging', no_key)
        except ValueError: pass
        else: raise AssertionError('missing credentials accepted')
    try: NoRedirect().redirect_request(None, None, 302, '', {}, 'https://example.invalid')
    except RuntimeError: pass
    else: raise AssertionError('redirect accepted')
    events = []
    class Transport:
        def open(self, request, timeout):
            assert request.full_url.startswith(API_HOST + '/universes/v1/')
            assert request.get_header('X-api-key') == 'fixture-only-key'
            assert request.data == b'<roblox/>' and timeout == 30
            events.append('upload-double')
            return io.BytesIO(b'{"versionNumber": 7}')
    # Temporary files remain inside the repository; the context removes them.
    with tempfile.TemporaryDirectory(dir=Path.cwd()) as folder:
        root = Path(folder)
        (root / 'tools').mkdir(); (root / 'tools/check.sh').write_text('exit 0\n')
        artifact = root / 'example.rbxlx'; artifact.write_bytes(b'<roblox/>')
        def gate(*args, **kwargs): events.append('gate')
        result = publish('staging', artifact, environment=env, root=root,
                         gate_runner=gate, opener=Transport())
        assert events == ['gate', 'upload-double'] and result['versionNumber'] == 7
        events.clear()
        def failed_gate(*args, **kwargs): raise subprocess.CalledProcessError(1, 'gate')
        try: publish('staging', artifact, environment=env, root=root,
                     gate_runner=failed_gate, opener=Transport())
        except subprocess.CalledProcessError: pass
        else: raise AssertionError('failed gate permitted upload')
        assert not events
    print('PASS: publish refusals, fixed host, redirect rejection, gate-before-upload; no network')

if __name__ == '__main__': main()
