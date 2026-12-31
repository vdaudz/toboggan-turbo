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
*À remplir après l'essai.*
