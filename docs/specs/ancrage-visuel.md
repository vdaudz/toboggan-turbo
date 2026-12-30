# Ancrage visuel : creux, ombres, ombre de saut

**But :** le joueur voit où son traîneau touche la neige, et où il va la toucher.

**État :** à valider. Points ouverts en fin de page.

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
* `materials/ancrage.tres` : tous les réglages dans l'inspecteur, comme pour les surfaces. Rayon et intensité du SSAO, biais et cascades du soleil, hauteur maximale, courbe d'atténuation, opacité et taille de l'ombre de saut.
* SSAO : rayon exposé en mètres, converti pour la caméra de course ; environ 0,25 m.
* Soleil : biais calibré par mesure sur les 5 pistes ; `shadow_blur`, sans effet, retiré.
* `scripts/drop_shadow_projector.gd` + `shaders/drop_shadow.gdshader` : composant indépendant du pilote et de la piste. On lui donne une position, une hauteur de sol et une normale. Une boîte lit la profondeur de l'image et peint une ellipse sur la neige : elle épouse parois et lèvres, sans scintiller.
* La courbe donne l'opacité selon hauteur / hauteur maximale ; la netteté la suit et l'ellipse s'élargit.
* Un pilote éliminé ou en chute finale n'a pas d'ombre de saut.

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Pieds de tremplins, de murets et de rochers soulignés ; la neige plate ne s'assombrit pas (écart moyen sous 1 %) | captures, mesure |
| 2 | Ni stries ni ombre décollée sur les 5 pistes, berms et plongeons compris | captures |
| 3 | En vol, l'ombre reste à la verticale du pilote, à 1 cm près | test |
| 4 | Opacité et netteté ne remontent jamais quand la hauteur augmente ; au-delà du maximum, valeur de fin de courbe | test |
| 5 | Rayon, hauteur maximale et courbe sont dans l'inspecteur, avec des bornes | test |
| 6 | 60 FPS en 1600×900, à 1 et à 4 joueurs | essai sur une vraie carte graphique |

## Ne doit pas changer
* Physique, CPU, temps : télémétrie identique à `main`
* L'ambiance de chaque piste et la lecture de la glace bleue

## Hors sujet
* Passage à Forward+ : il rendrait `Decal` et un SSAO plus riche possibles, mais demanderait de revérifier tout le rendu et les performances à 4 joueurs

## À trancher
1. Grands vols : ombre à la verticale seule, ou avec un repère au point de chute ?
2. Creux larges (bosses, virages relevés), hors de portée du SSAO : les teinter dans le matériau de la piste, ou s'en passer ?
