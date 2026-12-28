# Whistler hors-piste, avalanche agressive et rétroviseur

**But :** à Whistler, on fuit une avalanche dans la grosse poudreuse, sans piste tracée, et on la voit arriver.

Ambiance (photos fournies par l'auteur) : neige vierge et ondulée, barres rocheuses éparses, couloir entre deux murailles de granit brun, ciel d'un bleu profond.

> Choix de l'auteur du dépôt : un pilote moyen sur deux emporté, miroir automatique, couloir obligatoire, livré dans la PR des nouvelles pistes.

## Critères d'acceptation

| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | **Hors-piste** : poudreuse profonde partout, sans trace damée, muret, glace bleue ni drapeau, de la crête jusqu'aux derniers sapins. Chaque traîneau y creuse son sillon et soulève un panache | test, image |
| 2 | **Terrain libre** : au moins 60 m de large dans le bol et le glacier, relief naturel (bosses, creux, arêtes), îlots de roc qui séparent au moins deux passages. L'entonnoir et le couloir exposé restent obligatoires | test, image |
| 3 | **Falaises naturelles** : le sol se dérobe au bord d'une barre rocheuse irrégulière. Aucune rampe ne monte avant le vide ; on tombe d'au moins 6 m et la poudreuse amortit | test, image |
| 4 | **Avalanche agressive** : elle charge par vagues et rattrape. Elle emporte 40 à 60 % des CPU de niveau moyen. Une descente propre y échappe | test, simulation |
| 5 | **On la voit venir** : un petit miroir s'ouvre en haut de la vue quand elle est à moins de 60 m, au moins 2 s avant d'être emporté ; puis la vague passe sur le pilote | test, vidéo |
| 6 | **Barre de proximité**, à Whistler seulement : une jauge verticale se remplit quand l'avalanche approche (vide à 120 m, pleine au contact), passe du blanc au rouge et bat de plus en plus vite | test, image |
| 7 | **Rétroviseur** : tenir croix bas (S au clavier 1, É ou / au clavier 2) montre l'arrière ; relâcher ramène aussitôt la vue avant. Sur toutes les pistes, à 1 comme à 4 joueurs, sans changer la conduite | test, image |

## Ne doit pas changer
* Vieux-Québec : courses identiques à `main`, à la ligne près (`tools/telemetrie.sh`)
* Montréal, Charlevoix et Tremblant : courses identiques à seed égale, avant et après
* Commandes existantes ; `↓` reste la touche de drift du clavier 2, d'où l'autre touche pour son rétroviseur
* Une course se termine toujours, même si tout le monde est emporté

## Hors sujet
* Mode Coupe
* Avalanche sur les autres pistes
