# Grille d'analyse des clips

Pour juger les clips d'une PR (`tools/clips.py`). C'est un **avis** : il ne bloque jamais un merge.

## Méthode
1. Lire le but de la PR et son « Ne doit pas changer ».
2. Un clip « identique » l'est au pixel près : le noter ainsi, sans le rejuger.
   « Identique, après une prise instable » aussi : les deux versions ont donné exactement le même film, une prise a dérapé.
3. « Prises instables » : la même version change d'un tournage à l'autre. Ne pas attribuer l'écart à la PR ; juger les images, et le dire dans le commentaire.
4. Pour les autres, ouvrir la planche (`.jpg`, avant au-dessus d'après), puis extraire des images de la vidéo en taille réelle là où un doute existe :
   `ffmpeg -ss 2.5 -i depart.mp4 -frames:v 1 image.png`
5. Noter chaque critère. **Toute note sous 2 cite le clip et la seconde.** Ne pas conclure sans avoir vu : écrire « pas visible ».
6. Séparer ce que la PR a causé de ce qui existait avant.

## Critères
| Critère | 2 | 1 | 0 |
| :-- | :-- | :-- | :-- |
| **Caméra** | Pilote cadré, horizon stable | Gêne brève | Pilote perdu, caméra dans le décor |
| **Lisibilité** | On voit où aller à l'avance | Virage ou obstacle vu tard | On ne comprend pas la piste |
| **Contacts** | Traîneau posé, rien ne se traverse | Léger enfoncement ou flottement | Pilote enfoncé, volant ou dans un mur |
| **Animations** | Poses naturelles, transitions nettes | Un à-coup | Membre tordu, pose figée |
| **Affichage** | Tout est lisible, rien ne se chevauche | Un texte gêne un instant | Information cachée ou coupée |

Exemple de « Contacts 0 », obtenu en enfonçant exprès le pilote de 45 cm (avant, après) : les skis disparaissent.

![Skis visibles avant, enfoncés après](captures/clip-defaut.jpg)

## Commentaire à publier
> **Analyse vidéo** : Caméra 2 · Lisibilité 2 · Contacts 1 · Animations 2 · Affichage 2
>
> * Contacts, *champlain* 2,5 s : le patin gauche entre dans la paroi. Nouveau dans cette PR.
>
> Pas jugé : le son, la fluidité ressentie, le plaisir.

## Limites
* Huit images par clip : un défaut très bref peut passer entre deux.
* Une seule vue de CPU, en 640×360 : l'écran partagé et la netteté fine ne sont pas couverts.
* Les temps se lisent sur l'étiquette noire en bas de l'image (temps du clip) ; le chrono du jeu est en haut.
