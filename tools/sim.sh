#!/bin/sh
# Simule N courses sans affichage et imprime temps + événements (réglage de l'équilibre).
cd "$(dirname "$0")/.." && timeout 60 godot --headless -- --sim="${1:-4}" 2>&1
