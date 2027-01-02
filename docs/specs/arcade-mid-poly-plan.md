# Plan par lots : arcade mid-poly

Règles et objectifs : [la charte](arcade-mid-poly.md). Ce document garde l'audit, les essais et l'ordre des travaux.

Audit du commit `aacb1fa`, Godot 4.7.2. Les essais ont tourné sur des copies jetables : leur code n'est pas dans le dépôt.
`[ACTUEL]` = lu ou mesuré dans le dépôt · `[SPEC]` = écrit dans `docs/` · `[ESSAI]` = vérifié sur copie jetable · `[PROPOSITION]` = à valider.

## Décisions prises
| Sujet | Décision |
| :-- | :-- |
| Style | Semi-PBR stylisé, sans contour |
| Étincelles, traits de vitesse 2D, rampes turbo | Refus maintenu |
| Ambiances | Une météo par piste, demandée le 2 janvier 2027 : [spec](ambiances.md). Remplace « les cinq sont gardées » |
| Traces dans la neige | Sur toutes les pistes, plus profondes à Whistler ; aucune sur la glace bleue, les modules et les sauts construits |
| PC visé | **PC de base, sans carte graphique dédiée**, avec des options pour couper ce qui coûte cher |
| Fluidité, profil Fluide | 60 FPS à 1 et 2 joueurs, 30 FPS au minimum à 3 et 4 |
| Effet des traces sur la course | Aucun, purement visuel |

**Conséquence** : un lot 1bis « profils graphiques et options » passe avant tout travail visuel, et l'allègement (lot 11) devient ferme et remonte avant le décor.

## L'essentiel
1. **Les pilotes sont déjà au budget mid-poly** : 6 822 à 14 118 triangles `[ACTUEL]`. Ce qui fait « low poly », c'est une normale par facette, une teinte tirée au sort par facette et une seule matière. On corrige l'ombrage, pas la géométrie.
2. **La moitié du volet FX existe déjà** : gerbes, vent, impacts, ombre de saut, repère de chute, SSAO, FOV, secousse, squash. Le plan complète, il ne refait pas.
3. **Un shader cassé passe la CI au vert** `[ESSAI]`. À fermer avant de toucher aux shaders : c'est le lot 1.
4. **60 FPS est un critère de trois specs, jamais mesuré**, et le jeu n'a aucun réglage graphique : il impose à tous ses réglages maximaux, en plein écran à la résolution native.
5. **Trois demandes du brief contredisaient des décisions déjà prises** : étincelles, traits de vitesse 2D, rampes turbo. Elles sont écartées (§ 2.2).

![Mêmes triangles : normales lissées et matières par zone](../captures/mid-poly-pilotes.jpg)

---

# Phase 1 : diagnostic

## 1.1 Stack et rendu `[ACTUEL]`
| Sujet | État |
| :-- | :-- |
| Moteur | Godot 4.7.2 (CI épinglée par SHA512), GDScript |
| Rendu | `gl_compatibility`, bureau et mobile |
| Exports | Windows et Linux x86_64. **Ni Web ni mobile** |
| Fenêtre | 1600×900, MSAA ×4 à 1-2 vues, ×2 à 3-4 vues |
| Dossiers | `scripts/` (à plat), `shaders/`, `materials/`, `assets/{audio,fonts,pistes}`, `tools/`, `docs/specs/` |
| Scènes | `main.tscn` = un nœud et un script ; **tout le reste est construit par le code** |
| Modèles 3D | Aucun `.glb`, `.gltf` ni `.blend`. Tout vient de `MeshKit` et `SurfaceTool` |
| Ressources | 6 `.tres` : `piste`, `terrain`, `muret`, `decor`, `ancrage`, `particules` |

## 1.2 Specs et règles `[SPEC]`
**Invariants**
* Télémétrie identique à `main` pour tout changement visuel : moyenne ± 0,5 s, bolide ± 1,5 s.
* Les effets écoutent des signaux et n'écrivent jamais dans la physique (`particules.md`).
* Plafond de 1 328 particules, réservées d'avance.
* Clips reproductibles au pixel près.
* Glace bleue, poudreuse, bois et parois reconnaissables d'un coup d'œil.
* 60 FPS en 1600×900, à 1 et à 4 joueurs.
* Spec validée avant code, une PR par sujet, jamais de test assoupli.

**Direction fixée** (`requis-fonctionnels.md` § 1) : « Low-Poly moderne et artistique », effets « uniquement naturels et hivernaux », « aucun feu, aucune étincelle ».

**Non-objectifs** : passage à Forward+, textures en fichier, rampes turbo.

**Dérives constatées**
| Texte | Réalité |
| :-- | :-- |
| Descente de 30 à 45 s (requis § 1) | 37,9 à 49,8 s sur 32 courses simulées ; le README dit 37 à 50 s |
| « La CI lance les clips si le jeu est touché » (README) | `clips.yml` ignore `materials/**` : changer un `.tres` ne déclenche aucun clip |
| Affichage ≤ 1,5 × Vieux-Québec (`nouvelles-pistes.md`) | Pic relevé : Tremblant 1,64 M triangles contre 1,02 M, soit 1,6 ×, sur 4 points par piste. À confirmer |
| `check.sh` ≈ 45 s (README) | 2 min 12 s ici, sur 4 cœurs |

## 1.3 Garde-fous existants `[ACTUEL]`
| Commande | Couvre | Ne voit pas |
| :-- | :-- | :-- |
| `tools/check.sh` | 5 parcours `flow_test`, 32 courses, trajectoire passive, tests Python. **600 vérifications OK pendant l'audit** | Rendu : tout est `--headless` |
| `tools/telemetrie.sh [réf]` | 128 courses avant / après, bloque la dérive | Autres pistes que le Vieux-Québec, joueurs humains |
| `tools/balance.sh 32 [piste]` | Équilibre des 9 bolides | – |
| `tools/clips.py [clip …]` | 8 clips avant / après, grille `docs/grille-video.md` | Fluidité, écran partagé, netteté fine ; ne bloque rien |
| `godot … res://tools/planche.tscn` | Planche des pilotes et triangles | Pas d'avant / après |
| `godot … res://tools/vues.tscn -- --stats` | Vues fixes, triangles, appels de dessin | Pas en CI |

**Angles morts**
1. **Shader cassé invisible** `[ESSAI]` : erreur volontaire dans `vent.gdshader` → import code 0, jeu headless code 0, aucune alerte. L'erreur `SHADER ERROR` n'apparaît qu'avec un vrai rendu, et `clips.py` ne cherche que `SCRIPT ERROR`.
2. `materials/**` absent des déclencheurs de clips.
3. Aucune mesure de FPS ni de temps d'image.

## 1.4 Couplage et santé `[ACTUEL]`
| Fichier | Constat | Conséquence |
| :-- | :-- | :-- |
| `racer.gd` (1 173 l.) | Physique, poses, culbute finale, `shake` | Ajouter les effets **à côté**, par signaux |
| `race.gd` (659 l.) | Règles, bonus, sons, popups, caméras (`_cameras`, 65 l.) | Extraire la caméra avant de l'enrichir |
| `track.gd` (787 l.) | Hauteur physique **et** maillages | Ne jamais toucher à `height()` ; seulement aux maillages |
| `hud.gd` | Tout en `_draw()`, valeurs brutes | Animations faciles à ajouter |
| `sfx.gd` | Seul autoload, léger | Rien à faire |
| `.tscn` / `.tres` | Minuscules, écrits à la main | Risque faible, tant qu'on garde ce style |

Collisions entièrement analytiques (`CONTACT` 2,7 m, `OBSTACLES`, `Track.height()`), sans corps physique : **changer un maillage ne peut pas changer une collision.** Le risque est inverse : un visuel plus large que son rayon.

## 1.5 État visuel `[ACTUEL]`
| Domaine | Déjà là | Manque |
| :-- | :-- | :-- |
| Lumière | Soleil, ciel et brume par piste, ambiance colorée, SSAO, 2 cascades | Neige brûlée au soleil : 7 % de l'image sur la capture de Tremblant. Pilote à l'ombre sans volume. Ni tone mapping, ni glow, ni étalonnage |
| Surfaces | Relief triplanaire atténué au loin, creux teintés | Pierre et murets mouchetés de sombre : du bruit, à l'opposé des aplats visés |
| Décor | `MultiMesh`, sapins simplifiés à 165 m, halos | Facettes franches sur sapins et collines ; décor immobile, sauf foule, télésièges et skieurs |
| Pilotes | 9 bolides, 18 pièces articulées, figures et départs, matériau partagé | Une seule matière : visière, laine et métal ont la même rugosité (0,8) |
| Effets | Gerbes, glace, vent, impacts, sillon, bouclier | Aucun retour visuel de boost à l'écran, ni flash de choc, ni onde |
| Caméra | FOV 64 → 88 + 6 en boost, inclinaison selon la pente, secousse amortie, squash | Pas de coup de fouet au départ du boost ; aucun réglage de confort |
| Pipeline | Maillages en cache par bolide et couleur | Rien n'est cuit : 2,0 à 2,7 s de construction par piste, ici sans carte graphique |

Mesures en rendu logiciel, donc fiables pour les comptes, pas pour la vitesse :

| Vue | Triangles | Appels de dessin |
| :-- | --: | --: |
| 5 pistes, 4 points chacune, sans course | 0,43 à 1,64 M | 57 à 273 |
| Course, 1 vue, Vieux-Québec 24 s | 0,85 M | 218 |
| Course, 1 vue, Tremblant 22 s | 1,64 M | 398 |
| Course, 4 vues, Montréal 20 s | 2,23 M | 694 |
| Course, 4 vues, Vieux-Québec 24 s | 3,45 M | 920 |
| Course, 4 vues, Tremblant 20 s | 4,33 M | 1 289 |
| **4 vues, Tremblant à 1 300 m**, sans course | **5,56 M** | **944** |

Les ombres du soleil comptent pour **plus de la moitié** de ces triangles : 1,64 M avec, 0,73 M sans (Tremblant, 1 vue).

Des FPS bas ne ralentissent pas la course : `Race.step()` découpe le temps en pas d'au plus 1/90 s, jusqu'à 10 FPS.

## 1.6 Ce que Compatibility permet `[ESSAI]`
| Outil | Verdict sur 4.7.2 |
| :-- | :-- |
| `instance uniform` | ✅ Fonctionne : flash de choc et variantes sans dupliquer |
| Pochoir écrit par un shader | ✅ Compile et s'exécute |
| Glow | ✅ Seulement si l'émission dépasse le seuil. Or `glow_material()` plafonne à 1 : aucune lampe ne brille sans l'augmenter. `glow_levels` sans effet |
| ACES, AgX, Filmic, étalonnage | ✅ Fonctionnent |
| `Decal` | ❌ Sans effet en 4.7.2. La doc en ligne le dit possible : elle décrit déjà la 4.8 |
| Fondu natif des LOD | ❌ Coupe franche : il faut un tramage dans le shader |
| Échelle de rendu (`scaling_3d_scale`) | ✅ Fonctionne par vue ; le HUD reste net |
| Couper les ombres du soleil | ❌ **Piège** : le soleil s'éteint avec elles, la piste devient grise. Les raccourcir fonctionne |
| Traînées natives, TAA, FXAA, brume volumétrique | ❌ Absents (spec et doc) |

---

# Phase 2 : écarts et décisions

## 2.1 Écarts majeurs
| Domaine | `[ACTUEL]` / `[SPEC]` | `[PROPOSITION]` | Impact | Spec d'abord ? |
| :-- | :-- | :-- | :-- | :-: |
| SDD | « Low-Poly moderne » | Charte arcade mid-poly | Cohérence | **Oui** |
| Pipeline-Perf | Shaders non vérifiés, FPS jamais mesuré | Contrôle de rendu, `F3`, banc d'essai | Risque technique | Courte |
| Environnement | Linéaire, neige brûlée | Exposition recalée, bord lumineux, glow ciblé | Lisibilité | **Oui** |
| Environnement | Relief moucheté, facettes | Bruit adouci, normales lissées | Cohérence mid-poly | **Oui** |
| Personnages | Matière unique, facettes | Lissage et 8 matières | Cohérence mid-poly | **Oui** |
| Environnement | Sillon à Whistler seulement (`course.trails`), en maillage reconstruit par le script | Traces dessinées par le shader de piste, partout sauf glace et modules | Sensation de neige | **Oui** |
| FX Arcade | Pas de couche écran ni d'intensité | `JuiceFx`, réglage 0 à 1 | Sensations, confort | **Oui** |
| FX Arcade | Caméra dans `Race` | `RaceCamera` isolée | Risque technique | Non (à l'identique) |
| Pipeline-Perf | Aucun réglage ; jusqu'à 5,56 M triangles à 4 vues | Trois profils, écran d'options, allègement des sapins et des ombres | **Performance, prioritaire** | **Oui** |

## 2.2 Demandes adaptées ou écartées
| Demande du brief | Traitement | Pourquoi |
| :-- | :-- | :-- |
| Étincelles sur les boosts | **Écartée** : poudreuse et onde de neige | Requis § 1 ; « ni étincelles ni éclats », tranché dans `particules.md` |
| Speed lines 2D | **Écartée** : renforcer les flocons 3D | Déjà remplacées par les flocons, sur demande |
| Rampes turbo | **Écartée** : chevrons sur les tremplins existants, sans effet de vitesse | « Laissées de côté » |
| ACES ou AgX | **À comparer**, pas imposé | `[ESSAI]` : blanc brûlé de 1,1 % à 0, mais saturation de 0,363 à 0,325 (ACES) et 0,318 (AgX) |
| 4 000 à 14 000 triangles, LOD des pilotes | **Déjà atteint ; pas de LOD** | Quatre pilotes ≈ 5 % des triangles d'une vue |
| Kitbashing `.glb` | **Écarté** | Aucun `.glb`, et 18 pièces articulées à refaire |
| Decals | **Remplacés** par `Trail` et la boîte de profondeur | Absents du moteur ici |
| Hitstop | **Optionnel, à 1 joueur** : gel de la pose, pas du temps | En écran partagé, il gèlerait tout le monde |
| Aberration chromatique, rayons lumineux | **Écartés** | Coût et inconfort pour peu de gain |
| Cuisson `.res` | **Conditionnelle** (lot 11) | 9 bolides se construisent en 0,5 s ; seule la piste pèse |
| Fallback Web | **Écarté** | Pas d'export Web ; tout vise déjà Compatibility |
| Serveur MCP Godot | **Inutile** | Aucun configuré ; `planche`, `vues` et `clips.py` suffisent |

## 2.3 Recommandations retenues
| Sujet | Choix |
| :-- | :-- |
| Personnages | Géométrie native `MeshKit`, enrichie |
| Intensité des effets | Moyenne, réglable de 0 à 1 ; se confirme au Go 2 |

---

# Phase 3 : plan par lots

```mermaid
flowchart LR
  L0[0 Charte] --> L1[1 Filet et mesure] --> L1b[1bis Profils et options] --> L2[2 Lumière]
  L2 --> L2b[2bis Traces dans la neige]
  L2 --> L3[3 MeshKit] --> L4[4 Pilote Trois-Skis]
  L4 --> G1{Go 1} --> L5[5 Huit autres]
  G1 --> L11[11 Allègement] --> L6[6 Surfaces et décor]
  L1b --> L7[7 FX de base] --> G2{Go 2} --> L8[8 Caméra] --> L9[9 Signalisation et HUD]
  L6 --> L10[10 Décor vivant]
```

**Règles communes à tous les lots**, pour ne pas les répéter :
* **Garde-fous `[ACTUEL]`** : `tools/check.sh` (code 0), `tools/telemetrie.sh` (courses identiques), `tools/clips.py` puis grille publiée.
* **Hors périmètre** : `Racer.tick()`, `STATS`, `Track.height()`, `CONTACT`, `OBSTACLES`, `AiDriver`, `course_*.gd`.
* **Réglages** dans un `.tres` avec bornes `@export_range`, comme `ancrage.tres`, et test des bornes comme `grounding_settings()`.
* **Retour arrière** : bascule dans le `.tres`, sinon `git revert` de la PR.
* **Perf** : relevé `F3` avant / après à 1 et 4 vues, dès le lot 1.
* **Tout ajout coûteux naît avec son option** (lot 1bis) et son réglage dans les trois profils. En Fluide, il est coupé ou presque gratuit.

## Lot 0 · Charte arcade mid-poly
1. **Type** : mise à jour SDD. Fixer la règle du jeu avant le code.
2. **Gain** moyen · **Effort** faible.
3. **Dépend de** : rien.
4. **Périmètre** : `requis-fonctionnels.md` § 1 `[ACTUEL]` ; `docs/specs/arcade-mid-poly.md`. Aucun code.
5. **Détails** : style, 8 matières, règle d'ombre (toujours teintée), règles d'effets, budgets. Corrige aussi la durée de descente.
6. **Exécution** : session cloud.
7. **Validation** : relecture. **Fini quand** aucune spec ne contredit la charte et que chaque règle est vérifiable.

## Lot 1 · Filet visuel et mesure
Deux PR : **1a** contrôle de rendu, **1b** mesure.

1. **Type** : pipeline-perf. Voir ce que la CI ne voit pas.
2. **Gain** élevé (il protège tout le reste) · **Effort** faible à moyen.
3. **Dépend de** : rien ; peut partir avant le lot 0.
4. **Périmètre** : `check.sh`, `ci.yml`, `clips.yml`, `clips.py` `[ACTUEL]` ; `scripts/diag.gd`, `scripts/banc.gd`. Hors périmètre : tout changement d'image.
5. **Détails**
   * 1a : rendre quelques images par piste sous `xvfb`, échouer sur `SHADER ERROR` ; même contrôle dans `clips.py` ; ajouter `materials/**` aux déclencheurs.
   * 1b : `F3` affiche FPS, temps d'image, appels, triangles, mémoire vidéo et particules réservées. `F4` (ou `-- --perf`) joue des courses fixes à 1 et 4 vues, et sort la médiane et le 95ᵉ centile. Voir `mesure-fps.md`.
6. **Exécution** : cloud pour 1a ; **PC de référence** pour la mesure de 1b.
7. **Validation** : un shader cassé exprès fait échouer la CI ; `F3` éteint, les clips sont identiques. **Fini quand** le tableau de référence FPS (5 pistes × 1 et 4 vues) est rempli.

## Lot 1bis · Profils graphiques et écran d'options
Deux PR : **profils** (sans menu, testables en ligne de commande), puis **écran d'options**.

1. **Type** : pipeline-perf. Le jeu tourne sur un PC de base, et chacun coupe ce qui lui coûte.
2. **Gain** élevé · **Effort** moyen.
3. **Dépend de** : 1.
4. **Périmètre** : `_views()` de `main.gd`, `Grounding.light()`, `project.godot`, titre et pause d'`overlay.gd`, distances de visibilité `[ACTUEL]` ; `scripts/qualite.gd`, `materials/qualite_{beau,equilibre,fluide}.tres` `[PROPOSITION]`. Hors périmètre : physique, IA, règles.
5. **Détails**

| Réglage | Beau = aujourd'hui | Équilibré (défaut) | Fluide |
| :-- | :-: | :-: | :-: |
| Échelle de rendu | 100 % | 85 % | 70 % |
| Anticrénelage | ×4, ×2 dès 3 vues | ×2 | ×2 |
| Ombres | 4096, 110 m, 2 cascades | 2048, 80 m, 2 cascades | 2048, 50 m, 1 cascade |
| SSAO | oui | non | non |
| Relief (octaves) | 4 | 3 | 2 |
| Traces dans la neige (lot 2bis) | 4 pilotes, creux et bourrelets | 4 pilotes, creux et bourrelets | 4 pilotes, teinte seule |
| Distance du décor | 100 % | 80 % | 55 % |
| Glow, effets d'écran (lots 2 et 7) | oui | effets seuls | non |
| **Triangles, Tremblant 1 vue** `[ESSAI]` | 1,64 M | **0,65 M** | **0,47 M** |
| **Temps de rendu, 2 pistes** `[ESSAI]`* | référence | **-29 à -46 %** | **-50 à -62 %** |

\* Rendu logiciel, sans carte graphique : l'ordre de grandeur est indicatif, à confirmer sur le PC de référence.

   * **Écran d'options**, depuis le titre et la pause, au clavier et à la manette : profil, puis chaque ligne séparément, limite 30 / 60 images, neige dans le vent, secousse de caméra. Effet immédiat.
   * Choix gardés dans `user://` ; fichier absent ou abîmé = profil par défaut. Clips, captures et simulations l'ignorent et restent en « Beau ».
   * Si la moyenne passe sous 45 FPS, le jeu **propose** un profil plus léger après l'arrivée. Jamais pendant la course.
   * **Pas d'option « sans ombres »** : elle éteint le soleil (§ 1.6). On propose « courtes ». L'ombre de saut et le repère de chute restent dans tous les profils, car ils servent à jouer.
   * Gain mesuré par réglage seul, à 1 vue : anticrénelage -59 %, échelle à 67 % -28 %, décor -26 %, ombres réduites -25 %, SSAO -2 %, relief ≈ 0. Ces deux derniers peuvent peser plus sur une vraie puce.
   * À corriger : à 80 %, des groupes entiers d'arbres nus disparaissent d'un coup. Il faut les découper en groupes plus petits.
6. **Exécution** : cloud pour coder ; **PC de référence** pour choisir les valeurs finales.
7. **Validation** : « Beau » rend les 8 clips « identiques » ; course identique dans les trois profils (nouveau test) ; fichier de réglages abîmé testé ; captures des trois profils par piste. **Fini quand** l'objectif de FPS de la charte est tenu sur le PC de référence, ou que l'écart restant est chiffré pour le lot 11.

![Trois profils à l'essai : Tremblant en haut, Vieux-Québec en bas](../captures/mid-poly-profils.jpg)

## Lot 2 · Lumière et couleur
**La [spec des ambiances](ambiances.md) fait foi** : une météo par piste. Ce qui suit est le plan d'origine.

1. **Type** : environnement. Relief lisible, neige non brûlée, ombres teintées.
2. **Gain** élevé, sur 100 % de l'image · **Effort** moyen.
3. **Dépend de** : 0 et 1.
4. **Périmètre** : `Decor.sky()`, `Grounding.light()`, les `look` de chaque piste, `sky.gdshader`, `glow_material()` `[ACTUEL]` ; `materials/ambiance.tres` + `scripts/ambiance.gd` `[PROPOSITION]`. Hors périmètre : teintes de ciel des 5 ambiances, SSAO et biais déjà calibrés.
5. **Détails**
   * Deux candidats sur captures : **A** linéaire avec soleil et ambiance baissés ; **B** ACES avec saturation remontée. Le meilleur devient le défaut.
   * Glow : seuil > 1,15 ; seuls lampes, anneaux de bonus et glace dépassent 1.
   * Brume de hauteur légère (`fog_height`), teintée par piste.
   * Exposé : exposition, saturation, contraste, glow, ratio soleil / ambiance, `actif`.
6. **Exécution** : cloud (`vues.tscn`), puis à l'œil sur un vrai écran.
7. **Validation** : 20 vues avant / après. **Fini quand** : neige brûlée ≤ 1 % hors soleil direct ; saturation moyenne au moins égale à `main` ; aucune ombre grise ; glace bleue toujours distincte.

![Trois courbes de tons à l'essai : toutes ternissent la palette actuelle](../captures/mid-poly-tonemapping.jpg)

## Lot 2bis · Traces dans la neige
1. **Type** : environnement. Chaque traîneau marque la neige ; à Whistler, il creuse une tranchée.
2. **Gain** élevé · **Effort** moyen.
3. **Dépend de** : 1bis (option) et 2 (teintes). Indépendant des personnages.
4. **Périmètre** : `track.gdshader`, `trail.gd`, l'appel à `Trail.push()` dans `Racer.visual()`, `piste.tres` `[ACTUEL]` ; `scripts/traces.gd` `[PROPOSITION]`. Hors périmètre : frottement, `Track.height()`, `Track.powder()`, IA. **Les traces sont purement visuelles** ; elles n'accélèrent ni ne freinent personne.
5. **Détails**

| Surface | Trace |
| :-- | :-- |
| Neige damée | Fine, peu profonde |
| Paroi de virage relevé | Rayure légère |
| Poudreuse des bords et des arrivées | Plus large et plus creuse |
| **Hors-piste de Whistler** | Tranchée : fond au shader, bourrelets irréguliers d'environ 20 cm en maillage |
| Falaises naturelles de Whistler | Oui, jusqu'au bord |
| Glace bleue, bois, tremplins, boîtes, saut de neige et de roc de Charlevoix | **Aucune** |
| En vol, éliminé | **Aucune** ; la trace reprend à la réception |

   * **Principe** `[ESSAI]` : une petite texture, une ligne par pilote et une colonne tous les 0,5 m, garde l'écart latéral, la profondeur et la largeur. Le shader de piste creuse et teinte la neige à cet endroit. Il connaît déjà la glace (`COLOR.a`) et le bois (`COLOR.g`), donc l'exclusion suit le dessin exact de la plaque de glace.
   * **Coût** `[ESSAI]` : mêmes triangles, mêmes appels de dessin ; environ +2 % de temps de rendu logiciel. Les traces durent **toute la course** sans coûter plus cher.
   * **Un dessin par bolide** : trois lignes pour le Trois-Skis et le Snowracer, deux pour les patins, une bande large pour la Soucoupe et le Tube. Le drift élargit la trace.
   * **Lisibilité** : teinte gris-bleu mate. Le premier essai, trop saturé, se confondait avec la glace bleue.
   * Les traces trop fines à l'écran s'estompent au lieu de scintiller ; fondu entre 55 et 110 m.
   * Stries damées de la texture à adoucir un peu : elles cachent les traces en ombre, à Montréal surtout.
   * Exposé : profondeur et largeur par surface, teinte, hauteur des bourrelets, distance de fondu, `actif`.
   * Reste à corriger après l'essai : le raccord entre bourrelets et fond à Whistler laisse voir des bandes claires.
6. **Exécution** : cloud, puis à l'œil.
7. **Validation** : tests d'abord : aucune marque écrite sur la glace, un tremplin, une boîte, ni en vol ; une marque écrite sur neige pour les 9 bolides et les 5 pistes ; course identique avec et sans. Puis `tools/check.sh`, `tools/telemetrie.sh`, les 8 clips et la grille. **Fini quand** on reconnaît le bolide à sa trace, que la glace bleue reste distincte, que rien ne scintille, et que les appels de dessin ne montent pas. **Retour arrière** : `actif = false` rend l'image du lot 2 ; à Whistler, l'ancien sillon revient.

![Traces à l'essai : Whistler, Charlevoix, Montréal](../captures/mid-poly-traces.jpg)

## Lot 3 · MeshKit : lissage et matières
1. **Type** : préparation modulaire. **Aucun pixel ne change.**
2. **Gain** faible seul, indispensable ensuite · **Effort** moyen.
3. **Dépend de** : 1.
4. **Périmètre** : `mesh_kit.gd`, `mask()`, le test du pochoir (`flow_test.gd:1343`) `[ACTUEL]` ; `shaders/pilote.gdshader`, `materials/pilote.tres` `[PROPOSITION]`.
5. **Détails**
   * `MeshKit.crease` : angle sous lequel deux faces se lissent ; 0 = facettes, valeur par défaut.
   * `MeshKit.matter` : numéro de matière écrit dans `UV.x`. Un seul matériau, **zéro appel de dessin en plus** `[ESSAI]`.
   * Matières : tissu mat, doudoune satinée, laine, combinaison, coque vernie, verre, peau / caoutchouc, métal.
   * Shader : rugosité et métal par matière, bord lumineux (Fresnel), dégradé vertical, givre selon la normale, `instance uniform flash`.
   * **Piège trouvé** `[ESSAI]` : le test du pochoir lit `stencil_mode`, qui n'existe pas sur un `ShaderMaterial`. Il plante. Il faut le réécrire en gardant la même exigence, et le dire dans la PR.
6. **Exécution** : cloud.
7. **Validation** : nouveaux tests : `crease = 0` rend le même maillage ; un cube garde ses arêtes à 40° ; normales de longueur 1. **Fini quand** les 8 clips sont « identiques ».

## Lot 4 · Personnage pilote : le Trois-Skis
1. **Type** : personnage. Prouver le rendu sur un bolide avant de généraliser.
2. **Gain** élevé en sélection, **modéré en course** (le pilote fait environ 110 px de haut en 720p) · **Effort** moyen.
3. **Dépend de** : 2 et 3. **Porte Go 1 à la fin.**
4. **Périmètre** : bolide 0 dans `rider_parts.gd` et `sled_models.gd`, aperçus d'`overlay.gd`. Hors périmètre : `RiderRig.BASE`, `POSE`, `layout()`, origines des pièces, échelle.
5. **Détails**
   * Lissage 50° pour le pilote, 40° pour le bolide ; teinte par facette supprimée ; matières attribuées.
   * Effort sur le **dos**, seul angle vu en course : casque, capuche, épaules, coutures. Arêtes adoucies là où `box()` est encore franc.
   * Budget : +15 % de triangles au plus, 12 400 au total.
   * Bascule facettes / lisse dans `pilote.tres`.
6. **Exécution** : cloud pour coder, relecture à l'œil pour le go.
7. **Validation** : `planche.tscn` de dos, de face, `--start`, `--tricks` ; clip `depart` ; raccord assis / articulé sans saut. **Fini quand** : même silhouette, visière, tissu et métal distincts à 5 m, appels inchangés.

> **Go 1** : on continue si le gain est net sur la planche **et** en course. Sinon, on règle le bord lumineux et le contraste avant d'aller plus loin.

## Lot 5 · Les huit autres bolides
1. **Type** : personnage.
2. **Gain** élevé · **Effort** moyen.
3. **Dépend de** : Go 1. Deux PR de quatre.
4. **Périmètre** : autres branches de `rider_parts.gd` et `sled_models.gd`, freineur du bobsleigh. Mêmes exclusions qu'au lot 4.
5. **Détails** : foulard de la Traîne et tresses du Snowracer animés dans le shader, base verrouillée, amplitude selon la vitesse. Visage et peau adoucis.
6. **Exécution** : cloud.
7. **Validation** : planche des 9 ; lecture des 4 couleurs de joueur en écran partagé. **Fini quand** aucun bolide ne garde l'ancien rendu et que toutes les pièces restent couvertes par le pochoir (test existant).

## Lot 6 · Surfaces et décor
Deux PR : **6a** surfaces et Vieux-Québec, **6b** les quatre autres pistes.

1. **Type** : environnement. Aplats propres, volumes tendus.
2. **Gain** élevé · **Effort** élevé.
3. **Dépend de** : 2 et 3.
4. **Périmètre** : `decor.tres`, `muret.tres`, `terrain.tres`, `piste.tres`, `_terrain()`, `_hills()`, `_mountain()`, `_fir_mesh()`, rochers `[ACTUEL]`. Hors périmètre : `Track.height()`, `_strip()`, rayons d'`OBSTACLES`.
5. **Détails**
   * Bruit : `tint_strength` et octaves en baisse sur la pierre ; variation large plutôt que mouchetures.
   * Lissage du terrain, des collines et des sapins ; arêtes franches sur les bâtiments.
   * Dégradé de hauteur dans `surface.gdshader` ; bords de piste et parois plus contrastés.
   * Neige posée sur les toits et les rochers en volumes doux.
6. **Exécution** : cloud, plus une passe à l'œil par piste.
7. **Validation** : `vues.tscn --stats` ; clips `terrasse`, `champlain`, `charlevoix`, `tremblant`, `whistler`. **Fini quand** : aucune moucheture sombre sur la neige, rien ne scintille en vidéo, triangles +5 % au plus.

## Lot 7 · FX arcade de base
1. **Type** : FX arcade. Le boost et le choc se sentent.
2. **Gain** élevé · **Effort** moyen.
3. **Dépend de** : 1 ; idéalement 3 pour le flash. **Porte Go 2 à la fin.**
4. **Périmètre** : signaux `event`, `glide`, `landed`, `puff`, `trick_landed` `[ACTUEL]` ; `scripts/juice_fx.gd`, `scripts/juice_settings.gd`, `materials/juice.tres`, `shaders/ecran.gdshader`, `shaders/onde.gdshader` `[PROPOSITION]`. Hors périmètre : `SnowFx` et son plafond.
5. **Détails**

```
Racer / Race ── signaux ──> JuiceFx ──> écran  : un ColorRect par vue, sous le HUD
   Race.cue(genre, pilote, force)   ├─> ondes  : pool de 6 anneaux de neige
   [PROPOSITION]                    └─> flash  : instance uniform du pilote touché
```
   * `cue` complète `event`, qui ignore les bonus ramassés et utilisés.
   * Écran : vignette teintée (bleu glace, or boost, rouge choc), fondue en 0,6 s au plus. **Aucun flash plein écran**, à cause de l'épilepsie ; seul le pilote touché s'éclaire, 80 ms.
   * Onde : anneau aplati sur la neige, même technique que `drop_shadow.gdshader`. Ce n'est pas une particule : le plafond tient.
   * Chaque vue ne montre que les effets de son pilote (calques, comme `LandingMark`).
   * `intensite` 0 à 1, plus une touche de comparaison instantanée.
6. **Exécution** : cloud, puis manette en main.
7. **Validation** : course identique avec et sans effets (même test que `snow()`) ; 200 demandes ne créent aucun nœud ; `intensite = 0` rend l'image d'avant ; `1` à 4 vues. **Fini quand** : la piste reste lisible à 385 km/h et chaque effet dure moins de 0,6 s.

> **Go 2** : confort après 10 minutes de jeu, lisibilité à 4 joueurs, 60 FPS tenus.

## Lot 8 · Caméra et ressenti
Deux PR : **8a** extraction à l'identique, **8b** réglages.

1. **Type** : préparation modulaire, puis FX arcade.
2. **Gain** moyen à élevé · **Effort** moyen.
3. **Dépend de** : Go 2.
4. **Périmètre** : `Race._cameras()`, `add_view()` `[ACTUEL]` ; `scripts/race_camera.gd` `[PROPOSITION]`. Hors périmètre : `Racer.shake` lu, jamais écrit ; miroir et vue arrière.
5. **Détails**
   * FOV à ressort avec dépassement de 3° au départ d'un boost.
   * Roulis de 3° au plus en virage, tiré de `Racer.lean()`.
   * Recul en vol, pour garder le repère de chute à l'image.
   * Secousse : bruit continu à graine fixe à la place des deux sinus.
   * Tout est multiplié par `intensite` ; à 0, la caméra d'aujourd'hui.
   * Gel de pose de 30 ms sur gros choc : à 1 joueur seulement, désactivé par défaut.
6. **Exécution** : cloud pour 8a ; **manette obligatoire** pour 8b.
7. **Validation** : 8a, 8 clips « identiques ». 8b, note Caméra 2 sur tous les clips, aucun à-coup au-delà d'un seuil testé. **Fini quand** deux personnes jouent 10 minutes sans gêne.

## Lot 9 · Signalisation et HUD
1. **Type** : FX arcade. On lit quoi viser.
2. **Gain** moyen · **Effort** moyen.
3. **Dépend de** : 7.
4. **Périmètre** : `Decor.pickup()`, `chevrons()`, lèvres des tremplins, bouclier, `hud.gd` `[ACTUEL]`. Hors périmètre : position et taille des bonus et tremplins.
5. **Détails** : anneaux de bonus pulsés ; chevrons défilants peints sur les tremplins, **sans effet de vitesse** ; bouclier Fresnel et aura de boost. HUD : vitesse amortie, jauge à ressort, rebond au changement de rang, style qui monte en comptant. Mise en page conservée.
6. **Exécution** : cloud.
7. **Validation** : `flow_test`, captures à 1 et 4 vues, note Affichage 2. **Fini quand** un tremplin se repère 1,5 s avant et que le HUD reste lisible sur neige blanche.

## Lot 10 · Décor vivant
1. **Type** : environnement.
2. **Gain** moyen · **Effort** faible à moyen.
3. **Dépend de** : 6.
4. **Périmètre** : `_flag()`, `_banner()`, `_fir_mesh()`, `crowd.gd` `[ACTUEL]` ; `shaders/souffle.gdshader` `[PROPOSITION]`. Hors périmètre : obstacles, qui restent immobiles.
5. **Détails** : balancement dans le vertex shader, déphasé par position, base verrouillée. Saut de la foule déplacé vers le GPU : il réécrit aujourd'hui un tiers des spectateurs à chaque image depuis le script. Ruban d'air court aux skis pendant un boost, maillage recyclé, coupé en vol.
6. **Exécution** : cloud.
7. **Validation** : clips reproductibles, temps script en baisse au `F3`. **Fini quand** : rien ne flotte ni ne se détache, et le coût ne monte pas.

## Lot 11 · Allègement (à faire avant le lot 6)
1. **Type** : pipeline-perf. Moins de triangles **dans tous les profils**, à image égale. **À avancer juste après le lot 1bis si l'objectif de FPS n'est pas tenu.**
2. **Gain** élevé sur un PC de base · **Effort** moyen.
3. **Dépend de** : relevés des lots 1 et 1bis.
4. **Périmètre** : `forest()`, `MeshKit.cyl()`, distances de visibilité, `ancrage.tres`, `main.gd` (MSAA) `[ACTUEL]`.
5. **Détails, par rentabilité attendue**
   1. Sapins : `cyl()` ferme toujours ses deux bouts, soit la moitié de ses triangles, le plus souvent cachés.
   2. Ombres : une version simplifiée des sapins et de la foule projette l'ombre à leur place. C'est plus de la moitié des triangles.
   3. Écran partagé : LOD des sapins plus proche, ombres plus courtes à 3 et 4 vues.
   4. Transitions de LOD tramées dans le shader.
   5. Cuisson des pistes, **seulement si** le chargement dépasse 3 s sur le PC de référence. Préférer un cache `user://` à des `.res` versionnés, qui gonfleraient le dépôt.
6. **Exécution** : cloud pour coder, PC de référence pour mesurer.
7. **Validation** : `-- --perf` avant / après. **Fini quand** le budget du § 4.1 est tenu à 4 vues sur Tremblant, la piste la plus lourde relevée.

---

# Phase 4 : budgets, risques, démarrage

## 4.1 Budgets
| Mesure | `[ACTUEL]` | Beau | Fluide, PC de base |
| :-- | --: | --: | --: |
| FPS, 1 et 2 joueurs | **jamais mesuré** | selon la carte | ≥ 60 |
| FPS, 4 joueurs | **jamais mesuré** | selon la carte | ≥ 30, viser 60 |
| Temps d'image, 95ᵉ centile, 1 joueur | jamais mesuré | – | ≤ 16,6 ms |
| Triangles, 1 vue | 0,43 à 1,64 M | ≤ 1,5 M | ≤ 0,6 M |
| Triangles, 4 vues | 2,23 à 5,56 M | ≤ 4 M | ≤ 2 M |
| Appels de dessin, 1 vue | 57 à 398 | ≤ 400 | ≤ 300 |
| Appels de dessin, 4 vues | 694 à 1 289 | ≤ 1 200 | ≤ 800 |
| Triangles par bolide | 6 822 à 14 118 (8 mesurés sur 9) | ≤ 14 500 | ≤ 14 500 |
| Particules réservées | 1 328 | 1 328, inchangé | ≤ 1 328, vent réductible |
| Couches d'effets plein écran par vue | 0 à 1 (Whistler) | ≤ 2 | 0 |
| Construction d'une piste | 2,0 à 2,7 s | ≤ 3 s | ≤ 3 s |
| Mémoire vidéo | jamais mesurée | à fixer après le lot 1 | à fixer après le lot 1 |

Ces plafonds sont des points de départ : le relevé FPS du lot 1 les confirme ou les corrige.

## 4.2 Cinq risques
| # | Risque | Parade |
| :-: | :-- | :-- |
| 1 | **Trop lent sur un PC de base**, surtout à 4 joueurs | Lots 1 et 1bis avant tout visuel ; lot 11 ferme ; chaque ajout a son option |
| 2 | **Shader cassé livré**, CI verte | Lot 1a |
| 3 | **La lumière ternit la palette** ou efface la glace bleue | Deux candidats chiffrés, bascule, critères du lot 2 |
| 4 | **Effets qui masquent la piste** à 385 km/h ou donnent mal au cœur | `intensite` 0 à 1, plafonds, Go 2 à la manette |
| 5 | **Le pilotage change en douce** en touchant `racer.gd` ou `race.gd` | Effets par signaux, extraction à l'identique, télémétrie |

## 4.3 Feuille de route
| Étape | Lots | PR | Jalon visuel |
| :-- | :-- | --: | :-- |
| Fondations | 0, 1, 1bis | 5 | FPS sur le PC de référence dans les trois profils |
| Premier choc visuel | 2, 2bis, 3, 4 | 4 | 20 vues, planche du Trois-Skis → **Go 1** |
| Sensations | 7 | 1 | Clips à 0 et à 1 → **Go 2** |
| Généralisation | 11, 5, 6 | 5 ou plus | Planche des 9, 5 pistes |
| Finition | 8, 9, 10 | 4 | Vidéo de présentation (`tools/video.sh`) |

## Limites de cet audit
* Aucune carte graphique ici : les comptes sont fiables, la fluidité n'a pas été jugée.
* L'essai des pilotes attribue les matières grossièrement ; c'est une preuve de principe, pas le rendu final.
* Blanc brûlé et saturation : une image par cas. Le lot 2 refait la mesure sur 20 vues.
* L'essai de course à droite ci-dessous monte le contraste : il **aggrave** un peu la neige brûlée de Tremblant (7,0 % à 7,7 %). C'est ce qui justifie de traiter l'exposition d'abord.

![Course : actuel à gauche, essai à droite](../captures/mid-poly-course.jpg)
