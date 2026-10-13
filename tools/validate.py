#!/usr/bin/env python3
"""Validate the kit's deliberately small YAML subset and public-content hygiene."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# Assemble private markers so the scanner can scan its own source too.
MARKERS = ('/' + 'Users/', 'Fold' + 'City', 'Fold ' + 'City',
           'Firework' + 'Launch', 'Firework ' + 'Launch', '@' + 'gmail')
PRIVATE_NAME = 'rel' + 'ias'

def errors(root=ROOT):
    problems = []
    base = root / 'skills'
    folders = sorted(p for p in base.iterdir() if p.is_dir()) if base.exists() else []
    if not folders:
        problems.append('no skill folders')
    for folder in folders:
        path = folder / 'SKILL.md'
        if not path.is_file():
            problems.append(f'{folder.name}: missing SKILL.md')
            continue
        source = path.read_text(encoding='utf-8')
        lines = source.splitlines()
        if not lines or lines[0] != '---' or '---' not in lines[1:]:
            problems.append(f'{folder.name}: missing frontmatter delimiters')
            continue
        end = lines.index('---', 1)
        fields = {}
        # Valid YAML subset: two unique scalar keys, plain name and JSON-quoted
        # description. JSON double-quoted strings are also YAML scalar strings.
        for line in lines[1:end]:
            match = re.fullmatch(r'(name|description): (.+)', line)
            if not match or match[1] in fields:
                problems.append(f'{folder.name}: unsupported or duplicate YAML field')
                continue
            key, value = match.groups()
            try:
                if value.startswith('"'):
                    value = json.loads(value)
                elif key != 'name' or not re.fullmatch(r'[a-z0-9]+(?:-[a-z0-9]+)*', value):
                    raise ValueError('use a quoted description and a plain skill name')
                if not isinstance(value, str):
                    raise ValueError('scalar must be a string')
                fields[key] = value
            except (ValueError, TypeError):
                problems.append(f'{folder.name}: invalid YAML scalar for {key}')
        if fields.get('name') != folder.name:
            problems.append(f'{folder.name}: name must equal folder')
        description = fields.get('description', '')
        if not description.strip() or len(description) > 1024:
            problems.append(f'{folder.name}: description must contain 1..1024 characters')
        if not re.search(r'^## Verification status\s*$', '\n'.join(lines[end+1:]), re.M):
            problems.append(f'{folder.name}: missing Verification status heading')
    for path in sorted(root.rglob('*')):
        relative = path.relative_to(root)
        if '.git' in relative.parts or '__pycache__' in relative.parts or '.check-cache' in relative.parts:
            continue
        if any(marker in str(relative) for marker in MARKERS):
            problems.append(f'{relative}: forbidden path marker')
        if not path.is_file():
            continue
        text = path.read_bytes().decode('utf-8', errors='replace')
        for marker in MARKERS:
            if marker.lower() in text.lower():
                problems.append(f'{relative}: forbidden private marker')
        clean = text
        if str(relative) in ('LICENSE', 'README.md'):
            clean = re.sub(r'\b' + PRIVATE_NAME + r'domi\b', '', clean)
        if PRIVATE_NAME in clean.lower() or PRIVATE_NAME in str(relative).lower():
            problems.append(f'{relative}: forbidden private name')
    return problems

def main():
    problems = errors()
    for problem in problems:
        print('FAIL:', problem, file=sys.stderr)
    if problems:
        return 1
    print('validate: OK')
    return 0

if __name__ == '__main__':
    sys.exit(main())
