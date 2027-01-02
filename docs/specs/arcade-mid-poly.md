# Charte : arcade mid-poly

**But :** un jeu plus lisible, plus vivant et plus nerveux à l'écran, sans changer la conduite, et qui reste fluide sur un PC de base.

Le détail, les mesures et l'ordre des travaux sont dans [le plan par lots](arcade-mid-poly-plan.md). Cette charte est la référence quand un lot et une ancienne spec se contredisent.

## Décisions
| Sujet | Décision |
| :-- | :-- |
| Style | Semi-PBR stylisé, **sans contour**. Formes lissées, arêtes franches seulement là où l'objet en a (toits, skis, planches) |
| Géométrie | Tout reste construit par le code (`MeshKit`). Ni `.glb` ni texture en fichier |
| Ambiances | Une météo par piste : couchant à Québec, tempête à Montréal, grand ciel bleu ailleurs ([spec](ambiances.md)) |
| PC visé | PC de base, **sans carte graphique dédiée** |

## Règles
1. **Matières** : tissu mat, doudoune satinée, laine, combinaison, coque vernie, verre, peau et caoutchouc, métal. Chacune se distingue à 5 m.
2. **Ombres toujours teintées**, jamais grises ni noires. Neige brûlée : 1 % de l'image au plus, hors soleil direct.
3. **Glace bleue reconnaissable d'un coup d'œil.** Rien d'autre sur la piste ne prend ce bleu saturé, pas même les traces.
4. **Effets** : naturels et hivernaux. Ni feu, ni étincelle, ni trait de vitesse 2D, ni rampe turbo. Aucun flash plein écran. L'intensité se règle de 0 à 1, et 0 rend l'image sans effet.
5. **Le visuel ne touche jamais à la conduite** : les effets écoutent des signaux, la télémétrie reste identique à `main`.
6. **Tout ajout coûteux naît avec son option**, coupée ou presque gratuite dans le profil Fluide.

## Traces dans la neige
Chaque traîneau marque la neige pendant toute la course. C'est **purement visuel** : une trace n'accélère ni ne freine personne.

| Surface | Trace |
| :-- | :-- |
| Neige damée | Fine, peu profonde |
| Parois des virages relevés | Rayure légère |
| Poudreuse des bords et des arrivées | Plus large, plus creuse |
| Hors-piste de Whistler, falaises naturelles comprises | Tranchée à bourrelets |
| Glace bleue, bois, tremplins, boîtes, saut de neige et de roc de Charlevoix | Aucune |
| En vol ou éliminé | Aucune |

## Fluidité
En 1600×900, sur un PC de base, en profil Fluide :

| Joueurs | Objectif |
| :-- | :-- |
| 1 et 2 | 60 FPS |
| 3 et 4 | **30 FPS au minimum**, 60 visés |

Trois profils (Beau, Équilibré, Fluide) et un écran d'options permettent de couper ce qui coûte cher. « Beau » est l'image de référence des clips et des captures.

## Critères d'acceptation
Pour l'ensemble des lots ; chaque lot visuel a ensuite sa propre spec.

| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Objectif de fluidité tenu sur les cinq pistes | relevé sur le PC de référence |
| 2 | Course identique dans les trois profils, avec et sans effets | test et télémétrie |
| 3 | Glace bleue, poudreuse, bois et parois se distinguent sur les cinq pistes | clips et grille vidéo |
| 4 | Aucune trace sur la glace, un tremplin, une boîte ou en vol ; une trace partout ailleurs | test |
| 5 | Un shader cassé bloque la CI | test |

## Ne doit pas changer
* Physique, tracés, CPU, équilibre des neuf bolides
* La silhouette des bolides, leurs poses et leurs figures
* La couleur de chaque joueur, lisible en écran partagé

## Hors sujet
* Passage à Forward+, export Web ou mobile
* Contours façon dessin animé, aberration chromatique, rayons lumineux
