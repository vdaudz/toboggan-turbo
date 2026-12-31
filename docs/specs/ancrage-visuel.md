# Ancrage visuel : creux, ombres, ombre de saut

**But :** le joueur voit où son traîneau touche la neige, et où il va la toucher.

**État :** validée. Les deux points ouverts sont tranchés en fin de page.

## Constat
Essais sur une copie jetable, Godot 4.7.2, rendu Compatibility.

| Sujet | Aujourd'hui | Ce que le moteur permet |
| :-- | :-- | :-- |
| Environnement | Un `Environment` créé par `Decor.sky()` pour les 5 pistes : ambiance, ciel, brume. Pas de SSAO | SSAO disponible en Compatibility, réduit à un rayon, une intensité et une qualité. Il assombrit aussi les zones au soleil |
| Rayon du SSAO | – | Pas en mètres : il dépend du plan `near` de la caméra (0,15 m en course). Au-delà d'un petit rayon, l'effet s'efface au lieu de s'étendre |
| Effet du SSAO | – | Net au pied des tremplins, des murets et des rochers ; nul sur la courbe d'un virage relevé et sur les bosses, larges de plusieurs mètres |
| Ombres du soleil | 2 cascades, 110 m, atlas 4096, filtre 2, `shadow_bias` 0,06 | `shadow_blur` (0,8 dans le code) n'a **aucun effet** en Compatibility : la douceur vient de `soft_shadow_filter_quality` et de la taille des texels |
| Biais | Propre sur Tremblant | À 0 / 0, stries sur toute la piste ; à 0,03 / 1,2, elles reviennent un peu |
| `Decal` | – | Absent en Compatibility |
| Raycast | Aucune collision dans le jeu | La hauteur de la piste se lit directement avec `Track.height()` |

Un point à la verticale du pilote est-il à l'écran ? Une course par piste, 50 vols :

| Vols | Ombre à la verticale | Point de chute calculé |
| :-- | :-- | :-- |
| Moins de 7 m de haut (26) | 100 % du temps | 100 % |
| 7 m et plus (24) | **28 %** | 99 % |

Le point de chute calculé à mi-vol tombe à 1,6 m du vrai (médiane des grands vols, 12 m au pire).
Mais il est vu rasant : une tache au sol y devient un trait. Il faudrait un repère d'une autre forme.

## Solution
* `materials/ancrage.tres` : tous les réglages dans l'inspecteur, comme pour les surfaces. Rayon et intensité du SSAO, biais et cascades du soleil, hauteur maximale, courbe d'atténuation, opacité et taille de l'ombre de saut, repère de chute.
* **SSAO** : rayon exposé en mètres, converti pour la caméra de course. 0,4 m et 4,0 : le pied des tremplins ressort ; à 0,22 m, les plis de la grille se voyaient sur les pentes rasantes de Whistler.
* **Creux larges** : `Track.dip()` calcule une fois la courbure de la neige (environ 0,1 s par piste) ; `piste.tres`, groupe « creux », règle la force et le bleu de la teinte.
* **Soleil** : filtre 4 (13 échantillons au lieu de 5) et biais normal 4,0. `shadow_blur`, sans effet, est retiré.
* **Ombre de saut** : `scripts/drop_shadow_projector.gd` + `shaders/drop_shadow.gdshader`, indépendants du pilote et de la piste. On leur donne une position, une hauteur de sol et une normale. Une boîte lit la profondeur de l'image et peint une ellipse sur la neige : elle épouse parois et lèvres. La courbe donne l'opacité, la netteté la suit, l'ellipse s'élargit avec la hauteur. Les bolides marquent leurs pixels au pochoir (`MeshKit.mask`) : l'ombre ne se peint jamais sur eux.
* **Repère de chute** : `scripts/landing_mark.gd`, au-dessus de 5 m. Un anneau sur la neige entre deux crochets à la couleur du joueur, qui se referment à l'approche. Le milieu est vide : le pilote vole vers ce point et le cacherait. Chacun ne voit que le sien. Si le calcul saute de plus de 6 m, le repère s'efface.
* Un pilote éliminé ou en chute finale n'a ni ombre de saut, ni repère.

### Calibrage du biais
3 points par piste, 5 pistes, 320×180. Stries = part de l'image assombrie à tort par rapport à un biais très fort ; les vraies bordures d'ombre en font partie, d'où un plancher vers 1 %. Contact = part de l'image à l'ombre d'une boîte de 50 cm posée sur la piste.

| Filtre, biais, biais normal | Stries | Contact |
| :-- | :-- | :-- |
| 2, 0,06, 2,0 (avant) | 2,9 à 7,3 % | 0,15 à 0,20 % |
| 4, 0,06, 2,0 | 13 à 24 % | – |
| 4, 0,10, 3,0 | 0,9 à 2,7 % | 0,15 à 0,18 % |
| **4, 0,06, 4,0** | **0,5 à 2,5 %** | **0,15 à 0,18 %** |

`shadow_bias` ne change presque rien ici : c'est `shadow_normal_bias` qui compte.

### SSAO et neige claire
20 vues, 4 par piste, avec et sans SSAO. Neige claire de la moitié basse de l'image : 0,4 % plus sombre au pire, médiane 0. Pied d'un tremplin : jusqu'à 23 niveaux sur 255 pour les 1 % de pixels les plus touchés.

![Avant et après](../captures/ancrage-visuel.jpg)

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Pieds de tremplins, de murets et de rochers soulignés ; le SSAO n'assombrit pas la neige plate (écart moyen sous 1 %) | captures, mesure |
| 2 | Ni stries ni ombre décollée sur les 5 pistes | mesure ci-dessus, captures |
| 3 | En vol, l'ombre reste à la verticale du pilote, à 1 cm près | test |
| 4 | Plus haut, l'ombre est plus pâle et plus floue ; au-delà du maximum, valeur de fin de courbe | test |
| 5 | Grand vol : le repère se pose à moins de 4 m du vrai point, et seul son pilote le voit | test |
| 6 | Rayon, hauteur maximale et courbe sont dans l'inspecteur, avec des bornes | test |
| 7 | [Objectif de fluidité](arcade-mid-poly.md#fluidité) tenu en 1600×900, à 1 et à 4 joueurs | essai sur le PC de référence |

## Ne doit pas changer
* Physique, CPU, temps : télémétrie identique à `main`
* L'ambiance de chaque piste et la lecture de la glace bleue

## Hors sujet
* Passage à Forward+ : il rendrait `Decal` et un SSAO plus riche possibles, mais demanderait de revérifier tout le rendu et les performances à 4 joueurs

## Tranché par l'utilisateur
1. Grands vols : ombre à la verticale **et** repère au point de chute.
2. Creux larges, hors de portée du SSAO : teintés dans le matériau de la piste.
