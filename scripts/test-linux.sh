#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
python3 -m unittest discover -s tests -v
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software python3 -m clauxos.launcher --smoke-test
QT_QPA_PLATFORM=offscreen PYTHONPATH=. python3 tests/launcher_smoke.py
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software PYTHONPATH=. python3 tests/console_smoke.py
