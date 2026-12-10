#!/usr/bin/env bash
set -euo pipefail

source_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
if [[ $(id -u) == 0 ]]; then
    echo "Run the UMU smoke test as a regular amd64 user." >&2
    exit 1
fi
cache_dir=${XDG_CACHE_HOME:-$HOME/.cache}
mkdir -p "$cache_dir"
test_dir=$(mktemp -d "$cache_dir/claux-windowstest.XXXXXXXX")
trap 'rm -rf -- "$test_dir"' EXIT
x86_64-w64-mingw32-gcc -O2 "$source_dir/tests/windows-smoke.c" -o "$test_dir/claux-test.exe"
cd "$source_dir"
QT_QPA_PLATFORM=offscreen PYTHONPATH=. python3 tests/windows_launcher_smoke.py "$test_dir"
