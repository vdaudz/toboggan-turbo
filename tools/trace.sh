#!/bin/sh
# Trace un seul pilote sur toute la piste. Option : --passive (aucune commande).
cd "$(dirname "$0")/.." && timeout 60 godot --headless -- --sim=1 --trace "$@" 2>&1 | grep -E "^s |ERR|course" | awk 'NR%4==1||/course|ERR/' | cut -c1-420
