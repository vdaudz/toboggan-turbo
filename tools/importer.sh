#!/bin/sh
# Importe le projet. Godot plante parfois pendant l'import, quand il traite plusieurs fichiers en parallèle : on le relance alors une fois.
# Une vraie erreur (code sous 128) ou un second plantage sort avec son code. « IMPORT RELANCÉ » dans la sortie dit que c'est arrivé.
# Usage : tools/importer.sh [dossier du projet]
un() { timeout 180 godot --headless --verbose --path "${1:-.}" --import 2>&1; }
un "$1"; c=$?
[ $c -ge 128 ] || exit $c
echo "IMPORT RELANCÉ : Godot a planté (code $c)"
un "$1"
