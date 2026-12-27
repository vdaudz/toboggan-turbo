#!/bin/sh
# Lance en parallèle : parcours complet, trajectoire passive et équilibre. ~30 s.
cd "$(dirname "$0")/.." && D=$(mktemp -d)
timeout 25 godot --headless --import 2>&1 | grep -A1 "SCRIPT ERROR" && exit 1
timeout 115 godot --headless --fixed-fps 60 res://tools/flow_test.tscn > $D/f 2>&1 &
timeout 115 godot --headless -- --sim=1 --trace --passive > $D/p 2>&1 &
for k in 0 1; do timeout 115 godot --headless -- --sim=${1:-8} --seed0=$((k*100)) > $D/s$k 2>&1 & done
wait
grep -hE "ÉCHEC|RÉS|arrivés|SCRIPT|glace|rebond|atout|vol |quarter|saut|figure|drift|bouscul|arrivée|départ|soucoupe|difficult|bonus|glissade|rythme" $D/f; grep -h -A2 "SCRIPT" $D/s0 | head
python3 tools/balance.py $D/s0 $D/s1
echo "réceptions / vols :"; cat $D/s0 $D/s1 | grep -oE "(land|air|jump):[0-9]+" | awk -F: '{t[$1]+=$2} END {print t["land"], "/", t["air"]+t["jump"], "(+ tremplins)"}'
[ "$2" = trace ] && grep "^s " $D/p | awk 'NR%8==1' | cut -c1-80
exit 0
