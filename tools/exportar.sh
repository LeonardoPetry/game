#!/usr/bin/env bash
# Builds what a guest of the playtest receives (card #227, docs/run.md, section
# 9): build/A-Carruagem/, with the game in one .exe, a short LEIA-ME.txt and the
# credits the licences ask for. Then opens the .exe without a window, away from
# the project, and fails if it reports any error: what is loaded by a path built in
# the code (the catalog, the translations) breaks only in an exported game.
#
# Usage, in Git Bash:
#   GODOT=/path/to/Godot_v4.7.2-stable_console bash tools/exportar.sh
# It needs Godot's own export templates of the same version, once per machine:
# from https://github.com/godotengine/godot/releases/tag/4.7.2-stable, the files
# version.txt and windows_*_x86_64.exe of Godot_v4.7.2-stable_export_templates.tpz
# (a zip), in %APPDATA%\Godot\export_templates\4.7.2.stable\.
#
# Left out on purpose: signing the .exe, which needs a paid certificate; the
# .zip and sending it, which are whoever sends its choice.
set -euo pipefail

GODOT="${GODOT:?set GODOT to the Godot 4.7.2 console executable}"
cd "$(dirname "$0")/.."

out="build/A-Carruagem"
log="$(mktemp)"
away="$(mktemp -d)"
trap 'rm -rf "$log" "$away"' EXIT

fail() {
	echo "FALHA: $1" >&2
	grep -E "ERROR|WARNING" "$log" | sort -u | head -20 >&2 || true
	exit 1
}

# Only what this script made: a file of an older build must not go along.
rm -rf "$out"
mkdir -p "$out"
"$GODOT" --headless --import --path . >"$log" 2>&1 || fail "o import do projeto falhou"
"$GODOT" --headless --path . --export-release "Windows" "$out/A-Carruagem.exe" >"$log" 2>&1 \
	|| fail "a exportação falhou (os modelos de exportação da mesma versão estão instalados?)"
[ -s "$out/A-Carruagem.exe" ] || fail "o Godot não gerou o executável"

# Windows' Notepad reads both line endings; the older one needs CRLF.
sed 's/$/\r/' tools/exportar/LEIA-ME.txt >"$out/LEIA-ME.txt"
{
	echo "A CARRUAGEM: CRÉDITOS E LICENÇAS"
	echo
	# The list creditos/LEIAME.md keeps ready for the credits.
	sed -n '/^Texto pronto, para quando a tela de créditos existir:/,$p' creditos/LEIAME.md | grep '^- '
	echo
	echo "O jogo usa a Godot Engine, sob a licença abaixo. As partes de terceiros"
	echo "dela estão em https://godotengine.org/license."
	echo
	cat tools/exportar/GODOT-LICENSE.txt
	echo
	echo "A fonte Pixelify Sans vai sob a licença abaixo."
	echo
	cat assets/fonts/OFL.txt
} | sed 's/\r$//; s/$/\r/' >"$out/CREDITOS.txt"
grep -q '^- "' "$out/CREDITOS.txt" || fail "os créditos não foram achados em creditos/LEIAME.md"

# Three times, in a user folder of its own, to touch nobody's save: the start
# screen, a run begun and that run gone on with.
cp "$out/A-Carruagem.exe" "$away/"
save="$away/Godot/app_userdata/A Carruagem/run.save"
open_game() {
	(cd "$away" && APPDATA="$(cygpath -w "$away")" timeout 120 ./A-Carruagem.exe --headless --log-file saida.log --quit-after 120 "$@") \
		>/dev/null 2>&1 || true
	mv "$away/saida.log" "$log" 2>/dev/null || fail "o executável não abriu"
	# What is still loaded as it quits is Godot's own report, in the editor too.
	if grep -vE "still in use at exit|ObjectDB instances|leaked at exit" "$log" | grep -qE "ERROR|Failed to load"; then
		fail "o executável abriu com erros ($*)"
	fi
}
open_game
[ ! -e "$save" ] || fail "a tela de começar criou uma run sozinha"
open_game -- --jogar
[ -s "$save" ] || fail "o jogo não chegou à run, ou não a guardou"
seed="$(grep -o '"run_seed": [-0-9]*' "$save")"
open_game -- --jogar
[ "$(grep -o '"run_seed": [-0-9]*' "$save")" = "$seed" ] || fail "o jogo não continuou a run guardada"

echo "Pronto em $out ($(git rev-parse --short HEAD)$(git diff --quiet HEAD -- || echo ", com mudanças sem commit")):"
ls -l "$out" | tail -n +2
