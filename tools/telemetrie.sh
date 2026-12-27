#!/bin/sh
# Compare le jeu à une autre version, sur les mêmes courses : 128 par version, ~2 min.
# Usage : tools/telemetrie.sh [version de départ, origin/main par défaut] [--voulu]
# Tableau sur la sortie standard ; sort avec 1 si le jeu a dérivé. TELEMETRIE_LOGS=dossier garde les journaux.
cd "$(dirname "$0")/.." || exit 1
REF=origin/main; case "$1" in ''|--*) ;; *) REF=$1; shift ;; esac
N=32; W=$(mktemp -d); D=${TELEMETRIE_LOGS:-$W/journaux}
trap 'git worktree remove --force "$W/avant" 2>/dev/null; rm -rf "$W"' EXIT
trap 'exit 1' INT TERM
mkdir -p "$D/avant" "$D/apres"
git worktree add -q --detach "$W/avant" "$REF" || exit 1

courses() {   # dossier du projet, dossier des journaux
	timeout 180 godot --headless --path "$1" --import > "$2/import" 2>&1 || { echo "import impossible : $1" >&2; return 1; }
	PIDS=
	for k in 0 1 2 3; do
		timeout 300 godot --headless --path "$1" -- --sim=$N --seed0=$((k*100)) > "$2/sim$k" 2>&1 & PIDS="$PIDS $!"
	done
	R=0; for p in $PIDS; do wait $p || R=1; done
	if grep -A2 "SCRIPT ERROR" "$2"/sim* | head -12 | grep . >&2; then R=1; fi
	[ $R = 0 ] || echo "simulation en échec : $1" >&2
	return $R
}
courses "$W/avant" "$D/avant" || { echo "La version de départ ($REF) ne tourne pas : rien à comparer." >&2; exit 1; }
courses . "$D/apres"; R=$?
python3 tools/telemetrie.py "$D/avant" "$D/apres" $((N*4)) "$@" || R=1
exit $R
