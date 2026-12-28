# Toboggan Turbo : règles de travail

Jeu Godot 4.7 en GDScript. Textes, commentaires et PR en français. `README.md` dit où régler quoi ; `docs/requis-fonctionnels.md` dit ce que le jeu doit faire.

## Pour chaque changement
1. **Spec** : pour une feature ou un changement de gameplay, copier `docs/specs/_modele.md` et le faire valider avant de coder. Pas de spec pour un petit correctif.
2. **Bug** : écrire d'abord un test qui échoue, puis corriger.
3. **Vérifier** : `tools/check.sh` doit sortir avec 0 avant chaque push.
4. **PR** : une branche et une PR par sujet, modèle rempli, preuve visuelle si l'écran change. Jamais de push direct sur `main`.

## Tests
* Ils vivent dans `tools/flow_test.gd` : une fonction par sujet, appelée dans `_ready()`, avec `check(condition, "ce qui est vérifié")`.
* Ne jamais assouplir ni retirer un test pour faire passer la CI. Si le comportement voulu a changé, le dire dans la PR.
* Une simulation est reproductible à seed égale : `godot --headless -- --sim=2 --seed0=7`.
* `check.sh` ne fait que 16 courses : trop peu pour juger l'équilibre. Pour ça, `tools/balance.sh 32` (128 courses).
* `tools/telemetrie.sh` compare les courses à `main` et bloque la PR si le jeu dérive. Ne jamais poser l'étiquette `equilibre-voulu` ni élargir un seuil sans l'accord de l'utilisateur. Seuils et bruit mesuré : `docs/specs/telemetrie.md`.
* Les outils Python ont leurs tests unitaires dans `tools/test_*.py`.

## Analyse vidéo
* La CI joint des clips avant / après à chaque PR qui touche au jeu. Pour une PR qu'on ouvre ou qu'on nous demande de regarder : analyser les clips qui changent avec `docs/grille-video.md`, puis publier la grille en commentaire.
* Les fichiers joints par la CI ne se téléchargent pas depuis une session cloud : tourner les mêmes clips avec `tools/clips.py terrasse whistler`, le rendu est reproductible. Nouvelle piste = nouveau clip (`CLIPS` dans `tools/clips.py` et la matrice de `.github/workflows/clips.yml`).
