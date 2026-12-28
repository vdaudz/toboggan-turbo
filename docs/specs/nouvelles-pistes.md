# Quatre nouvelles pistes et choix de la piste

**But :** on choisit sa descente parmi cinq, chacune avec son décor, son rythme et sa surprise.

> Écrite en cours de réalisation : la règle « spec avant code » est arrivée sur `main` après le début du travail.

## Critères d'acceptation

### Choix de la piste
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 1 | Titre → piste → traîneaux → course. L'écran montre vignette, description, difficulté (étoiles), longueur, dénivelé et tracé | test, image |
| 2 | Après la course : revanche sur la même piste, ou changer de piste, ou de traîneau, au clavier et à la manette | test |
| 3 | Sur chaque piste : pas de croisement, tous les bonus se ramassent, départ et arrivée fonctionnent, 0 erreur de script | test, simulation |
| 4 | Un bon CPU met entre 35 et 50 s ; aucun des 9 traîneaux ne prend plus de 3 s de retard moyen sur les pistes sans avalanche | simulation |

### Montréal (3 étoiles)
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 5 | Dans l'ordre : mont Royal, centre-ville, Grande Roue, ruelles de Rosemont avec triplex et escaliers, Stade olympique | image |
| 6 | Au faux plat après les ruelles, chaque pilote ralentit, repart une seule fois en poussant, puis atteint le plongeon final | test |

### Charlevoix (1 étoile)
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 7 | Piste large (20 m et plus partout), face au fleuve avec glaces, baleines, traversier et cargos | test, image |
| 7b | L'arrivée est dans un petit village au bord du fleuve : maisons et église à gauche, plage gelée à droite. Pas de quai dans l'eau | image |
| 8 | Les skieurs sont décoratifs : ils s'écartent et ne changent jamais une course | test |

### Tremblant (3 étoiles)
| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 9 | Sommet semi-alpin aux arbres givrés, snowpark, puis village coloré en bas | image |
| 10 | Le snowpark offre trois lignes de sauts et des boîtes ; glisser une boîte donne du style et un élan | test |

### Whistler (5 étoiles)
> Refait depuis en hors-piste : voir `whistler-hors-piste.md`, qui prime en cas de différence.

| # | Critère | Vérifié par |
| :-- | :-- | :-- |
| 11 | Bol au moins 3 fois plus large que le couloir ; falaises, couloir en entonnoir, 30 obstacles ou plus, sillons dans la poudreuse | test, image |
| 12 | L'avalanche élimine le pilote rattrapé : classé dernier, il suit le meneur, et le tableau affiche « enseveli » | test |
| 13 | L'avalanche menace sans être injuste : ~~elle emporte de 2 à 25 % des CPU~~ remplacé par `whistler-hors-piste.md`, critère 4 | simulation |

## Ne doit pas changer
* **Le Vieux-Québec** : à seed égale, courses et trajectoires identiques à `main`, à la ligne près (`tools/telemetrie.sh`, 128 courses)
* Conduite, figures, bonus, départs et points des 9 traîneaux
* Le coût d'affichage : pas plus de 1,5 fois le Vieux-Québec, en une et en quatre vues

## Hors sujet
* Le mode Coupe (enchaînement de pistes) : prochaine PR
* De nouveaux traîneaux ou bonus
* Musique propre à chaque piste
