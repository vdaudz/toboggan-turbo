#!/bin/sh
# Équilibre seul : 4 processus en parallèle, 4 x N courses de 4 bolides tirés au sort.
# Usage : tools/balance.sh [N] [piste] [niveau : 0 facile, 1 moyen, 2 difficile = un bon joueur contre 3 CPU]
cd "$(dirname "$0")/.." && D=$(mktemp -d)
timeout 25 godot --headless --import 2>&1 | grep -A1 "SCRIPT ERROR" && exit 1
for k in 0 1 2 3; do timeout 290 godot --headless -- --sim=${1:-20} --piste="${2:-quebec}" ${3:+--level=$3} --seed0=$((k*100)) > $D/s$k 2>&1 & done
wait
grep -h -A2 "SCRIPT" $D/s0 | head
python3 tools/balance.py $D/s*
for k in 0 1 2 3; do python3 tools/times.py $D/s$k ${1:-20}; done
grep -h "JOUEUR TYPE" $D/s*
true
