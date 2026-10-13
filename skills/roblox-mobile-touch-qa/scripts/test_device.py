"""Validate routing/refusals with a local adb stand-in; no emulator is started."""
import os
import subprocess
import tempfile
from pathlib import Path

def main():
    script = Path('skills/roblox-mobile-touch-qa/scripts/device.sh').resolve()
    with tempfile.TemporaryDirectory(dir=Path.cwd()) as directory:
        root = Path(directory)
        sdk = root / 'sdk with spaces'; (sdk / 'platform-tools').mkdir(parents=True)
        log = root / 'adb-arguments.txt'
        adb = sdk / 'platform-tools/adb'
        adb.write_text('#!/bin/sh\nprintf "<%s>\\n" "$@" >> "$QA_ADB_LOG"\n'
                       'case "$*" in *"exec-out screencap -p"*) printf "fixture-image" ;; esac\n')
        adb.chmod(0o755)
        environment = dict(os.environ, ANDROID_HOME=str(sdk), ANDROID_SERIAL='emulator-5554', QA_ADB_LOG=str(log))
        def run(arguments, **overrides):
            return subprocess.run(['sh', str(script)] + arguments,
                                  env=dict(environment, **overrides), capture_output=True)
        assert run(['tap', '10', '20']).returncode == 0
        assert log.read_text() == '<-s>\n<emulator-5554>\n<shell>\n<input>\n<tap>\n<10>\n<20>\n'
        before = log.read_bytes()
        assert run(['tap', 'bad', '20']).returncode == 2
        assert run(['tap', '10', '20'], ANDROID_SERIAL='physical-device').returncode == 2
        assert log.read_bytes() == before
        assert run(['hold', '10', '20', '30', '40', '1000']).returncode == 0
        image = root / 'shot with spaces.png'
        assert run(['shot', str(image)]).returncode == 0 and image.read_bytes() == b'fixture-image'
        assert run(['rec', str(root/'capture.mp4'), '0']).returncode == 2
    print('PASS: device routing/quoting, invalid input/physical-target refusals; adb double only')

if __name__ == '__main__': main()
