# Boost de figure réussie

**But :** réussir une figure donne une vraie décharge de vitesse, courte et visible.

**État :** à valider. Deux points ouverts en fin de page.

## Constat
Aujourd'hui, une figure réussie donne un élan de 0,35 à 0,7 s, de 3 à 6 m/s selon les points. La demande : multiplier la vitesse par 2 pendant 1 s.

Essai sur une copie jetable : la vitesse monte en 0,15 s, tient, puis redescend sur le dernier quart de seconde. Courses de CPU difficiles, mêmes seeds, 10 courses au Vieux-Québec et 6 ailleurs : assez pour l'ordre de grandeur, trop peu pour l'équilibre entre bolides.

| Piste | Aujourd'hui | ×1,4 | ×2 | Course la plus rapide en ×2 |
| :-- | --: | --: | --: | --: |
| Vieux-Québec | 45,9 s | 45,4 s | 43,6 s | 40,2 s |
| Montréal | 41,6 s | 40,8 s | 40,1 s | 37,5 s |
| Charlevoix | 41,2 s | 40,0 s | 39,1 s | **33,2 s** |
| Tremblant | 40,9 s | 40,2 s | 38,8 s | 34,8 s |
| Whistler | 40,0 s | 39,2 s | 37,5 s | **33,7 s** |
| Pointe moyenne, toutes pistes | 292 km/h | 350 km/h | 489 km/h | |
| Murs touchés, toutes pistes | 133 | 146 | 190 | |

* `tools/telemetrie.sh` bloque au-delà de 0,5 s d'écart au Vieux-Québec : ×2 le dépasse nettement, ×1,4 est à la limite.
* `tools/check.sh` refuse une course sous 34 s : ×2 passe dessous à Charlevoix et à Whistler. Il faudrait abaisser cette borne.

## Solution
* `scripts/racer.gd` : à la réception d'une figure réussie, la vitesse suit une courbe d'une seconde (montée, plateau, retour). Elle remplace l'élan actuel des figures ; elle ne s'y ajoute pas.
* Le boost peut dépasser la vitesse maximale du bolide, puis la vitesse revient à celle d'avant.
* Un choc l'arrête. Une seconde figure pendant le boost ne le cumule pas.
* L'écran le montre avec ce qui existe : champ de vision élargi, flocons étirés, nuage de poudreuse, jauge dorée.
* CPU et joueurs ont la même règle.

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Figure réussie : la vitesse atteint le facteur choisi à 5 % près, et l'effet dure 1 s | test |
| 2 | Une seconde plus tard, la vitesse est revenue à celle d'avant, à la pente près | test |
| 3 | Figure ratée : aucun boost ; un choc pendant le boost l'arrête | test |
| 4 | Deux figures de suite ne se cumulent pas | test |
| 5 | Temps moyen et écart entre bolides mesurés sur 128 courses et acceptés par l'utilisateur | `tools/telemetrie.sh` |

## Ne doit pas changer
* Drift Boost, chocolat chaud, belle ligne, glace bleue
* Points de style et classement de style
* Traîneau collé à la glissade de la Terrasse, sans mur traversé à la vitesse maximale

## Hors sujet
* Rampes turbo
* Nouveau son

## À trancher par l'utilisateur
1. **Force.** Proposé : ×1,4, sensible sans déformer la course. Sinon ×2 comme demandé au départ : plus spectaculaire, mais il faut poser l'étiquette `equilibre-voulu` et abaisser la borne de 34 s de `check.sh`.
2. **Déclencheur.** Proposé : les figures réussies seulement. Sinon aussi la glace bleue, qui donne déjà un élan : le temps moyen au Vieux-Québec tombe à 42,8 s en ×2.
