#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
python3 tools/validate.py
command -v luajit >/dev/null 2>&1 || { echo 'missing: luajit' >&2; exit 127; }
find skills tools -type f \( -name 'test_*.lua' -o -name 'sim_*.lua' \) -print | sort | while IFS= read -r file; do
    printf '== %s\n' "$file"
    luajit "$file"
done
# Keep bytecode inside the repository, regardless of ambient cache settings.
PYTHONPYCACHEPREFIX="$PWD/.check-cache"; export PYTHONPYCACHEPREFIX
trap 'rm -rf "$PYTHONPYCACHEPREFIX"' 0
find skills tools -type f -name '*.py' -print | sort | while IFS= read -r file; do
    python3 -m py_compile "$file"
done
find skills tools -type f -name '*.sh' -print | sort | while IFS= read -r file; do
    sh -n "$file"
done
python3 -B skills/roblox-studio-mcp/scripts/test_mcp.py
python3 -B skills/roblox-open-cloud-publish/scripts/test_publish.py
python3 -B skills/roblox-market-research/scripts/test_public_api.py
python3 -B skills/roblox-mobile-touch-qa/scripts/test_device.py
python3 -B tools/test_validate.py
printf 'check: OK\n'
