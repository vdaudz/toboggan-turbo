# 🛷 Toboggan Turbo

Course d'arcade hivernale en descente, 1 à 4 joueurs en écran partagé. Démo jouable : piste **Vieux-Québec & Le Carnaval** : plongeons façon montagnes russes et virages relevés façon luge olympique, chute Montmorency, tunnel de glace. Environ 35 s par descente.
Moteur : **Godot 4.7** (GDScript, rendu Compatibility). Ouvrir `project.godot` puis F5.

![Plongeon vers le Château](docs/captures/plongeon-chateau.jpg)

## Contrôles
| Action | Manette | Clavier 1 | Clavier 2 |
| :-- | :-- | :-- | :-- |
| Diriger | Stick gauche / croix | A / D | ← / → |
| Drift (relâcher = boost) | Stick droit **ou** RT | Maj gauche + direction | ↓ + direction |
| Saut plus haut (juste avant la lèvre) | A | Espace | ↑ |
| Figure (tenir en l'air, relâcher avant la neige) | Y | W | Maj droite |
| Bonus | X ou RB | E | Entrée |
| Pause | Start | Échap | – |

`F11` plein écran, `M` musique.

**Les sauts sont automatiques** : la vitesse et le relief décident. Arriver vite sur une crête ou un tremplin suffit.
**Les parois servent de quarter-pipes** : monter franchement jusqu'à la lèvre fait décoller, et on retombe sur la même paroi.

## Figures aériennes
Tenir le bouton en plein vol, relâcher pour se replacer. Plus on tient, plus ça rapporte ; toucher la neige trop tôt = vraie chute.
Une figure réussie donne un élan **et** des points de style. Le classement de style est distinct de la course : le meilleur reçoit le **Prix du style**.

![Les quatre figures](docs/captures/figures.jpg)

| Traîneau | Figure |
| :-- | :-- |
| Trois-Skis | Superman seat grab Indian air |
| Soucoupe | Périlleux arrière, dos arqué |
| Traîne Sauvage | Method tweak |
| Skeleton | Kickflip à plat ventre |

## Quel traîneau choisir
| Traîneau | Imbattable | Souffre |
| :-- | :-- | :-- |
| Trois-Skis | Virages, drift, élan de « belle ligne » | Vitesse de pointe, plongeons |
| Soucoupe | Départ et relances, hauteur de saut | Se fait éjecter au contact |
| Traîne Sauvage | Poudreuse, défonce les bonshommes de neige | Départ, virages serrés |
| Skeleton | Plongeons, vitesse de pointe, glace bleue | Poudreuse, virages |

## Où régler quoi
| Quoi | Fichier |
| :-- | :-- |
| Vitesse, virage, poids, drift des traîneaux | `scripts/racer.gd` → `STATS` |
| Tracé, plongeons, parois (`BANK_H`), glace, bonus cachés, obstacles | `scripts/track.gd` → constantes du haut |
| Flottement des sauts | `scripts/racer.gd` → `AIR_G`, `LIFT`, `POP`, `PIPE_MAX` |
| Tremplins (position, hauteur, courbure) | `scripts/track.gd` → `KICKERS`, `KICK_POW` |
| Figures (durée des tours, poses) | `scripts/sled_models.gd` → `TURN`, `scripts/rider_rig.gd` → `POSE` |
| Bousculades, bonus, chrono, caméra | `scripts/race.gd` |
| Adversaires CPU | `scripts/ai_driver.gd` |
| Modèles des traîneaux et pilotes | `scripts/sled_models.gd` |
| Décor | `scripts/decor.gd` |
| HUD / menus | `scripts/hud.gd`, `scripts/overlay.gd` |
| Sons et musique (synthétisés) | `tools/gen_audio.py` |

## Vérifications
```sh
tools/trace.sh --passive                                       # trajectoire d'un pilote sans commande
tools/check.sh                                                 # tout vérifier d'un coup (~20 s)
tools/balance.sh 8                                             # équilibre des traîneaux sur 32 courses
godot --headless --fixed-fps 60 res://tools/flow_test.tscn     # parcours complet, clavier + manette simulés
godot --headless --export-release Windows                      # build/windows/TobogganTurbo.exe
```

Police : Barlow (licence OFL, `assets/fonts/OFL.txt`).
