#!/bin/sh
# Vérifie tout, sur les cinq pistes : shaders, parcours complet, tests par piste, trajectoire passive, simulations. ~40 s.
# Sort avec 1 si un test échoue, si un script plante, si un shader ne compile pas, si un processus ne finit pas ou si une course manque.
# Usage : tools/check.sh [courses par simulation du Vieux-Québec] [trace] ; CHECK_LOGS=dossier garde les journaux.
cd "$(dirname "$0")/.." || exit 1
N=${1:-8}; M=4; D=${CHECK_LOGS:-$(mktemp -d)}; BAD=0
PISTES="montreal charlevoix tremblant whistler"
mkdir -p "$D" || exit 1
bad() { echo "ÉCHEC $1"; BAD=1; }

for t in tools/test_*.py; do python3 "$t" > "$D/unitaires" 2>&1 || { cat "$D/unitaires"; bad "tests unitaires ($t)"; }; done
tools/importer.sh > "$D/import" 2>&1 || bad "import du projet (code $?)"
grep "^IMPORT RELANCÉ" "$D/import"
if grep -A2 "SCRIPT ERROR" "$D/import"; then bad "erreur de script à l'import"; fi
[ $BAD = 0 ] || exit 1

# chaque travail écrit son journal ; son code de sortie va dans <journal>.code
job() { f=$1; shift; timeout 200 godot --headless "$@" > "$D/$f" 2>&1; echo $? > "$D/$f.code"; }
flow() { job "$1" --fixed-fps 60 res://tools/flow_test.tscn $2 $3; }
rm -f "$D"/*.code
# les shaders ne compilent qu'avec un vrai affichage : tout le reste tourne en --headless et ne verrait rien
# sans carte graphique ni écran (CI, session cloud), xvfb-run en fournit un
XVFB=; command -v xvfb-run > /dev/null && XVFB="xvfb-run -a"
rendu() {
	f=$1; shift
	timeout 90 $XVFB godot --rendering-driver opengl3 --audio-driver Dummy --windowed --resolution 320x180 res://tools/shaders.tscn "$@" > "$D/$f" 2>&1
	echo $? > "$D/$f.code"
}
CASSE="SHADER ERROR|[Ss]hader compilation failed"
rendu shaders; rendu temoin -- --temoin
# première vague : les tests
flow flow & for p in $PISTES; do flow "flow_$p" -- "--piste=$p" & done
wait
# seconde vague : les courses simulées
job passif -- --sim=1 --trace --passive &
job sim0 -- --sim="$N" --seed0=0 &
job sim1 -- --sim="$N" --seed0=100 &
for p in $PISTES; do job "sim_$p" -- "--piste=$p" --sim=$M --seed0=0 & done
wait

TESTS=flow; SIMS="sim0 sim1"; for p in $PISTES; do TESTS="$TESTS flow_$p"; SIMS="$SIMS sim_$p"; done
for f in shaders temoin $TESTS passif $SIMS; do
	c=$(cat "$D/$f.code" 2>/dev/null); [ "$c" = 0 ] || bad "$f (code ${c:-absent})"
	# un plantage au milieu d'un test saute les vérifications suivantes sans les compter : on le cherche partout
	if grep -A2 "SCRIPT ERROR" "$D/$f" | head -12 | grep .; then bad "erreur de script ($f)"; fi
done
if grep -E -B3 -A2 "$CASSE" "$D/shaders" | head -30 | grep .; then bad "un shader ne compile pas"; fi
n=$(ls shaders/*.gdshader | wc -l)
grep -q "^SHADERS RENDUS : $((n)) " "$D/shaders" || bad "shaders : $((n)) attendus, $(grep "^SHADERS RENDUS" "$D/shaders" || echo aucun rendu)"
grep -qE "$CASSE" "$D/temoin" || bad "le shader cassé exprès passe inaperçu : le contrôle des shaders ne voit plus rien"
echo "--- $(grep "^SHADERS RENDUS" "$D/shaders")"
for f in $TESTS; do
	echo "--- $f"; grep -E "^(OK|ÉCHEC) |^RÉSULTAT" "$D/$f"
	grep -q "^RÉSULTAT : tout passe" "$D/$f" || bad "$f n'a pas tout réussi"
done
echo "--- équilibre, Vieux-Québec"
python3 tools/balance.py "$D/sim0" "$D/sim1" || bad "calcul de l'équilibre"
echo "réceptions / vols :"; cat "$D/sim0" "$D/sim1" | grep -oE "(land|air|jump):[0-9]+" | awk -F: '{t[$1]+=$2} END {print t["land"]+0, "/", t["air"]+t["jump"], "(+ tremplins)"}'
[ "$2" = trace ] && grep "^s " "$D/passif" | awk 'NR%8==1' | cut -c1-80
echo "--- courses simulées"
for f in $SIMS; do
	w=$M; case $f in sim0|sim1) w=$N;; esac
	python3 tools/times.py "$D/$f" "$w" || bad "$f : courses manquantes ou temps hors limites"
done
[ $BAD = 0 ] && echo "VÉRIFICATION : tout passe" || echo "VÉRIFICATION : ÉCHEC"
exit $BAD
