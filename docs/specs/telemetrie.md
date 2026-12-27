# Télémétrie avant / après

**But :** voir dans chaque PR si le jeu a dérivé, sans avoir à y jouer.

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Un tableau avant / après apparaît dans la PR, mis à jour à chaque push | essai sur la PR |
| 2 | Un temps moyen à plus de 0,5 s, ou un bolide à plus de 1,5 s, bloque | test unitaire |
| 3 | Une course manquante ou non terminée bloque toujours | test unitaire |
| 4 | L'étiquette `equilibre-voulu` lève le blocage du critère 2, pas du 3 | test unitaire |
| 5 | Chutes (± 40 %) et bousculades (± 25 %) avertissent sans bloquer | test unitaire |

## D'où viennent les seuils
Bruit mesuré sur 128 courses, mêmes bolides, en ne changeant que le hasard des CPU (rééchantillonnage, 99 % des écarts) :

| Mesure | Bruit | Seuil |
| :-- | --: | --: |
| Temps moyen | 0,30 s | 0,5 s |
| Pire bolide | 1,18 s | 1,5 s |
| Chutes | 36 % | 40 % |
| Bousculades | 12 % | 25 % |

À remesurer si la piste, le nombre de bolides ou la durée des courses change beaucoup.

## Ne doit pas changer
* Le jeu : l'outil lit la sortie de `--sim`, sans toucher à `scripts/`

## Hors sujet
* Les victoires par bolide sont affichées, jamais jugées : trop variables sur 128 courses
* Les joueurs humains : seules des courses entre CPU difficiles sont comparées
