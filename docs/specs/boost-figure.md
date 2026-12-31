# Boost de réussite : figures et glace bleue

**But :** réussir une figure ou toucher la glace bleue donne une vraie décharge de vitesse, courte et visible.

**État :** validée.

> Choix de l'auteur du dépôt : ×1,4 pendant 1 s, sur les figures réussies **et** sur la glace bleue.

## Constat
Avant ce changement, une figure réussie donnait un élan de 0,35 à 0,7 s, de 3 à 6 m/s selon les points. La demande : multiplier la vitesse par 2 pendant 1 s.

Essai sur une copie jetable, figures seulement : la vitesse monte en 0,15 s, tient, puis redescend sur le dernier quart de seconde. Courses de CPU difficiles, mêmes seeds, 10 courses au Vieux-Québec et 6 ailleurs : assez pour l'ordre de grandeur, trop peu pour l'équilibre entre bolides.

| Piste | Avant | ×1,4 | ×2 | Course la plus rapide en ×2 |
| :-- | --: | --: | --: | --: |
| Vieux-Québec | 45,9 s | 45,4 s | 43,6 s | 40,2 s |
| Montréal | 41,6 s | 40,8 s | 40,1 s | 37,5 s |
| Charlevoix | 41,2 s | 40,0 s | 39,1 s | **33,2 s** |
| Tremblant | 40,9 s | 40,2 s | 38,8 s | 34,8 s |
| Whistler | 40,0 s | 39,2 s | 37,5 s | **33,7 s** |
| Pointe moyenne, toutes pistes | 292 km/h | 350 km/h | 489 km/h | |
| Murs touchés, toutes pistes | 133 | 146 | 190 | |

* `tools/telemetrie.sh` bloque au-delà de 0,5 s d'écart au Vieux-Québec : ×2 le dépasse nettement, ×1,4 est à la limite avec les figures seules.
* `tools/check.sh` refuse une course sous 34 s : ×2 passe dessous à Charlevoix et à Whistler. Il faudrait abaisser cette borne.

## Solution
* `scripts/racer.gd`, `surge()` : la vitesse est multipliée par 1,4 ; montée en 0,15 s, plateau, retour sur le dernier quart de seconde. Réglages : `SURGE`, `SURGE_LEN`, `SURGE_IN`, `SURGE_OUT`.
* Le reste du calcul (pente, neige, vitesse maximale) se fait sans le boost : quand il finit, la vitesse est celle qu'on aurait eue.
* Figure réussie : il remplace l'ancien élan de 0,35 à 0,7 s. Glace bleue : il s'ajoute à l'élan qu'elle donnait déjà.
* Un choc l'arrête : obstacle, objet reçu, figure ratée, mur percuté fort. Une bousculade, non.
* Déclenché de nouveau pendant l'effet, il repart pour 1 s sans dépasser ×1,4.
* Il ne déporte pas dans les virages : la tenue se calcule avec la vitesse hors boost.
* L'écran le montre avec ce qui existe : champ de vision élargi, flocons étirés, nuage de poudreuse, jauge dorée.
* CPU et joueurs ont la même règle.
* Whistler : l'avalanche passe de 47 à 47,5 m/s au niveau moyen, pour garder la même menace. Facile (43) et difficile (52) ne changent pas.

## Mesures
Vieux-Québec, 128 courses de CPU difficiles, mêmes seeds (`tools/telemetrie.sh`) :

| Mesure | Avant | Après |
| :-- | --: | --: |
| Temps moyen | 45,92 s | 44,03 s (−1,89 s) |
| Écart par bolide | | de −1,46 à −2,10 s |
| Pointe moyenne | 289 km/h | 385 km/h |
| Murs touchés | 619 | 828 |
| Chutes | 63 | 75 |

Même pilote, 0,3 s plus tard, en touchant la glace de la Terrasse :

![179 km/h avant la glace, 286 km/h juste après](../captures/boost.jpg)

Whistler, niveau moyen, 20 courses : l'avalanche emportait 12 pilotes sur 80. Avec le boost seul, 4 ; avec 47,5 m/s, 13.

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Vitesse à ×1,4, à 5 % près, pendant le plateau ; l'effet dure 1 s en tout, sans à-coup | test |
| 2 | Une seconde plus tard, la vitesse est revenue à celle d'avant, à la pente près | test |
| 3 | Déclenché par une figure réussie et par chaque plaque de glace ; jamais par une figure ratée | test |
| 4 | Un choc l'arrête, et coûte autant qu'il l'aurait fait sans boost | test |
| 5 | Deux déclenchements de suite ne se cumulent pas | test |
| 6 | Les bonus cachés restent attrapables, y compris celui de Montréal, juste après une plaque de glace en virage | test |
| 7 | L'avalanche garde sa menace : 8 à 24 CPU moyens emportés sur 32, et une descente propre lui échappe en facile et en moyen | test |
| 8 | Temps moyen et écart entre bolides mesurés sur 128 courses et acceptés par l'utilisateur | `tools/telemetrie.sh` |

## Ne doit pas changer
* Drift Boost, chocolat chaud, belle ligne, boîtes du snowpark
* Points de style et classement de style
* Traîneau collé à la glissade de la Terrasse, sans mur traversé à la vitesse maximale

## Hors sujet
* Rampes turbo
* Nouveau son
