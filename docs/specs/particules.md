# Particules : vent, gerbes et impacts

**But :** le joueur sent sa vitesse, ses virages et ses réceptions dans la neige qui vole.

**État :** à valider. Trois points ouverts en fin de page.

## Constat
Essais sur une copie jetable, Godot 4.7.2, rendu Compatibility.

| Sujet | Aujourd'hui | Ce que le moteur permet |
| :-- | :-- | :-- |
| Particules | `scripts/fx.gd`, en `CPUParticles3D` : flocons, poudreuse, éclats de glace, explosions | `GPUParticles3D` fonctionne |
| Plafond | Aucun. Pic de 326 à 368 particules selon la piste, hors flocons et avalanche ; environ 120 nœuds créés puis détruits par course | Un émetteur `one_shot` se relance avec `restart()`, ailleurs et avec un autre `amount_ratio` : un pool fixe est possible |
| Traînées de vent | Traits 2D dessinés par le HUD au-delà de 137 km/h (`Hud._wind`) | Traînées natives (`trail_enabled`) et `emit_particle()` **absentes** en Compatibility. Étirer chaque flocon dans un shader fonctionne : maquette ci-dessous |
| Écran partagé | Chaque vue a ses flocons, mais les quatre caméras les voient tous | Un calque par vue, comme pour le repère de chute |
| Réception | Le signal `event("land")` ne donne que le temps en l'air | Vitesse d'impact mesurable : médiane 17 à 26 m/s, neuvième décile 50 à 63 m/s |
| Reproductibilité | Clips identiques au pixel près | Conservée avec `use_fixed_seed` |

![Maquette : flocons étirés selon la vitesse](../captures/particules-maquette.jpg)

## Solution
```
Racer (physique) ── signaux ──> SnowFx (gestionnaire) ──> vent      : 1 émetteur par vue
  glide(racer, état)              ne lit jamais Racer  ├─> gerbes    : 2 par traîneau (gauche, droite)
  landed(racer, air, choc)                             ├─> glace     : 1 par traîneau
Race  ── burst(...)                                    └─> explosions : pool relancé
```
* `scripts/snow_fx.gd` : le gestionnaire. Il reçoit des signaux et n'écrit rien dans la physique. Le retirer ne change aucune course ; les simulations tournent sans lui.
* `materials/particules.tres` : tous les réglages dans l'inspecteur, avec des bornes, comme `ancrage.tres`.
* **Vent** : flocons fixes dans le monde, repliés dans une boîte autour de la caméra. Ronds à l'arrêt, ils s'allongent et s'affinent avec la vitesse de la caméra.
* **Gerbes** : débit et taille suivent la vitesse et l'inclinaison ; le jet part vers l'extérieur du virage. En ligne droite, un filet derrière ; dans la poudreuse, un nuage plus dense.
* **Impacts** : couronne radiale posée sur la pente. Force = moitié temps en l'air, moitié vitesse d'impact. Rien sous 0,3 s de vol, comme aujourd'hui.
* **Glace** : éclats bleutés brillants sous le traîneau.
* `Fx.burst()` disparaît : bousculades, obstacles et bonus passent par le même pool.

### Budget (4 traîneaux)
Le plafond est la somme des particules réservées au départ : rien n'est créé en course, il ne peut donc pas être dépassé.

| Famille | Émetteurs | Réservées |
| :-- | :-- | --: |
| Vent, partagé entre les vues | 1 à 4 | 480 |
| Gerbes | 8 × 48 | 384 |
| Glace | 4 × 20 | 80 |
| Explosions de poudreuse | 8 × 36 | 288 |
| Explosions d'éclats | 6 × 16 | 96 |
| **Plafond** | | **1328** |

Pool plein : la plus vieille explosion d'un CPU est reprise d'abord, celle d'un joueur en dernier.

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Flocons ronds à l'arrêt, étirement croissant avec la vitesse ; chaque joueur ne voit que les siens | test, capture |
| 2 | Débit, taille et angle des gerbes croissent avec la vitesse et l'inclinaison ; le jet part à l'extérieur, à gauche comme à droite | test, clip |
| 3 | À vitesse d'impact égale, un vol plus long donne une plus grosse bouffée, et inversement | test |
| 4 | 200 explosions demandées d'un coup : le plafond tient et aucun nœud n'est créé | test |
| 5 | 60 FPS en 1600×900, à 1 et à 4 joueurs | essai sur une vraie carte graphique |

## Ne doit pas changer
* Physique, CPU, temps : télémétrie identique à `main`
* Lisibilité : la gerbe ne cache ni la piste ni un obstacle
* Clips reproductibles

## À surveiller
* `main.gd` saute le rendu entre deux captures (`--shots`) : incompatible avec `GPUParticles3D`, à retirer. Ces captures seront plus lentes.

## Hors sujet
* Panaches de l'avalanche, fumée des cheminées, sillons dans la neige : inchangés, hors plafond
* Passage à Forward+

## À trancher par l'utilisateur
1. **Étincelles.** Les requis disent « aucun feu, aucune étincelle ». Proposé : éclats de glace bleutés qui scintillent, sans rien changer aux requis. Sinon : vraies étincelles dorées, et on modifie les requis.
2. **« Rampes turbo ».** Elles n'existent pas dans le jeu. Proposé : éclats sur les tremplins et pendant un boost. Sinon : créer de vraies rampes qui accélèrent, dans une spec à part, car l'équilibre change.
3. **Traits de vent du HUD.** Proposé : les remplacer par les traînées 3D. Sinon : garder les deux.
