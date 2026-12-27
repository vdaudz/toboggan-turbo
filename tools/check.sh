#!/bin/sh
# Vérifie tout en parallèle : parcours complet, trajectoire passive et équilibre. ~20 s.
# Sort avec 1 si un test échoue, si un script plante ou si un processus ne finit pas.
# Usage : tools/check.sh [courses par processus] [trace] ; CHECK_LOGS=dossier garde les journaux.
cd "$(dirname "$0")/.." || exit 1
N=${1:-8}; D=${CHECK_LOGS:-$(mktemp -d)}; BAD=0
mkdir -p "$D" || exit 1
bad() { echo "ÉCHEC $1"; BAD=1; }

python3 tools/test_telemetrie.py > "$D/unitaires" 2>&1 || { cat "$D/unitaires"; bad "tests unitaires"; }
timeout 180 godot --headless --import > "$D/import" 2>&1 || bad "import du projet (code $?)"
if grep -A2 "SCRIPT ERROR" "$D/import"; then bad "erreur de script à l'import"; fi
[ $BAD = 0 ] || exit 1

timeout 115 godot --headless --fixed-fps 60 res://tools/flow_test.tscn > "$D/flow" 2>&1 & F=$!
timeout 115 godot --headless -- --sim=1 --trace --passive > "$D/passif" 2>&1 & P=$!
timeout 115 godot --headless -- --sim="$N" --seed0=0 > "$D/sim0" 2>&1 & S0=$!
timeout 115 godot --headless -- --sim="$N" --seed0=100 > "$D/sim1" 2>&1 & S1=$!
wait $F || bad "parcours complet (code $?)"
wait $P || bad "trajectoire passive (code $?)"
wait $S0 || bad "simulation 0 (code $?)"
wait $S1 || bad "simulation 1 (code $?)"

grep -E "^(OK|ÉCHEC) |^RÉSULTAT" "$D/flow"
python3 tools/balance.py "$D/sim0" "$D/sim1" || bad "calcul de l'équilibre"
echo "réceptions / vols :"; cat "$D/sim0" "$D/sim1" | grep -oE "(land|air|jump):[0-9]+" | awk -F: '{t[$1]+=$2} END {print t["land"]+0, "/", t["air"]+t["jump"], "(+ tremplins)"}'
[ "$2" = trace ] && grep "^s " "$D/passif" | awk 'NR%8==1' | cut -c1-80

# un plantage au milieu d'un test saute les vérifications suivantes sans les compter : on le cherche partout
for f in flow passif sim0 sim1; do
	if grep -A2 "SCRIPT ERROR" "$D/$f" | head -12 | grep .; then bad "erreur de script ($f)"; fi
done
grep -q "^RÉSULTAT : tout passe" "$D/flow" || bad "le parcours complet n'a pas tout réussi"
for f in sim0 sim1; do
	n=$(grep -c "^course " "$D/$f"); [ "$n" = "$N" ] || bad "$f : $n course(s) sur $N"
done
[ $BAD = 0 ] && echo "VÉRIFICATION : tout passe" || echo "VÉRIFICATION : ÉCHEC"
exit $BAD
