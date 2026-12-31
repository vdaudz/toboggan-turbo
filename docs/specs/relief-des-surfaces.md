# Relief des surfaces

**But :** la neige, la glace, le bois et la pierre ont du grain et du relief ; elles ne paraissent plus lisses, même de près.

## Constat
| Matériau | Surfaces | Pourquoi c'est lisse |
| :-- | :-- | :-- |
| `shaders/track.gdshader` | Piste, tremplins, falaises, abords de Whistler | Couleur déjà bruitée, mais aucun relief et une rugosité fixe par zone |
| `MeshKit.material()` | Terrain, murets, roches, bâtiments, **et aussi pilotes, traîneaux, foule** | Couleur unie par facette, rugosité 0,8 partout, pas d'UV |
| `StandardMaterial3D` de `_plain()` et `_river()` | Plaines, fleuve du Vieux-Québec | Couleur unie, mais toujours vue de loin : inchangée |
| `shaders/floes.gdshader`, `sky.gdshader` | Fleuve de Charlevoix, ciel | Déjà détaillés : on n'y touche pas |

Intensité choisie : **marquée** sur la pierre, le terrain et les murets ; plus douce sur la piste, où les stries et la glace bleue doivent rester lisibles.

## Solution
* `shaders/relief.gdshaderinc` : bruit simplex 2D à dérivées analytiques, FBM de 1 à 4 octaves, projection triplanaire en mètres du monde. Le relief vient des dérivées, sans calcul de bruit en plus.
* `shaders/surface.gdshader` : matériau du décor fixe (couleur par sommet + relief). `track.gdshader` inclut le même module.
* `materials/*.tres` : un matériau réglable par famille de surface (piste, terrain, murets, décor). La scène est construite par le code : sans ces fichiers, rien ne serait modifiable dans l'inspecteur.
* Pilotes, traîneaux et objets mobiles gardent `MeshKit.material()` : un bruit fixé au monde glisserait sur eux.

Réglages : échelle, octaves, intensité du relief, force et teinte de variation, contraste de rugosité, netteté du triplanaire, distance d'effacement.

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Grain et relief visibles sur la piste, le terrain et la pierre, sans étirement sur les pentes raides | captures avant / après |
| 2 | Rien ne scintille au loin : le détail s'efface avec la distance | vidéo |
| 3 | Tous les réglages apparaissent dans l'inspecteur, avec des bornes | test |
| 4 | 4 octaves au plus ; les plans de projection inutiles ne sont pas calculés | test et relecture |
| 5 | [Objectif de fluidité](arcade-mid-poly.md#fluidité) tenu en 1600×900, à 1 et à 4 joueurs | essai sur le PC de référence |

## Ne doit pas changer
* Physique, tracé, CPU, temps : la télémétrie reste identique à `main`
* La lecture de la piste : glace bleue, poudreuse, bois et parois restent reconnaissables d'un coup d'œil
* Le nombre d'appels de dessin, à quelques unités près

## Hors sujet
* Déformation de la géométrie, textures en fichier, changement de moteur de rendu
* Pilotes, traîneaux, foule, arbres, ciel, fleuves
* Plaines et montagnes de l'horizon : trop loin, le détail y serait déjà effacé
