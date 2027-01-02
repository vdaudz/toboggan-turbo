# Une météo par piste (lot 2)

**But :** reconnaître chaque piste à sa lumière, avec une neige moins brûlée et une piste toujours lisible.

*Essais tournés dans le vrai jeu, mêmes courses et mêmes instants. Rien n'est encore codé.*

## Les ambiances
| Piste | Ambiance | Ce qui change |
| :-- | :-- | :-- |
| Vieux-Québec | **Coucher de soleil** | Horizon orangé, soleil bas et chaud, neige lavande à l'ombre, fenêtres et guirlandes allumées |
| Montréal | **Tempête de neige** | Ciel bouché, immeubles qui se perdent dans le blanc, neige poussée de côté, ombres presque effacées |
| Charlevoix | **Grand ciel bleu** | Aucun nuage, air limpide, le fleuve se voit de loin |
| Mont-Tremblant | **Grand ciel bleu** | Le ciel gris d'aujourd'hui disparaît |
| Whistler | **Grand ciel bleu** d'altitude | Bleu plus profond, air encore plus clair |

### À choisir : l'intensité
![Québec : couchant doré ou crépuscule. Montréal : bonne neige ou tempête](../captures/ambiances-choix.jpg)

| | A | B |
| :-- | :-- | :-- |
| **Québec** | Couchant doré : la piste reste claire | Crépuscule : plus spectaculaire, mais piste nettement plus sombre |
| **Montréal** | Bonne neige : on voit à environ 500 m | Tempête : environ 230 m, soit 4 s d'avance à 200 km/h |

**Proposition : A à Québec, B à Montréal.** Le crépuscule assombrit surtout la piste, là où l'on regarde. La tempête, elle, garde le prochain virage et les flèches bien visibles.

### Grand ciel bleu
![Charlevoix, Tremblant et Whistler, aujourd'hui et en grand ciel bleu](../captures/ambiances-ciel-bleu.jpg)

**Pas encore réglé sur ces images** : la neige au soleil brûle toujours trop, de 2 à 10 % de l'image selon la piste. C'est le critère 4.

Trois pistes de suite sous le même ciel se ressembleraient : le ton du bleu, la hauteur du soleil et la clarté de l'air diffèrent de l'une à l'autre.

## Comment
* Une ressource par piste, `materials/ambiance_*.tres`, à ouvrir dans l'inspecteur : ciel, soleil, ombres, lumière ambiante, brume, neige qui tombe, vent.
* **Les couleurs vives d'aujourd'hui restent** : aucun filtre « cinéma ». À l'essai, tous ternissaient la palette.
* Lampes et fenêtres brillent davantage à Québec et à Montréal. Ce halo est coupé en Fluide.
* **Tempête** : mêmes flocons qu'aujourd'hui, plus nombreux, plus gros et poussés de côté. Leur nombre suit le profil, et l'option « Neige dans le vent » les coupe. La brume reste : elle fait partie de la piste.
* Les vignettes de l'écran de choix sont refaites.

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Chaque piste a sa propre ambiance | test et captures |
| 2 | Dans la tempête, à 1 et 4 vues, on voit le prochain virage et ses flèches au moins 2 s à l'avance | captures le long de la piste, essai |
| 3 | La glace bleue reste distincte partout, même au couchant | captures |
| 4 | Neige brûlée sous 1 % de l'image, hors soleil direct | mesure sur 20 vues |
| 5 | La course est identique à `main` | test et télémétrie |
| 6 | En Équilibré, aucune piste ne descend sous 30 FPS à 4 vues, saccades comprises ; 60 à 1 vue | `F4` sur le PC de référence |

## Ne doit pas changer
* La conduite et les CPU : la tempête ne gêne que l'œil, le vent ne pousse personne
* L'ombre de saut et le repère de chute, visibles par tous les temps
* Les couleurs des joueurs, l'affichage

## Hors sujet
* Météo au hasard ou qui change pendant la course
* Traces dans la neige (lot 2bis)
* Bruit du vent : à voir avec le son

## Remplace
« Les cinq ambiances sont gardées », dans la [charte](arcade-mid-poly.md).
