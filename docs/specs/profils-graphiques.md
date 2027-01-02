# Profils graphiques et options (lot 1bis)

**But :** le jeu reste fluide sur un PC de base, et chacun peut couper ce qui lui coûte trop cher.

![Titre, pause et écran d'options](../captures/options.jpg)

## D'où on part
Sur le PC de référence (Radeon 780M intégrée, réglages actuels, [relevés](mesure-fps.md)) : 80 FPS à 1 vue, 46 à 50 à 4 vues. Le minimum est tenu, sauf à Whistler. Trois raisons de faire les profils quand même :
* **60 FPS à 4 joueurs**, l'objectif visé, n'est atteint sur aucune piste ;
* la 780M est l'une des puces intégrées les plus rapides : un PC plus modeste sera nettement plus lent ;
* les lots visuels suivants ajoutent du travail à la carte, qui prend déjà plus de 90 % du temps d'image.

## Les trois profils
| Réglage | Beau = aujourd'hui | Équilibré | Fluide |
| :-- | :-: | :-: | :-: |
| Finesse de l'image | 100 % | 85 % | 70 % |
| Bords lissés | ×4, ×2 dès 3 vues | ×2 | ×2 |
| Ombres | longues (110 m) | moyennes (80 m) | courtes (50 m) |
| Ombres de contact | oui | non | non |
| Relief de la neige | fin | moyen | simple |
| Décor | loin | 80 % | 55 % |
| Miroir de Whistler | chaque image | une sur deux | une sur deux |
| Temps de rendu, à l'essai* | référence | -29 à -46 % | -50 à -62 % |

\* Deux pistes à 1 vue, sans carte graphique et sans le miroir : à confirmer avec `F4`. Les valeurs finales se choisissent sur le PC de référence.

Les valeurs vivent dans `materials/qualite_*.tres`, à ouvrir dans l'inspecteur.

## L'écran d'options
* Depuis le titre et la pause : touche `O`, ou `Y` à la manette. Effet immédiat.
* Un profil, puis chaque réglage séparément ; en changer un affiche « Personnalisé ».
* En plus des réglages du tableau : limite d'images (60, 30, ou celle de l'écran, par défaut), neige dans le vent, secousse de caméra.
* Les choix sont gardés d'une partie à l'autre dans `user://options.cfg`. Le tableau de `F4` cite les réglages qui s'écartent du profil.

![Beau, Équilibré, Fluide sur les cinq pistes](../captures/profils.jpg)

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | « Beau » rend exactement l'image d'aujourd'hui | 8 clips identiques |
| 2 | La course est identique dans les trois profils | test |
| 3 | Aucun groupe d'arbres ne disparaît d'un coup en Équilibré | clips et captures des 5 pistes |
| 4 | Le choix est gardé ; un fichier absent ou abîmé redonne le profil par défaut | test |
| 5 | Tout se règle au clavier et à la manette, au titre et en pause | test |
| 6 | 60 FPS à 1 vue et 30 à 4, saccades comprises, sur les 5 pistes dans le profil par défaut | `F4` sur le PC de référence : tenu, sauf 0,3 ms de trop dans les saccades de Whistler à 1 vue ([troisième relevé](mesure-fps.md)) |

## Ne doit pas changer
* La conduite, les CPU, le hasard des courses
* L'ombre de saut et le repère de chute : ils servent à jouer, donc ils restent dans tous les profils
* Les clips, captures et simulations : toujours en « Beau », sans lire les choix du joueur

## Deux PR
1. **Profils** : les trois réglages, le découpage des groupes d'arbres, et le choix en ligne de commande (`-- --qualite=fluide`). `F4` écrit le profil dans son tableau.
2. **Options** : l'écran, la sauvegarde, la limite d'images.

## Hors sujet
* « Sans ombres » : à l'essai, ça éteint aussi le soleil. « Courtes » est le minimum.
* Choisir le profil tout seul pendant une course
* Alléger les modèles : lot 11

## Décisions
1. **Profil par défaut** : Équilibré. Il vise 60 FPS à 4 joueurs sur le PC de référence et laisse de la marge aux PC plus modestes ; « Beau » reste à une touche.
2. **Proposer un profil plus léger après l'arrivée** quand le jeu rame : plus tard.

## Trouvé en route
Dans l'image d'aujourd'hui, donc en « Beau », les arbres nus de Montréal, Charlevoix et Tremblant forment des groupes de 1 km : ils n'apparaissent que près du milieu de la piste. Équilibré et Fluide les découpent en bosquets de 90 m, visibles partout. Les corriger aussi en « Beau » changerait l'image de référence : à décider à part.
