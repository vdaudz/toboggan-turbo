# 🛷 Toboggan Turbo

Course d'arcade hivernale en descente, 1 à 4 joueurs en écran partagé. Démo jouable : piste **Vieux-Québec & Le Carnaval** : plongeons façon montagnes russes et virages relevés façon luge olympique, chute Montmorency, tunnel de glace. Environ 30 à 40 s par descente.
Moteur : **Godot 4.7** (GDScript, rendu Compatibility). Ouvrir `project.godot` puis F5.

![Plongeon vers le Château](docs/captures/plongeon-chateau.jpg)

## Contrôles
| Action | Manette | Clavier 1 | Clavier 2 |
| :-- | :-- | :-- | :-- |
| Diriger | Stick gauche / croix | A / D | ← / → |
| Drift (relâcher = boost) | Stick droit **ou** RT | Maj gauche + direction | ↓ + direction |
| Grand saut (juste avant la lèvre) | A | Espace | ↑ |
| Figure (tenir en l'air, relâcher avant la neige) | Y | W | Maj droite |
| Bonus | X ou RB | E | Entrée |
| Pause | Start | Échap | – |

`F11` plein écran, `M` musique.

**Les tremplins lancent tout seuls** : la vitesse décide. Partout ailleurs (crêtes, parois), sans `A` on ne fait qu'un petit saut ; `A` juste avant la lèvre donne le vrai vol.
**Les parois servent de quarter-pipes** : monter franchement jusqu'à la lèvre avec `A`, et on retombe sur la même paroi.
**Drift** : la vitesse se conserve et la trajectoire longe le bord intérieur ; relâcher donne une forte poussée.

## Difficulté
Haut / Bas à l'écran de sélection : **Facile**, **Moyen** (par défaut) ou **Difficile**, pour tous les CPU. Elle règle leur vitesse, leur agressivité et leurs figures.

## Figures aériennes
Tenir le bouton en plein vol, relâcher pour se replacer. Plus on tient, plus ça rapporte ; toucher la neige trop tôt = vraie chute.
Une figure réussie donne un élan **et** des points de style. Le classement de style est distinct de la course : le meilleur reçoit le **Prix du style**.

![Les quatre figures](docs/captures/figures.jpg)

| Traîneau | Figure |
| :-- | :-- |
| Trois-Skis | Superman seat grab Indian air, jambes en ciseaux tant que `Y` est tenu |
| Soucoupe | Périlleux arrière, dos arqué |
| Traîne Sauvage | Method tweak, debout façon snowboard |
| Skeleton | Kickflip à plat ventre |

## Quel traîneau choisir
| Traîneau | Imbattable | Souffre |
| :-- | :-- | :-- |
| Trois-Skis | Virages, drift, élan de « belle ligne » | Vitesse de pointe, plongeons |
| Soucoupe | Départ et relances, hauteur de saut | Se fait éjecter au contact |
| Traîne Sauvage | Poudreuse, défonce les bonshommes de neige | Départ, virages serrés |
| Skeleton | Plongeons, vitesse de pointe, glace bleue | Poudreuse, virages |

Le manteau prend la couleur du joueur ; casque, gants et motifs restent propres à chaque pilote.

![Les pilotes et leurs traîneaux](docs/captures/persos.jpg)

## Où régler quoi
| Quoi | Fichier |
| :-- | :-- |
| Vitesse, virage, poids, drift des traîneaux | `scripts/racer.gd` → `STATS` |
| Tracé, plongeons, parois (`BANK_H`), glace, bonus cachés, obstacles | `scripts/track.gd` → constantes du haut |
| Flottement des sauts | `scripts/racer.gd` → `AIR_G`, `LIFT`, `POP`, `PIPE_MAX` |
| Tremplins (position, hauteur, courbure) | `scripts/track.gd` → `KICKERS`, `KICK_POW` |
| Figures (durée des tours, poses) | `scripts/sled_models.gd` → `TURN`, `scripts/rider_rig.gd` → `POSE` |
| Bousculades, bonus, chrono, caméra | `scripts/race.gd` |
| Adversaires CPU, niveaux de difficulté | `scripts/ai_driver.gd` → `TUNING` |
| Petits sauts sans A, aide en virage | `scripts/racer.gd` → `HOP_T`, `HOP_UP`, `TURN_ASSIST` |
| Modèles des traîneaux | `scripts/sled_models.gd` |
| Pilotes : casques, manteaux, gants, bottes, couleurs | `scripts/rider_parts.gd` |
| Décor | `scripts/decor.gd` |
| HUD / menus | `scripts/hud.gd`, `scripts/overlay.gd` |
| Sons et musique (synthétisés) | `tools/gen_audio.py` |

## Vérifications
```sh
tools/trace.sh --passive                                       # trajectoire d'un pilote sans commande
tools/check.sh                                                 # tout vérifier d'un coup (~20 s)
godot --headless -- --sim=16 --level=1                         # un bon joueur type contre un niveau de CPU
godot --windowed --resolution 2000x1600 res://tools/planche.tscn -- --out=planche.png   # planche des persos
tools/balance.sh 8                                             # équilibre des traîneaux sur 32 courses
godot --headless --fixed-fps 60 res://tools/flow_test.tscn     # parcours complet, clavier + manette simulés
godot --headless --export-release Windows                      # build/windows/TobogganTurbo.exe
```

Police : Barlow (licence OFL, `assets/fonts/OFL.txt`).
