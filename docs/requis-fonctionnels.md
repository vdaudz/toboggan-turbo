# 🛷 Toboggan Turbo — Requis Fonctionnels

## 1. Vision & Résumé
* **Titre de travail :** *Toboggan Turbo* (ou *Glissade Extrême : La Course des Tuques*)
* **Genre :** Course d'arcade hivernale en descente pure (Point A à Point B, **sans tours**).
* **Durée d'une descente :** 37 à 50 secondes (rythme frénétique, revanche immédiate).
* **Plateforme & Multijoueur :** PC, y compris de base, sans carte graphique dédiée ; **écran partagé local jusqu'à 4 joueurs**. [Trois profils graphiques](specs/profils-graphiques.md), Équilibré par défaut, et écran d'options au titre et en pause ; [objectifs de fluidité](specs/arcade-mid-poly.md#fluidité).
* **Direction artistique :** **arcade mid-poly**, semi-PBR stylisé et sans contour, inspiré de l'hiver québécois (neige poudreuse, glace bleue, tuques colorées, bois chaleureux). Formes lissées, matières distinctes ; les pilotes et traîneaux sont plus détaillés que le décor, d'après la planche de concepts. Règles : [charte](specs/arcade-mid-poly.md). Le jeu y passe lot par lot.
* **Effets visuels :** Uniquement naturels et hivernaux — gros nuages de neige poudreuse et éclats de glace (aucun feu, aucune étincelle ni flamme de fusée). Les flocons s'étirent avec la vitesse, la gerbe part vers l'extérieur du virage, et un nuage de poudreuse salue la glace, les réceptions et les figures réussies. Les traîneaux laissent des traces dans la neige, profondes à Whistler, aucune sur la glace bleue ni les sauts construits (à venir sur les pistes damées).

---

## 2. Contrôles & Gameplay (Manette)

| Action | Touche Manette | Comportement |
| :--- | :--- | :--- |
| **Direction** | **Left Stick** (Gauche/Droite) | Dirige le traîneau avec l'inertie propre au véhicule. |
| **Drift / Dérapage** | **Right Stick** (Gauche/Droite) | Dérapage contrôlé dans les courbes. Maintenir le drift charge une jauge de **Drift Boost** (relâcher pour accélérer). |
| **Saut** | **A / Croix** | Grand saut juste avant une lèvre (crête, paroi). Les tremplins lancent seuls ; ailleurs, sans A, le saut reste petit. |
| **Truc aérien spécial** | **Y / Triangle** (tenir) | Une figure par traîneau (*Superman seat grab Indian air*, périlleux arrière arqué, *Method tweak*, *Kickflip*, Trophée, *Tailwhip*, vrille 360 et plus, *Barrel roll*, *Can can*). Réussie : vitesse ×1,4 pendant 1 s et points de style (classement distinct, « Prix du style »). Trop tard : chute. |
| **Vue arrière** | **Croix directionnelle bas** (tenir) | Montre ce qui suit ; relâcher ramène la vue avant. Sur toutes les pistes. |
| **Utiliser un Bonus** | **X / Carré** ou **RB / R1** | Active l'objet arcade ramassé sur la piste. |

### Mécaniques clés
* **Glace bleue :** Plaques de glace vive au sol qui procurent une accélération immédiate : vitesse ×1,4 pendant 1 s, puis un élan qui dure (cumulable avec le *Drift Boost*).
* **Bousculades fortes :** Les contacts entre joueurs provoquent de vraies poussées latérales permettant d'envoyer un adversaire dans un banc de neige ou une barrière.
* **Perte de contrôle :** après un choc (obstacle, figure ratée, bousculade, mur percuté fort), drifts alternés de plus en plus petits et direction qui revient en 1 à 1,6 s. Un gros choc commence par un tour complet.
* **Départ & Arrivée :** Départ synchronisé (`3-2-1-GO`) au sommet et zone de freinage comique à l'arrivée (bancs de neige/matelas de sécurité) avec ralenti pour le gagnant.

---

## 3. Les 9 Traîneaux & Pilotes
* Chaque joueur peut choisir n'importe quel traîneau (**doublons autorisés**).
* Un **code de couleur** distinct différencie automatiquement les joueurs (ex. P1 Rouge, P2 Vert, P3 Bleu, P4 Orange/Jaune).

| Traîneau | Casque du Pilote | Archétype | Particularité |
| :--- | :--- | :--- | :--- |
| **Le Trois-Skis** | Motocross + lunettes | Précision & Drift | Excellente tenue en berme, très maniable. |
| **La Soucoupe** | Snowboard + lunettes | Agile & Toupies | Accélération vive, rotations amples, légère lors des bousculades. |
| **La Traîne Sauvage** | Hockey avec grille | Lourd & Bulldozer | Grande inertie, domine les impacts latéraux et ralentit peu dans la neige molle. |
| **Le Skeleton** | Moto intégral | Vitesse pure | Luge plate (type carpette, **sans rails**) tête la première. Vitesse maximale sur glace bleue. |
| **Le Snowracer** | Tuque à pompon sur casque + lunettes | Polyvalent & solide | Luge baquet en plastique, un levier de frein de chaque côté. |
| **La Trottinette** | Bol de skate | Reine des sauts | Trottinette sur skis, pilotée debout. |
| **Le Tube** | Aviateur + lunettes rondes | Rebonds & vrilles | Pneu gonflable, glisse large, repart aussitôt après un choc. |
| **Le Bobsleigh** | Intégral blanc | Fusée à deux | Un joueur ; le freineur est un coéquipier décoratif. |
| **La Luge Olympique** | Rétro à visière bulle | Glace & belles lignes | Luge en bois, couché sur le dos, pieds devant. |

* **Départs animés** : 2 s après le GO, propres à chaque bolide, sans effet sur la conduite.

---

## 4. Bonus Arcade
Des boîtes/icônes flottantes sont réparties sur la descente :
1. **Chocolat Chaud Turbo** : Boost de vitesse instantané.
2. **Boule de Neige** : Projectile lancé devant soi pour faire valser un adversaire.
3. **Cône Orange** : Piège déposé derrière le traîneau qui ralentit fortement celui qui le percute.
4. **Tuque Aimantée / Bouclier** : Protège d'une bousculade ou d'un obstacle pendant quelques secondes.

---

## 5. Structure des Parties : Mode « Coupe » (à venir)
* Une coupe enchaîne **4 descentes distinctes (37 à 50 secondes chacune)**.
* **Points par manche :** `1er = 10 pts`, `2e = 6 pts`, `3e = 4 pts`, `4e = 2 pts`.
* **Rythme rapide :** Tableau des scores bref entre chaque piste et bouton **Revanche** instantané à la fin de la coupe.

### Choix de la piste
* Titre → **piste** → traîneaux → course. Vignette, description, difficulté en étoiles, tracé vu du ciel.
* Après la course : revanche, autre traîneau ou autre piste.

### Les pistes
1. **Vieux-Québec & Le Carnaval** (≈ 45 s, fin de journée rosée) : murs de la haute-ville et porte Saint-Louis, arches lumineuses et raccourci sur les remparts, glissade de la Terrasse à quatre couloirs fermés (2e tiers), faux plat sur la promenade Dufferin au pied du Château Frontenac, virages serrés du Petit-Champlain, funiculaire, chute Montmorency, Place Royale.
2. **Montréal** : mont Royal, centre-ville, Grande Roue du Vieux-Port, ruelles étroites de Rosemont et leurs triplex à escaliers. Faux plat où l'élan s'épuise : chacun repart en poussant, comme au départ. Plongeon final vers le Stade olympique.
3. **Charlevoix** : le Massif, large et rapide, face au fleuve glacé : baleines, traversier, cargos. Skieurs décoratifs. Saut secret. Arrivée dans un petit village au bord de la plage gelée.
4. **Tremblant** : sommet semi-alpin, forêt, snowpark (trois lignes de sauts, boîtes à glisser), village coloré en bas.
5. **Whistler** : la plus difficile. Hors-piste dans la grosse poudreuse, sans piste tracée : bol et glacier de 60 m de large, falaises naturelles de 10 à 21 m (assez de vol pour une figure), îlots de roc, couloir obligatoire entre deux murailles de granit, puis sapins.
6. **Les Gorges de Glace** (à venir) : canyon gelé façon bobsleigh, bermes très relevées, tunnel de glace et longues zones de glace bleue.

### Avalanche (Whistler)
* Elle suit la course. Le pilote rattrapé est **éliminé** : classé dernier, il regarde le meneur jusqu'à la fin.
* **C'est la lenteur qui condamne.** Les trois premières erreurs ne coûtent que le temps perdu, avec un répit (10 s en facile, 8 s en moyen, 5 s en difficile) où elle reste à 12 m au moins. À la **quatrième**, elle colle aux talons et le répit disparaît, sans freiner le traîneau. Une erreur, c'est percuter un obstacle ou rater une figure ; le coup d'un rival ne compte pas.
* Elle emporte environ 4 CPU moyens sur 10 quand ils courent entre eux. Une descente propre lui échappe en facile et en moyen ; en difficile, il faut aussi un bolide rapide ou de l'élan (figures, bonus, drifts).
* Vitesse de croisière selon le niveau : **43, 47 et 52 m/s**.
* On la voit venir : une **barre de proximité** se remplit, puis un **miroir** s'ouvre à moins de 60 m, avec alerte et tremblement.

---

## 6. Interface en jeu (HUD)
* **Barre de progression** de la descente (`0%` à `100%`) et chronomètre.
* **Position** en temps réel (`1er`, `2e`, `3e`, `4e`).
* **Jauge de Drift Boost / Vitesse**.
* **Icône du bonus** actuellement en main.