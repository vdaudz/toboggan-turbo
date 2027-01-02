# Mesure de la fluidité (lot 1b)

**But :** savoir en chiffres si le jeu est fluide sur un PC de base, et ce qui le ralentit, avant de régler les profils graphiques.

![Panneau F3 au titre, à 1, 2 et 4 vues](../captures/mesure-fps.jpg)

*Images tournées sans carte graphique : les FPS et les temps affichés n'ont aucune valeur. Les triangles et les dessins, si.*

## Ce qu'on ajoute
* **`F3`** : un panneau d'une à quatre lignes selon la place, au bas de l'écran, entre la jauge et le rang ; en haut à gauche dans les menus. Il se met à jour deux fois par seconde.
* **`F4`, depuis l'écran titre** : un banc d'essai sans personne aux commandes. Il joue les 5 pistes à 1 puis 4 vues, 4 CPU, toujours avec la même seed. Chaque course compte quatre extraits de 5 s, répartis du haut au bas de la piste : environ 4 min en tout. `Échap` arrête.
* **À la fin**, un tableau s'affiche, est copié dans le presse-papiers et enregistré dans un fichier texte. Il suffit de le coller dans la conversation.

| Chiffre | Ce qu'il dit |
| :-- | :-- |
| FPS et temps d'image médian | La fluidité ordinaire |
| Pire 5 % (95ᵉ centile) | Les saccades, celles qu'on remarque |
| Pire moment | Où ça saccade le plus, en secondes de course, et ce que la carte y prend |
| Temps de la carte graphique | S'il est proche du temps d'image, c'est l'image qui coûte ; sinon, le calcul du jeu |
| Triangles, dessins, mémoire vidéo, particules | Ce qu'il faut alléger |

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | `F3` affiche et cache le panneau partout, sans couvrir un pilote, une jauge ni un rang, à 1, 2 et 4 vues | test et captures |
| 2 | Panneau caché, l'image et la course ne changent pas | clips identiques, télémétrie |
| 3 | Le banc rend 10 lignes (5 pistes × 1 et 4 vues) avec médiane, pire 5 % et verdict face à l'objectif de la charte | test sur un banc écourté |
| 4 | Le tableau note la carte graphique, la définition et la version du jeu | test |
| 5 | Deux bancs de suite sur le même PC s'accordent à 5 % près | essai sur le PC de référence |

**Fini quand** le tableau du PC de référence est rempli et ajouté à cette spec.

## Verdict
| Verdict | Sens |
| :-- | :-- |
| tenu | Même le pire 5 % des images reste sous la limite (60 FPS à 1 vue, 30 à 4) |
| juste | L'image ordinaire tient, pas les saccades |
| manqué | Même l'image ordinaire dépasse |

## Choix
* **Quatre extraits plutôt qu'un seul** : 20 s d'affilée manqueraient la moitié de la piste. La première seconde de chacun n'est pas comptée, le temps que la neige vole.
* **Dans le jeu, pas dans un script** : `tools/perf.sh`, prévu au plan, ne se lance pas d'un double-clic sous Windows. `-- --perf` fera la même chose en ligne de commande, pour les avant / après.
* **Synchronisation verticale coupée pendant le banc**, puis remise : sinon un écran à 60 Hz cache tout ce qui dépasse 60 FPS.
* **1600×900**, la définition de la charte. Écran plus petit : plein écran, et la vraie définition est notée.
* **Le temps « jeu » de Godot n'est pas affiché** : à l'essai, il comprend aussi le dessin et ferait accuser le mauvais coupable.
* **Carte « non mesurée »** : certains pilotes ne la chronomètrent pas. Le tableau le dit au lieu d'afficher zéro.

## Ne doit pas changer
* La conduite, les CPU, les touches existantes
* Les clips et les simulations

## Hors sujet
* Alléger le jeu ou changer un réglage graphique : lots 1bis et 11
* Bloquer une PR sur les FPS : la CI n'a pas de carte graphique, ses temps ne veulent rien dire

## Relevé du PC de référence
31 décembre 2026, version `3a218d4` : Windows, AMD Ryzen 7 250 avec puce graphique intégrée Radeon 780M, 1600×900, réglages actuels (« Beau »).

| Piste | Vues | FPS | Image | Pire 5 % | Carte | Triangles | Dessins | Visé | Verdict |
| :-- | --: | --: | --: | --: | --: | --: | --: | --: | :-- |
| Vieux-Québec | 1 | 83 | 12,0 ms | 14,0 ms | 11,0 ms | 1,21 M | 421 | 60 | tenu |
| Vieux-Québec | 4 | 46 | 21,8 ms | 24,3 ms | 20,3 ms | 4,53 M | 1489 | 30 | tenu |
| Montréal | 1 | 82 | 12,2 ms | 14,6 ms | 11,1 ms | 1,70 M | 351 | 60 | tenu |
| Montréal | 4 | 50 | 20,2 ms | 25,5 ms | 19,0 ms | 6,48 M | 1241 | 30 | tenu |
| Charlevoix | 1 | 81 | 12,4 ms | 15,1 ms | 11,3 ms | 1,52 M | 334 | 60 | tenu |
| Charlevoix | 4 | 46 | 22,0 ms | 26,3 ms | 20,8 ms | 5,89 M | 1276 | 30 | tenu |
| Tremblant | 1 | 80 | 12,6 ms | 14,7 ms | 11,5 ms | 1,76 M | 440 | 60 | tenu |
| Tremblant | 4 | 46 | 21,7 ms | 26,1 ms | 20,4 ms | 6,52 M | 1528 | 30 | tenu |
| Whistler | 1 | 72 | 14,0 ms | 25,4 ms | 12,8 ms | 1,28 M | 560 | 60 | **juste** |
| Whistler | 4 | 40 | 25,0 ms | 42,2 ms | 23,5 ms | 3,48 M | 1499 | 30 | **juste** |

* La carte graphique prend plus de 90 % du temps d'image : c'est le dessin qui coûte, pas le calcul du jeu.
* Le nombre de triangles ne décide pas : Whistler en a parmi les plus bas, et c'est la piste la plus lente.
* Les 60 FPS visés à 4 vues ne sont atteints nulle part (40 à 50). Le minimum de 30 l'est partout, sauf dans les saccades de Whistler.

### Second relevé, même PC, même jour (`eefc93a`)
| Piste | Vues | FPS | Image | Pire 5 % | Pire moment | Carte | Verdict |
| :-- | --: | --: | --: | --: | :-- | --: | :-- |
| Vieux-Québec | 1 | 83 | 12,1 ms | 14,3 ms | à 2 s, carte 13,4 ms | 11,0 ms | tenu |
| Vieux-Québec | 4 | 48 | 20,7 ms | 23,5 ms | à 20 s, carte 22,4 ms | 19,4 ms | tenu |
| Montréal | 1 | 83 | 12,1 ms | 14,8 ms | à 20 s, carte 14,1 ms | 11,1 ms | tenu |
| Montréal | 4 | 50 | 20,0 ms | 25,8 ms | à 20 s, carte 24,8 ms | 18,7 ms | tenu |
| Charlevoix | 1 | 81 | 12,3 ms | 14,8 ms | à 20 s, carte 14,0 ms | 11,3 ms | tenu |
| Charlevoix | 4 | 47 | 21,4 ms | 25,6 ms | à 20 s, carte 25,2 ms | 20,2 ms | tenu |
| Tremblant | 1 | 82 | 12,2 ms | 14,1 ms | à 20 s, carte 13,4 ms | 11,1 ms | tenu |
| Tremblant | 4 | 47 | 21,2 ms | 26,8 ms | à 20 s, carte 26,3 ms | 19,9 ms | tenu |
| Whistler | 1 | 73 | 13,7 ms | 24,1 ms | à 20 s, carte 17,5 ms | 12,9 ms | **juste** |
| Whistler | 4 | 38 | 26,6 ms | 47,2 ms | à 20 s, carte 39,0 ms | 27,1 ms | **juste** |

* Les deux bancs s'accordent à 5 % près sur le temps d'image, sauf Whistler à 4 vues (6,4 %).
* Whistler saccade quand l'avalanche est aux talons, et la carte n'explique pas tout : l'avalanche était replacée à chaque pas de calcul, 2 à 4 fois par image, et d'autant plus que l'image était lente. Corrigé ; le troisième relevé dit ce qui reste.

### Troisième relevé, même PC, 2 janvier 2027 (`25f6ddf`)
Profil **Équilibré**, avalanche corrigée. « Avant » : second relevé, en « Beau ».

| Piste | Vues | FPS avant | FPS | Image | Pire 5 % | Pire moment | Carte | Triangles | Dessins | Verdict |
| :-- | --: | --: | --: | --: | --: | :-- | --: | --: | --: | :-- |
| Vieux-Québec | 1 | 83 | 135 | 7,4 ms | 9,1 ms | à 2 s, carte 7,9 ms | 6,4 ms | 1,15 M | 339 | tenu |
| Vieux-Québec | 4 | 48 | 66 | 15,2 ms | 17,8 ms | à 2 s, carte 17,0 ms | 14,0 ms | 4,21 M | 1405 | tenu |
| Montréal | 1 | 83 | 129 | 7,8 ms | 9,4 ms | à 2 s, carte 8,2 ms | 6,7 ms | 1,07 M | 352 | tenu |
| Montréal | 4 | 50 | 64 | 15,6 ms | 18,2 ms | à 2 s, carte 17,5 ms | 14,5 ms | 4,17 M | 1393 | tenu |
| Charlevoix | 1 | 81 | 122 | 8,2 ms | 9,9 ms | à 29 s, carte 8,3 ms | 7,0 ms | 0,93 M | 331 | tenu |
| Charlevoix | 4 | 47 | 59 | 16,8 ms | 18,6 ms | à 2 s, carte 17,5 ms | 15,6 ms | 3,47 M | 1263 | tenu |
| Tremblant | 1 | 82 | 123 | 8,1 ms | 9,9 ms | à 29 s, carte 8,9 ms | 7,0 ms | 1,06 M | 466 | tenu |
| Tremblant | 4 | 47 | 47 | 21,2 ms | 25,1 ms | à 20 s, carte 23,6 ms | 20,0 ms | 3,98 M | 1642 | tenu |
| Whistler | 1 | 73 | 87 | 11,4 ms | 17,0 ms | à 29 s, carte 12,1 ms | 9,9 ms | 1,23 M | 490 | **juste** |
| Whistler | 4 | 38 | 56 | 17,9 ms | 27,9 ms | à 11 s, carte 19,2 ms | 16,5 ms | 3,43 M | 1449 | tenu |

* **30 FPS à 4 vues, saccades comprises : tenu partout**, Whistler compris (27,9 ms au lieu de 47,2 pour 33,3 visés).
* **60 FPS à 1 vue, saccades comprises : tenu partout sauf à Whistler**, à 0,3 ms près (17,0 pour 16,7 visés). C'est moins que l'écart entre deux bancs (5 %).
* **60 FPS visés à 4 vues** : atteints au Vieux-Québec et à Montréal, presque à Charlevoix et à Whistler, pas à Tremblant.
* **Tremblant à 4 vues n'a rien gagné, sans explication.** Le profil s'y applique (triangles en baisse de 39 %) et, sans carte graphique, le gain y est le même qu'à Charlevoix (-20 % et -19 %). À revoir au prochain banc : soit un incident de mesure, soit quelque chose de propre à cette piste sur une vraie carte.
