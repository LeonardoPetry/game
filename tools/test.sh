#!/usr/bin/env bash
# Runs the whole test suite the same way on both PCs and in CI: imports the
# project without a window, runs every GUT test (the short batch of the door
# simulator among them, tests/simulation/, card #52), then the Python tests of
# the art pipeline (tools/art_pipeline, card #41).
#
# Why not just call GUT: when a test script fails to parse (an untyped `var` is
# an error in this project), GUT skips that script and every script after it,
# still reports only passing tests and exits 0. This script fails the run when
# the log has either message Godot 4.7.2 prints for a script that does not load
# ("SCRIPT ERROR", "Failed to load script"); both were seen on a parse error.
#
# Usage: GODOT=/path/to/Godot_v4.7.2-stable_console bash tools/test.sh
# PYTHON defaults to "python" (3.12 or newer); it needs the packages of
# tools/requirements.txt.
set -euo pipefail

GODOT="${GODOT:?set GODOT to the Godot 4.7.2 console executable}"
PYTHON="${PYTHON:-python}"
cd "$(dirname "$0")/.."

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

# The import is quiet on success; when it fails, the tests cannot run, so show
# its log and stop.
if ! "$GODOT" --headless --import --path . >"$log" 2>&1; then
	echo "FALHA: o import do projeto falhou:" >&2
	cat "$log" >&2
	exit 1
fi

status=0
"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd 2>&1 | tee -a "$log" || status=$?

if grep -qE "SCRIPT ERROR|Failed to load script" "$log"; then
	echo "FALHA: erro de script (o GUT pula o arquivo e sai com 0):" >&2
	grep -E "SCRIPT ERROR|Failed to load script" "$log" | sort -u >&2
	exit 1
fi
if [ "$status" -ne 0 ]; then
	exit "$status"
fi

# unittest exits non-zero when a test fails, when a test file does not import,
# and (Python 3.12 or newer) when it finds no test at all, so a broken file
# cannot pass silently.
echo "---- Pipeline de arte (Python) ----"
"$PYTHON" -m unittest discover -s tools/art_pipeline -p "test_*.py"
