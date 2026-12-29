#!/usr/bin/env bash
# Tous les essais automatiques, en parallele. Environ une minute.
# Usage : outils/essayer.sh        GODOT=... si besoin
set -uo pipefail
cd "$(dirname "$0")/.."
G=${GODOT:-godot}; J=$(mktemp -d); trap 'rm -rf "$J"' EXIT
[[ -d .godot/imported ]] || $G --headless --path . --import >/dev/null 2>&1
declare -A P
lancer() { local n=$1; shift; "$@" >"$J/$n" 2>&1 & P[$n]=$!; }
lancer jeu       timeout 150 $G --headless --path . --fixed-fps 60 res://tests/essais.tscn
lancer endurance timeout 150 $G --headless --path . --fixed-fps 60 res://tests/endurance.tscn
[[ -d tests/equipage && -f tests/equipage/essais.tscn ]] && lancer equipage timeout 150 $G --headless --path . --fixed-fps 60 res://tests/equipage/essais.tscn
python3 -c 'import numpy' 2>/dev/null && lancer modeles python3 outils/blender/verifier_faces.py
command -v xvfb-run >/dev/null && lancer decor timeout 150 xvfb-run -a $G --path . --audio-driver Dummy --fixed-fps 60 res://tests/essais.tscn -- essai_decor_complet
code=0
for n in "${!P[@]}"; do
  if wait "${P[$n]}" && ! grep -q "SCRIPT ERROR" "$J/$n"; then echo "== $n : reussi"; else echo "== $n : ECHEC"; code=1; fi
  grep -E "ECHEC|rate :|verifications|derive|SCRIPT ERROR|^!!" "$J/$n"
done
exit $code
