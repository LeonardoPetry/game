#!/usr/bin/env bash
# Runs the whole test suite the same way on both PCs and in CI: imports the
# project without a window, then runs every GUT test.
#
# Why not just call GUT: when a test script fails to parse (an untyped `var` is
# an error in this project), GUT skips that script and every script after it,
# still reports only passing tests and exits 0. This script fails the run on any
# script error, so a broken test can never look green.
#
# Usage: GODOT=/path/to/Godot_v4.7.2-stable_console tools/test.sh
set -euo pipefail

GODOT="${GODOT:?set GODOT to the Godot 4.7.2 console executable}"
cd "$(dirname "$0")/.."

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

"$GODOT" --headless --import --path . >"$log" 2>&1 || true

status=0
"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd 2>&1 | tee -a "$log" || status=$?

if grep -qE "SCRIPT ERROR|Failed to load script" "$log"; then
	echo "FALHA: erro de script (o GUT pula o arquivo e sai com 0):" >&2
	grep -E "SCRIPT ERROR|Failed to load script" "$log" | sort -u >&2
	exit 1
fi
exit "$status"
