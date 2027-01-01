# Clips avant / après

**But :** voir chaque PR en mouvement, et repérer ce que les chiffres ratent.

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Même course, mêmes seeds, mêmes moments : une PR sans effet visible donne des clips identiques au pixel près | essai |
| 2 | La CI joint à la PR, pour chaque clip, une vidéo avant / après et une planche de 8 instants | essai sur la PR |
| 3 | Quatre clips au Vieux-Québec, un sur chacune des autres pistes | test unitaire |
| 4 | `docs/grille-video.md` note 5 critères de 0 à 2, avec le clip et la seconde | relecture |
| 5 | Un pilote volontairement enfoncé dans la neige est repéré sur les images | essai |
| 6 | Un écart n'est attribué à la PR que si chaque version, filmée deux fois, redonne la même image | test unitaire, essai |

Les clips ne tournent que si la PR touche au jeu ou à l'outil lui-même.

## Ne doit pas changer
* Le jeu en partie normale : `--seed=N` et le nettoyage des messages de `--from` ne servent qu'aux tests

## Hors sujet
* Bloquer un merge sur un avis vidéo
* Écran partagé à 4, son, fluidité
