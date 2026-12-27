# 🛷 Toboggan Turbo

Course d'arcade hivernale en descente, 1 à 4 joueurs en écran partagé. Démo jouable : piste **Vieux-Québec & Le Carnaval** : plongeons façon montagnes russes et virages relevés façon luge olympique.
Moteur : **Godot 4.7** (GDScript, rendu Compatibility). Ouvrir `project.godot` puis F5.

![Plongeon vers le Château](docs/captures/plongeon-chateau.jpg)

## Contrôles
| Action | Manette | Clavier 1 | Clavier 2 |
| :-- | :-- | :-- | :-- |
| Diriger | Stick gauche / croix | A / D | ← / → |
| Drift (relâcher = boost) | Stick droit **ou** RT | Maj gauche + direction | ↓ + direction |
| Saut | A | Espace | ↑ |
| Bonus | X ou RB | E | Entrée |
| Pause | Start | Échap | – |

`F11` plein écran, `M` musique.

## Où régler quoi
| Quoi | Fichier |
| :-- | :-- |
| Vitesse, virage, poids, drift des traîneaux | `scripts/racer.gd` → `STATS` |
| Tracé, plongeons, parois (`BANK_H`), glace, bonus cachés, obstacles | `scripts/track.gd` → constantes du haut |
| Bousculades, bonus, chrono, caméra | `scripts/race.gd` |
| Adversaires CPU | `scripts/ai_driver.gd` |
| Modèles des traîneaux et pilotes | `scripts/sled_models.gd` |
| Décor | `scripts/decor.gd` |
| HUD / menus | `scripts/hud.gd`, `scripts/overlay.gd` |
| Sons et musique (synthétisés) | `tools/gen_audio.py` |

## Vérifications
```sh
tools/trace.sh --passive                                       # trajectoire d'un pilote sans commande
tools/sim.sh 16                                                # équilibre : temps moyens et victoires sur 16 courses
godot --headless --fixed-fps 60 res://tools/flow_test.tscn     # parcours complet, clavier + manette simulés
godot --headless --export-release Windows                      # build/windows/TobogganTurbo.exe
```

Police : Barlow (licence OFL, `assets/fonts/OFL.txt`).
