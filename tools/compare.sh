#!/bin/sh
# Prouve qu'un changement ne touche pas une piste : rejoue les mêmes courses (mêmes seeds) sur une
# version de référence et sur le dossier courant, puis compare ligne par ligne. ~40 s.
# Usage : tools/compare.sh [référence, origin/main par défaut] [piste, quebec par défaut]
# Sort avec 1 s'il y a la moindre différence. À lancer après « git fetch origin main ».
cd "$(dirname "$0")/.." || exit 1
REF=${1:-origin/main}; P=${2:-quebec}; D=$(mktemp -d); BAD=0
git worktree add --detach "$D/ref" "$REF" > /dev/null 2>&1 || { echo "ÉCHEC : référence $REF introuvable"; exit 1; }
trap 'git worktree remove --force "$D/ref"; rm -rf "$D"' EXIT
(cd "$D/ref" && timeout 180 godot --headless --import > /dev/null 2>&1)
timeout 180 godot --headless --import > /dev/null 2>&1
run() { (cd "$1" && timeout 170 godot --headless -- --piste="$P" $3 > "$D/$2" 2>&1); }
for v in a b; do
	[ $v = a ] && dir="$D/ref" || dir=.
	run "$dir" ${v}1 "--sim=8 --seed0=7" &
	run "$dir" ${v}2 "--sim=1 --trace --passive" &
done
wait
for i in 1 2; do
	grep -E "^(course|s |L[AE] )" "$D/a$i" > "$D/x"; grep -E "^(course|s |L[AE] )" "$D/b$i" > "$D/y"
	n=$(wc -l < "$D/x"); d=$(diff "$D/x" "$D/y" | grep -c '^[<>]')
	echo "$([ $i = 1 ] && echo 'courses' || echo 'trajectoire') : $n lignes comparées, $d différence(s)"
	[ "$n" -gt 5 ] && [ "$d" = 0 ] || BAD=1
done
[ $BAD = 0 ] && echo "COMPARAISON : identique à $REF" || echo "COMPARAISON : ÉCHEC"
exit $BAD
