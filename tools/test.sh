#!/usr/bin/env bash
# Runs the whole test suite the same way on both PCs and in CI: imports the
# project without a window, runs every GUT test (the short batch of the door
# simulator among them, tests/simulation/, card #52), then the render tests of
# the final shader in a window (card #40), then the Python tests of the art
# pipeline (tools/art_pipeline, card #41) and of the audio pipeline
# (tools/audio_pipeline, card #38).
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

# Runs GUT with the given arguments, appending to the log. Fails the gate when a
# test fails, when a script did not load, or when no test ran at all (a wrong
# prefix or folder would otherwise pass in silence).
run_gut() {
	local part status=0
	part="$(mktemp)"
	"$GODOT" "$@" -s addons/gut/gut_cmdln.gd 2>&1 | tee "$part" || status=$?
	cat "$part" >>"$log"
	if grep -qE "SCRIPT ERROR|Failed to load script" "$part"; then
		echo "FALHA: erro de script (o GUT pula o arquivo e sai com 0):" >&2
		grep -E "SCRIPT ERROR|Failed to load script" "$part" | sort -u >&2
		rm -f "$part"
		exit 1
	fi
	if ! grep -qE "^Tests +[1-9]" "$part"; then
		echo "FALHA: o GUT não rodou nenhum teste ($*)" >&2
		rm -f "$part"
		exit 1
	fi
	rm -f "$part"
	if [ "$status" -ne 0 ]; then
		exit "$status"
	fi
}

run_gut --headless --path .

# The final shader (card #40) only runs with a real renderer, and --headless has
# none: the render tests (tests/render/render_test_*.gd, a prefix the headless run
# does not pick up) open a window for a few seconds. RENDER_TESTS=0 skips them on
# a machine with no display, such as the GitHub runner; the PR then says so.
if [ "${RENDER_TESTS:-1}" != "0" ]; then
	echo "---- Render (com janela) ----"
	run_gut --path . -gconfig= -gdir=res://tests/render -gprefix=render_test_ -gexit
else
	echo "---- Render: PULADO (RENDER_TESTS=0) ----"
fi

# unittest exits non-zero when a test fails, when a test file does not import,
# and (Python 3.12 or newer) when it finds no test at all, so a broken file
# cannot pass silently.
echo "---- Pipeline de arte (Python) ----"
"$PYTHON" -m unittest discover -s tools/art_pipeline -p "test_*.py"
echo "---- Pipeline de som (Python) ----"
"$PYTHON" -m unittest discover -s tools/audio_pipeline -p "test_*.py"
