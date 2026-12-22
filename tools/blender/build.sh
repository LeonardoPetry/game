#!/usr/bin/env bash
# Builds every model of the cabin into assets/graphics/cabin/ (card #117) and the
# carriage around it into assets/graphics/carriage/ (card #128).
#
# BLENDER is Blender's executable (5.x; it is not on the PATH on Windows):
#   BLENDER="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" bash tools/blender/build.sh
# Run it from the repo's root, in Git Bash. Godot imports the new .glb files the
# next time it opens the project (or with --import).
set -euo pipefail

BLENDER="${BLENDER:?set BLENDER to the path of blender.exe}"
cd "$(dirname "$0")/../.."

for script in lantern bench cabin periscope furniture exterior; do
	# --factory-startup: the user's own Blender settings and add-ons stay out.
	# --python-exit-code: an error in the script fails the build, not only prints.
	if ! log=$("$BLENDER" --background --factory-startup --python-exit-code 1 \
		--python "tools/blender/$script.py" 2>&1); then
		echo "$log" | tail -20 >&2
		echo "falhou: tools/blender/$script.py" >&2
		exit 1
	fi
	echo "$log" | grep '^MODEL ' || { echo "nenhum modelo gerado por tools/blender/$script.py" >&2; exit 1; }
done
