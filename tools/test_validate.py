#!/usr/bin/env python3
"""Mutate one kit entrypoint, assert rejection, and always restore its bytes."""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def main():
    skill = ROOT / 'skills/roblox-project-setup/SKILL.md'
    original = skill.read_bytes()
    text = original.decode('utf-8')
    cases = [
        ('machine path', text + '\n/' + 'Users/example\n'),
        ('private name', text + '\nrel' + 'ias\n'),
        ('personal mail marker', text + '\n@' + 'gmail\n'),
        ('private title joined', text + '\nFold' + 'City\n'),
        ('private title spaced', text + '\nFold ' + 'City\n'),
        ('private title second joined', text + '\nFirework' + 'Launch\n'),
        ('private title second spaced', text + '\nFirework ' + 'Launch\n'),
        ('missing verification heading', text.replace('## Verification status', '## Evidence')),
        ('wrong folder name', text.replace('name: roblox-project-setup', 'name: wrong-name')),
        ('empty description', text[:text.index('description:')] + 'description: ""\n' + text[text.index('---', 4):]),
        ('oversized description', text[:text.index('description:')] + 'description: "' + 'x' * 1025 + '"\n' + text[text.index('---', 4):]),
        ('malformed frontmatter', text.replace('name: roblox-project-setup', 'name: [unterminated')),
    ]
    try:
        for label, changed in cases:
            skill.write_text(changed)
            run = subprocess.run([sys.executable, '-B', 'tools/validate.py'], cwd=ROOT,
                                 capture_output=True, text=True)
            assert run.returncode != 0 and 'FAIL:' in run.stderr, label + ' was accepted'
            print('PASS: validator rejects ' + label)
    finally:
        skill.write_bytes(original)
    restored = subprocess.run([sys.executable, '-B', 'tools/validate.py'], cwd=ROOT,
                              capture_output=True, text=True)
    assert restored.returncode == 0, restored.stderr
    print('PASS: validator restored, clean tree accepted')

if __name__ == '__main__': main()
