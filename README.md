# 🛷 Toboggan Turbo

Course d'arcade hivernale en descente, 1 à 4 joueurs en écran partagé, 9 bolides, 5 pistes. De 37 à 50 s par descente.
Moteur : **Godot 4.7** (GDScript, rendu Compatibility). Ouvrir `project.godot` puis F5.

![Glissade de la Terrasse et Château](docs/captures/plongeon-chateau.jpg)

## Les cinq pistes
On choisit la piste après l'écran titre ; `Y` (W, Maj droite) au tableau des scores permet d'en changer.

![Les quatre nouvelles pistes](docs/captures/pistes.jpg)

| Piste | Difficulté | Ce qui la distingue |
| :-- | :-- | :-- |
| **Vieux-Québec** | ★★ | Glissade à quatre couloirs, Petit-Champlain, chute Montmorency |
| **Montréal** | ★★★ | Ruelles étroites de Rosemont, puis un faux plat : chacun repart en poussant, comme au départ, avant le plongeon vers le Stade |
| **Charlevoix** | ★ | Large et très rapide, face au fleuve ; arrivée dans un village au bord de la plage gelée |
| **Tremblant** | ★★★ | Sommet givré, snowpark à trois lignes (glisser une boîte : style et élan), rue du village |
| **Whistler** | ★★★★★ | Hors-piste : poudreuse vierge, 60 m de large, falaises naturelles de 10 à 21 m, couloir de granit, 43 obstacles. **L'avalanche emporte les retardataires ; à la quatrième erreur, elle colle aux talons** : une jauge et un miroir la montrent venir |

![Écran de choix de la piste](docs/captures/choix-piste.jpg)

![Whistler : jauge et miroir, vue arrière, vague, élimination](docs/captures/avalanche.jpg)

![Whistler hors-piste : figures du haut des falaises, première erreur, avalanche aux talons](docs/captures/whistler.jpg)

![Montréal : on repart en poussant au faux plat](docs/captures/faux-plat.jpg)

## Le Vieux-Québec en détail
![Tour de piste](docs/captures/piste.jpg)

| Section | Rythme |
| :-- | :-- |
| Haute-ville : murs, porte Saint-Louis, virage de la Citadelle, raccourci des remparts | Très rapide |
| **Glissade de la Terrasse** : quatre couloirs fermés, chacun reste dans le sien, aucun contact. Celui de gauche cache de la glace bleue | Très rapide |
| Promenade Dufferin, au pied du Château : le faux plat | Lent |
| Petit-Champlain : trois virages serrés entre les boutiques | Lent, technique |
| Funiculaire, tire-bouchon | Plongeon puis technique |
| Chute Montmorency, colimaçon, hôtel de glace | Très rapide puis on lève le pied |
| Place Royale | Sprint |

Dans les sections lentes, la neige foulée use l'élan : drift, belle ligne et glace y font la différence.

## Contrôles
| Action | Manette | Clavier 1 | Clavier 2 |
| :-- | :-- | :-- | :-- |
| Diriger | Stick gauche / croix | A / D | ← / → |
| Drift (relâcher = boost) | Stick droit **ou** RT | Maj gauche + direction | ↓ + direction |
| Grand saut (juste avant la lèvre) | A | Espace | ↑ |
| Figure (tenir en l'air, relâcher avant la neige) | Y | W | Maj droite |
| Bonus | X ou RB | E | Entrée |
| Vue arrière (tenir) | Croix bas | S | É (ou /) |
| Pause | Start | Échap | – |

`O` ou `Y` à la manette, au titre et en pause : **options** (profil graphique, chaque réglage, limite d'images, neige dans le vent, secousse de caméra). Effet immédiat, choix gardés.

![Titre, pause et écran d'options](docs/captures/options.jpg)

`F11` plein écran, `M` musique, `F3` fluidité (FPS et coût de l'image). `F4`, à l'écran titre, lance le banc d'essai : 4 min sans rien toucher, puis un tableau à coller.

**Les tremplins lancent tout seuls** : la vitesse décide. Partout ailleurs (crêtes, parois), sans `A` on ne fait qu'un petit saut ; `A` juste avant la lèvre donne le vrai vol.
**Les parois servent de quarter-pipes** : monter franchement jusqu'à la lèvre avec `A`, et on retombe sur la même paroi.
**Drift** : la vitesse se conserve et la trajectoire longe le bord intérieur ; relâcher donne une forte poussée.
**Après un choc** : le traîneau chasse d'un côté puis de l'autre, de moins en moins fort, et la direction revient petit à petit. Un gros choc commence par un tour complet.

## Départs
Pendant les 2 premières secondes, chacun lance son bolide à sa façon : poussée de skateboard, sprint et plongeon, à deux derrière le bobsleigh, à la rame... C'est purement visuel : on dirige dès le GO.

![Les neuf départs](docs/captures/departs.jpg)

## Difficulté
Haut / Bas à l'écran de sélection : **Facile**, **Moyen** (par défaut) ou **Difficile**, pour tous les CPU. Elle règle leur vitesse, leur agressivité et leurs figures.

## Figures aériennes
Tenir le bouton en plein vol, relâcher pour se replacer. Plus on tient, plus ça rapporte ; toucher la neige trop tôt = vraie chute.
Une figure réussie multiplie la vitesse par 1,4 pendant 1 s, comme la glace bleue, **et** donne des points de style. Le classement de style est distinct de la course : le meilleur reçoit le **Prix du style**.

![Les neuf figures](docs/captures/figures.jpg)

| Traîneau | Figure |
| :-- | :-- |
| Trois-Skis | Superman seat grab Indian air, jambes en ciseaux tant que `Y` est tenu |
| Soucoupe | Périlleux arrière, dos arqué |
| Traîne Sauvage | Method tweak, debout façon snowboard |
| Skeleton | Kickflip à plat ventre |
| Snowracer | Trophée : toujours assis, le traîneau brandi au-dessus de la tête |
| Trottinette | Tailwhip : le plateau tourne autour du guidon |
| Tube | Vrille à plat, 360° et plus tant que `Y` est tenu |
| Bobsleigh | Barrel roll à deux |
| Luge olympique | Can can : la luge tenue par le bout des patins, les deux jambes lancées d'un côté puis de l'autre tant que `Y` est tenu |

## Quel traîneau choisir
| Traîneau | Imbattable | Souffre |
| :-- | :-- | :-- |
| Trois-Skis | Virages, drift, élan de « belle ligne » | Vitesse de pointe, plongeons |
| Soucoupe | Départ et relances, hauteur de saut | Se fait éjecter au contact |
| Traîne Sauvage | Poudreuse, défonce les bonshommes de neige | Départ, virages serrés |
| Skeleton | Plongeons, vitesse de pointe, glace bleue | Poudreuse, virages |
| Snowracer | Bon partout, se remet vite des chocs | N'excelle nulle part |
| Trottinette | Hauteur de saut, maniabilité | Poudreuse |
| Tube | Repart aussitôt après un choc, poudreuse | Adhérence |
| Bobsleigh | Plongeons, très dur à bousculer | Départ, virages serrés |
| Luge olympique | Glace bleue, belles lignes | Contacts, poudreuse |

Le manteau prend la couleur du joueur ; casque, gants et motifs restent propres à chaque pilote.

![Les pilotes et leurs traîneaux](docs/captures/persos.jpg)

## Où régler quoi
| Quoi | Fichier |
| :-- | :-- |
| Vitesse, virage, poids, drift des traîneaux | `scripts/racer.gd` → `STATS` |
| Tracé, plongeons, glace, bonus cachés, obstacles d'une piste | `scripts/course_<piste>.gd` ; champs expliqués dans `scripts/course.gd` |
| Ajouter une piste | Nouveau `course_*.gd` (tracé) et sa classe de décor, puis `scripts/courses.gd` ; `python3 tools/plan.py` vérifie qu'elle ne se croise pas |
| Avalanche : vitesse, distance, délai, force des vagues | `scripts/course_whistler.gd` → `avalanche` ; rythme et répit par niveau, nombre d'erreurs avant qu'elle fonce : `scripts/avalanche.gd` → `PACE`, `GRACE`, `FATAL` |
| Durée des vols de falaise | `scripts/racer.gd` → `CLIFF_MAX` ; hauteurs : `scripts/course_whistler.gd` → `kickers` |
| Whistler : vitesse de chaque bolide dans la poudreuse | `scripts/course_whistler.gd` → `floats` |
| Hors-piste : relief, falaises naturelles (`"drop"`), fin de la zone | `scripts/course_whistler.gd` → `relief()`, `kickers`, `wild_b` |
| Drift : angle affiché, adhérence | `scripts/racer.gd` → `DRIFT_YAW`, `DRIFT_GRIP` |
| Reprise après un choc : angles, zigzag, direction, seuils | `scripts/racer.gd` → `SWAY`, `SWAY_PUSH`, `SWAY_STEER`, `BIG_HIT`, `HARD_WALL` |
| Obstacles : taille, gravité du choc | `scripts/race.gd` → `OBSTACLES` |
| Faux plat où l'on pousse | `scripts/racer.gd` → `PUSH_V`, `PUSH_GO` |
| Flottement des sauts | `scripts/racer.gd` → `AIR_G`, `LIFT`, `POP`, `PIPE_MAX` |
| Tremplins (position, hauteur, courbure) | `scripts/course_<piste>.gd` → `kickers` ; `scripts/track.gd` → `KICK_POW` |
| Boost d'une figure réussie ou de la glace bleue : force, durée | `scripts/racer.gd` → `SURGE`, `SURGE_LEN` |
| Figures (durée des tours, mouvement, poses) | `scripts/sled_models.gd` → `TURN`, `trick()` ; `scripts/rider_rig.gd` → `POSE` |
| Animations de départ | `scripts/rider_rig.gd` → `start_pose()` |
| Bousculades, bonus, chrono, caméra | `scripts/race.gd` |
| Adversaires CPU, niveaux de difficulté | `scripts/ai_driver.gd` → `TUNING` |
| Petits sauts sans A, aide en virage | `scripts/racer.gd` → `HOP_T`, `HOP_UP`, `TURN_ASSIST` |
| Modèles des traîneaux | `scripts/sled_models.gd` |
| Pilotes : casques, manteaux, gants, bottes, couleurs | `scripts/rider_parts.gd` |
| Décor | `scripts/quebec.gd`, `montreal.gd`, `charlevoix.gd`, `tremblant.gd`, `whistler.gd` ; outils communs dans `scenery.gd` et `decor.gd` |
| Grain et relief des surfaces : échelle, intensité, brillance, teinte | `materials/piste.tres`, `terrain.tres`, `muret.tres` (neige et glace), `decor.tres` (pierre, bâtiments) : ouvrir dans l'inspecteur ; bruit partagé dans `shaders/relief.gdshaderinc` |
| Ombre de saut (hauteur maximale, courbe, opacité), repère de chute, SSAO, ombres du soleil | `materials/ancrage.tres` : ouvrir dans l'inspecteur ; `scripts/grounding.gd` explique chaque réglage |
| Neige qui vole : flocons étirés par la vitesse, gerbes, nuages sur la glace, impacts, effectifs du plafond | `materials/particules.tres` : ouvrir dans l'inspecteur ; `scripts/snow_settings.gd` explique chaque réglage, `scripts/snow_fx.gd` écoute la course |
| Profils graphiques Beau, Équilibré, Fluide : finesse, bords lissés, ombres, distance du décor, miroir | `materials/qualite_*.tres` : ouvrir dans l'inspecteur ; `scripts/qualite.gd` explique chaque réglage. Lignes de l'écran d'options : `scripts/options.gd`. Au lancement : `-- --qualite=fluide` |
| Teinte des creux (bosses, virages relevés) | `materials/piste.tres`, groupe « creux » |
| HUD / menus | `scripts/hud.gd`, `scripts/overlay.gd` |
| Panneau `F3` ; banc d'essai `F4` : extraits, durée, FPS visés | `scripts/diag.gd` ; `scripts/banc.gd` → `STARTS`, `shot`, `GOAL` |
| Sons et musique (synthétisés) | `tools/gen_audio.py` |

## Vérifications
```sh
tools/trace.sh --passive                                       # trajectoire d'un pilote sans commande
tools/check.sh                                                 # tout vérifier : shaders et 5 pistes (~45 s), sort avec 1 si ça échoue ; sans écran, installer xvfb
godot --headless -- --sim=16 --level=1                         # un bon joueur type contre un niveau de CPU
godot --windowed --resolution 2000x1600 res://tools/planche.tscn -- --out=planche.png   # planche des persos (--from=4, --start, --tricks)
tools/importer.sh                                              # importer le projet ; relance une fois si Godot plante, et l'écrit (IMPORT RELANCÉ)
tools/clips.py                                                 # clips vidéo avant / après par rapport à main (~1 min par clip et par version)
tools/telemetrie.sh                                            # avant / après par rapport à main, Vieux-Québec (~2 min)
tools/balance.sh 32 whistler                                   # équilibre des 9 bolides sur 128 courses (3e argument : niveau des CPU)
godot -- --perf                                                # banc d'essai F4, puis quitter ; ne vaut que sur un PC avec carte graphique
tools/video.sh build/video.mp4                                  # tourne et monte la vidéo de présentation (~7 min)
godot --headless --fixed-fps 60 res://tools/flow_test.tscn     # parcours complet, clavier + manette simulés (-- --piste=whistler : tests de cette piste)
godot --headless --export-release Windows                      # build/windows/TobogganTurbo.exe
```

La CI lance `tools/check.sh` et `tools/telemetrie.sh` sur chaque PR, et `tools/clips.py` si le jeu est touché (scripts, shaders, matériaux, sons et images). Méthode de travail : `CLAUDE.md` ; modèle de spec : `docs/specs/_modele.md`.

Police : Barlow (licence OFL, `assets/fonts/OFL.txt`).
