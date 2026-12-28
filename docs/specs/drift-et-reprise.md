# Drift plus marqué et reprise de contrôle en drifts alternés

**But :** le drift se voit et se tient mieux, et après un choc on récupère son traîneau en contre-braquant, au lieu de tourner en toupie puis de repartir d'un coup.

> Choix de l'auteur du dépôt : un seul tour complet sur les gros chocs, léger zigzag avec direction qui revient petit à petit, déclenché aussi par les bousculades et les gros chocs contre un mur.

## Drift

| | Aujourd'hui | Proposé |
| :-- | :-- | :-- |
| Angle du traîneau | 24° (Soucoupe 43°) | environ 37° (Soucoupe 50°), avec un petit coup d'arrière à l'entrée et au relâchement |
| Pilote | penche de 7° | penche d'environ 14° vers l'intérieur, tête vers la sortie du virage |
| Neige | panache droit derrière | gerbe projetée vers l'extérieur du virage |
| Virage | référence | environ + 5 %, un peu plus sensible au stick |
| Adhérence en drift | 42 % | environ 46 % : moins de glisse vers l'extérieur |

## Perte et reprise de contrôle

| Choc | Début | Ensuite |
| :-- | :-- | :-- |
| Gros : roche, sapin, figure ratée, objet reçu | un tour complet | 3 drifts alternés |
| Petit : bonhomme de neige, bac | en travers, sans tour | 2 drifts alternés |
| Bousculade | en travers du côté du choc | 1 à 2 drifts selon la force |
| Mur, seulement s'il est percuté fort | l'arrière chasse | 1 à 2 drifts selon la force |

Chaque drift est plus petit que le précédent (environ 50°, 30°, 15°). La direction revient avec eux, de 25 % à 100 %, en 1 à 1,6 s selon le bolide.

## Critères d'acceptation

| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Angle affiché en drift d'au moins 34° pour chaque bolide, sans saut d'une image à l'autre | test, vidéo |
| 2 | En drift, le cap tourne de 3 à 8 % de plus qu'avant ; la vitesse la plus basse ne baisse pas de plus de 2 km/h ; aucun mur touché | test |
| 3 | Gros choc : exactement un tour, puis des drifts de côtés opposés, chacun plus petit que le précédent. Petit choc, bousculade et mur : aucun tour | test, vidéo |
| 4 | Après un choc, la direction ne fait jamais de bond et revient à 100 % en 1,6 s au plus ; le zigzag ne dépasse pas 1 m et ne jette pas dans un mur | test |
| 5 | Équilibre : temps moyen à moins de 0,5 s de `main` et chaque bolide à moins de 1,5 s | `tools/telemetrie.sh` |

## Ne doit pas changer
* Le Drift Boost : jauge, durée et poussée
* Les commandes
* Ce qui compte comme erreur devant l'avalanche : toucher un mur n'en est toujours pas une
* La toupie décorative de la Soucoupe, hors choc

## Hors sujet
* Contre-braquer pour raccourcir la reprise
* Nouveaux sons
