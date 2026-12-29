# Whistler hors-piste, avalanche agressive et rétroviseur

**But :** à Whistler, on fuit une avalanche dans la grosse poudreuse, sans piste tracée, et on la voit arriver.

Ambiance (photos fournies par l'auteur) : neige vierge et ondulée, barres rocheuses éparses, couloir entre deux murailles de granit brun, ciel d'un bleu profond.

> Choix de l'auteur du dépôt : deux erreurs = emporté et davantage de pilotes éliminés (d'abord « un sur deux », relevé après essai), falaises plus hautes, miroir automatique, couloir obligatoire, livré dans la PR des nouvelles pistes.

> Révisé ensuite par l'auteur : quatre erreurs au lieu de deux, et le retard comme cause principale, puis 43, 47 et 52 m/s et un répit propre à chaque niveau. Le critère 4 est à jour.

## Critères d'acceptation

| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | **Hors-piste** : poudreuse profonde partout, sans trace damée, muret, glace bleue ni drapeau, de la crête jusqu'aux derniers sapins. Chaque traîneau y creuse son sillon et soulève un panache | test, image |
| 2 | **Terrain libre** : au moins 60 m de large dans le bol et le glacier, relief naturel (bosses, creux, arêtes), îlots de roc qui séparent au moins deux passages. L'entonnoir et le couloir exposé restent obligatoires | test, image |
| 3 | **Falaises naturelles** : le sol se dérobe au bord d'une barre rocheuse irrégulière. Aucune rampe ne monte avant le vide ; on tombe d'au moins 10 m, avec au moins 1,3 s de vol : assez pour une figure complète avec chaque bolide. Jamais plaqué au sol ; réception dégagée | test, image |
| 4 | **Avalanche agressive** : ~~deux erreurs et elle emporte le pilote ; 60 à 80 % des CPU moyens emportés~~ remplacé : c'est surtout la lenteur qui condamne. Une à trois erreurs (obstacle percuté, figure ratée) ne coûtent que le temps perdu et se rattrapent au moins 85 fois sur 100 en facile et en moyen, rarement en difficile, grâce à un répit de 10, 8 ou 5 s selon le niveau ; à la quatrième, elle colle aux talons, sans freiner le traîneau. 25 à 50 % des CPU moyens emportés quand ils courent entre eux. Elle va à 43, 47 ou 52 m/s selon le niveau. Une descente propre y échappe en facile et en moyen, pas toujours en difficile | test, simulation |
| 5 | **On la voit venir** : un petit miroir s'ouvre en haut de la vue quand elle est à moins de 60 m, au moins 2 s avant d'être emporté ; puis la vague passe sur le pilote | test, vidéo |
| 6 | **Barre de proximité**, à Whistler seulement : une jauge verticale se remplit quand l'avalanche approche (vide à 120 m, pleine au contact), passe du blanc au rouge et bat de plus en plus vite | test, image |
| 7 | **Rétroviseur** : tenir croix bas (S au clavier 1, É ou / au clavier 2) montre l'arrière ; relâcher ramène aussitôt la vue avant. Sur toutes les pistes, à 1 comme à 4 joueurs, sans changer la conduite | test, image |
| 8 | **Rien ne barre la piste** : aucun décor ne coupe le passage ni la vue | test |

## Ne doit pas changer
* Vieux-Québec : courses identiques à `main`, à la ligne près (`tools/telemetrie.sh`)
* Montréal, Charlevoix et Tremblant : courses identiques à seed égale, avant et après
* Commandes existantes ; `↓` reste la touche de drift du clavier 2, d'où l'autre touche pour son rétroviseur
* Une course se termine toujours, même si tout le monde est emporté

## Hors sujet
* Mode Coupe
* Avalanche sur les autres pistes
