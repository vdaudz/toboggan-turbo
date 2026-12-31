# Particules : vent, gerbes et impacts

**But :** le joueur sent sa vitesse, ses virages et ses réceptions dans la neige qui vole.

**État :** validée. Les trois points ouverts sont tranchés en fin de page.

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
  glide(pilote, état)             ne lit jamais Racer  ├─> gerbes    : 2 par traîneau (gauche, droite)
  landed(pilote, air, choc)                            ├─> glace     : 1 par traîneau
Race  ── puff, trick_landed                            └─> explosions : pool relancé
```
* `scripts/snow_fx.gd` : le gestionnaire. Il reçoit des signaux et n'écrit rien dans la physique. Les simulations tournent sans lui.
* `materials/particules.tres` : tous les réglages dans l'inspecteur, avec des bornes, comme `ancrage.tres`.
* **Vent** (`shaders/vent.gdshader`) : flocons fixes dans le monde, repliés dans une boîte autour de la caméra. Ronds à l'arrêt, ils s'allongent et s'affinent avec la vitesse de la caméra. Ils remplacent les traits 2D du HUD.
* **Gerbes** (`shaders/poudre.gdshader`) : débit et taille suivent la vitesse et l'inclinaison ; le jet part vers l'extérieur du virage. En ligne droite, un filet derrière ; dans la poudreuse ou pendant un élan, un nuage plus dense.
* **Glace** : nuage de poudreuse à l'entrée de la plaque, puis tant qu'on y glisse. Les éclats qui en sortaient sont retirés ; ceux des chocs restent.
* **Impacts** : couronne radiale posée sur la pente, creuse au centre pour ne pas cacher le pilote. Force = moitié temps en l'air, moitié vitesse d'impact. Rien sous 0,3 s de vol, comme avant.
* **Figure réussie** : un second nuage, plus gros, en plus de celui de la réception.
* Les nuages d'un pilote sont entraînés par sa vitesse le long de la neige : sans cela, ils s'enfonçaient dès que la piste remontait.
* `Fx.burst()` disparaît : bousculades, obstacles et bonus passent par le même pool.

![Gerbe, glace, figure réussie, réception](../captures/particules.jpg)

### Budget (4 traîneaux)
Le plafond est la somme des particules réservées au départ : rien n'est créé en course, il ne peut donc pas être dépassé.

| Famille | Émetteurs | Réservées |
| :-- | :-- | --: |
| Vent, partagé entre les vues | 1 à 4 | 416 |
| Gerbes | 8 × 48 | 384 |
| Glace | 4 × 36 | 144 |
| Explosions de poudreuse | 8 × 36 | 288 |
| Explosions d'éclats | 6 × 16 | 96 |
| **Plafond** | | **1328** |

Pool plein : la plus vieille explosion d'un CPU est reprise d'abord, celle d'un joueur en dernier, et jamais par un CPU.

## Critères d'acceptation
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Flocons ronds à l'arrêt, étirement croissant avec la vitesse ; chaque joueur ne voit que les siens | test, capture |
| 2 | Débit, taille et angle des gerbes croissent avec la vitesse et l'inclinaison ; le jet part à l'extérieur, à gauche comme à droite | test, clip |
| 3 | À vitesse d'impact égale, un vol plus long donne une plus grosse bouffée, et inversement | test |
| 4 | 200 explosions demandées d'un coup : le plafond tient et aucun nœud n'est créé | test |
| 5 | [Objectif de fluidité](arcade-mid-poly.md#fluidité) tenu en 1600×900, à 1 et à 4 joueurs | essai sur le PC de référence |

## Ne doit pas changer
* Physique, CPU, temps : télémétrie identique à `main`
* Lisibilité : la gerbe ne cache ni la piste ni un obstacle
* Clips reproductibles au pixel près

## À savoir
* `main.gd` saute le rendu entre deux captures (`--shots`), et les particules n'avancent que sur les images dessinées : la dernière 1,2 s avant chaque capture est maintenant rendue, au lieu de 0,4 s.

## Hors sujet
* Panaches de l'avalanche, fumée des cheminées, sillons dans la neige : inchangés, hors plafond
* Boost de vitesse sur la glace ou après une figure : il change l'équilibre, spec à part
* Rampes turbo : laissées de côté
* Passage à Forward+

## Tranché par l'utilisateur
1. **Étincelles** : ni étincelles ni éclats, un nuage de neige poudreuse.
2. **« Rampes turbo »** : laissées de côté. L'effet se déclenche sur la glace et à la réception d'une figure réussie.
3. **Traits de vent du HUD** : remplacés par les traînées 3D.
