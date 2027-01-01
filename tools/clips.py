#!/usr/bin/env python3
"""Clips avant / après : mêmes courses, mêmes seeds, mêmes moments (docs/specs/clips-video.md).

Usage : tools/clips.py [clip ...] [--ref origin/main] [--sortie build/clips]   (tous les clips par défaut)
Pour chaque clip : <clip>.mp4 (avant | après), <clip>.jpg (8 instants, avant au-dessus d'après), <clip>.json.
        tools/clips.py --tableau dossier   imprime le tableau Markdown des <clip>.json
Sans carte graphique, compter ~1 min par clip et par version, le double si le clip change (chaque version est refilmée).
"""
import argparse
import glob
import json
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POLICE = os.path.join(RACINE, 'assets/fonts/Barlow-Bold.ttf')
IPS = 30
IMAGES = 8
SEED = 5
BOLIDES = '0,5,7,2'
# clip : (piste, début s de course, durée s, ce qu'on y surveille). Début 0 = avant le décompte.
CLIPS = {
    'depart': ('quebec', 0, 7.0, 'Décompte, animations de départ, pilotes posés sur la neige'),
    'terrasse': ('quebec', 14.5, 4.5, 'Plongeon : caméra, quatre couloirs fermés'),
    'champlain': ('quebec', 23.5, 5.0, 'Virages serrés : lisibilité, murs traversés'),
    'arrivee': ('quebec', 43.0, 7.0, 'Ralenti, pilotes plantés dans la neige, affichage'),
    'montreal': ('montreal', 29.0, 5.0, 'Faux plat : on repart en poussant'),
    'charlevoix': ('charlevoix', 34.0, 5.0, 'Grande vitesse, fleuve, village'),
    'tremblant': ('tremblant', 28.5, 5.0, 'Snowpark : boîtes et sauts'),
    'whistler': ('whistler', 20.5, 7.0, 'Jauge, miroir, avalanche aux talons'),
}


def commande(projet, clip, film):
    piste, debut, duree, _ = CLIPS[clip]
    c = ['xvfb-run', '-a', '-s', '-screen 0 640x360x24', 'godot', '--path', projet, '--windowed', '--resolution', '640x360',
         '--rendering-driver', 'opengl3', '--fixed-fps', str(IPS), '--write-movie', film, '--quit-after', str(round(duree * IPS)),
         '--', '--auto=1', f'--seed={SEED}', f'--kinds={BOLIDES}', f'--piste={piste}']
    return c + ([f'--from={debut}'] if debut else [])


def tourner(projet, clip, film):
    journal = film + '.log'
    # whistler prend 8 à 10 min sur une machine lente de la CI (deux versions à la fois) ; le job entier est limité à 35 min
    with open(journal, 'w', encoding='utf-8') as j:
        code = subprocess.run(commande(projet, clip, film), stdout=j, stderr=subprocess.STDOUT, timeout=900).returncode
    with open(journal, encoding='utf-8', errors='replace') as j:
        texte = j.read()
    erreur = re.search('(SCRIPT|SHADER) ERROR', texte)   # Godot sort avec 0 malgré elles
    if code or erreur or not os.path.exists(film):
        debut = max(0, erreur.start() - 500) if erreur else -2000
        raise RuntimeError(f'{clip} : tournage raté (code {code})\n' + texte[debut:][:2000])


def ffmpeg(*a):
    return subprocess.run(['ffmpeg', '-v', 'error', '-nostats', '-y', *a], check=True, capture_output=True, text=True).stdout


def importer(projet):
    for _ in range(2):   # Godot plante parfois à l'import : une seule relance, comme tools/importer.sh
        r = subprocess.run(['godot', '--headless', '--verbose', '--path', projet, '--import'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           text=True, errors='replace', timeout=300)
        if r.returncode >= 0:   # négatif : arrêté par un signal
            break
        print(f'import de {projet} : Godot a planté (code {r.returncode})', file=sys.stderr, flush=True)
    if r.returncode:   # sans le journal, un arrêt de Godot en CI reste inexplicable
        raise RuntimeError(f'import de {projet} raté (code {r.returncode})\n' + r.stdout[-6000:])


def ecart(avant, apres):
    """Part des images qui diffèrent, 0..1. La taille de l'écart ne dit rien : un pilote enfoncé change peu de pixels."""
    s = ffmpeg('-i', avant, '-i', apres, '-lavfi', 'ssim=stats_file=-', '-f', 'null', '-')
    v = [float(x) for x in re.findall(r'All:([\d.]+)', s)]
    return sum(x < 1.0 for x in v) / len(v)


def comparer(films, refilmer, ecart=ecart):
    """Un écart ne compte que si chaque version, refilmée, redonne la même image.

    films : [avant, après] ; refilmer() rend deux nouvelles prises, appelé seulement si les premières diffèrent.
    Rend (résultat, les deux films à montrer)."""
    images = ecart(*films)
    if images == 0:
        return {'images': 0}, films
    autres = refilmer()
    bruit = [ecart(films[i], autres[i]) for i in (0, 1)]   # avant contre avant, après contre après
    r = {'images': images, 'bruit': bruit}
    if any(bruit):
        for paire in ((autres[0], films[1]), (films[0], autres[1]), tuple(autres)):
            if ecart(*paire) == 0:   # les deux versions donnent exactement le même film
                return {**r, 'images': 0}, list(paire)
    return r, films


def monter(clip, films, sortie):
    """films : [(étiquette, chemin)], avant puis après, ou après seul."""
    duree = CLIPS[clip][2]
    entrees = [x for _, f in films for x in ('-i', f)]
    # étiquette : version et temps du clip, au dixième
    texte = "drawtext=fontfile='%s':fontsize=20:fontcolor=white:box=1:boxcolor=black@0.7:boxborderw=5:x=(w-tw)/2:y=h-28:text='%s  %%{eif\\:trunc(t)\\:d},%%{eif\\:trunc(mod(t*10\\,10))\\:d} s'"
    prep = [f'[{i}:v]scale=800:450,{texte % (POLICE, e)}[v{i}]' for i, (e, _) in enumerate(films)]
    fin = '[v0][v1]hstack' if len(films) == 2 else '[v0]null'
    ffmpeg(*entrees, '-filter_complex', ';'.join(prep + [fin + ',format=yuv420p']), '-an', '-crf', '23', '-movflags', '+faststart', f'{sortie}/{clip}.mp4')
    pas = max(1, round(duree * IPS / IMAGES))
    choix = f"select='not(mod(n-{pas // 2},{pas}))',scale=480:-2,tile=4x2"
    if len(films) == 2:   # lignes : avant 1-4, après 1-4, avant 5-8, après 5-8
        bas = f"[a]split[a1][a2];[b]split[b1][b2];[a1]crop=iw:ih/2:0:0[x1];[b1]crop=iw:ih/2:0:0[x2];[a2]crop=iw:ih/2:0:ih/2[x3];[b2]crop=iw:ih/2:0:ih/2[x4];[x1][x2][x3][x4]vstack=4"
        g = ';'.join(prep + [f'[v0]{choix}[a]', f'[v1]{choix}[b]', bas])
    else:
        g = ';'.join(prep + [f'[v0]{choix}'])
    ffmpeg(*entrees, '-filter_complex', g, '-frames:v', '1', '-update', '1', '-q:v', '3', f'{sortie}/{clip}.jpg')


def pct(x):
    return f'{max(1, round(x * 100)) if x else 0} %'


def verdict(r):
    if r['images'] is None:
        return '🆕 pas de version avant'
    bruit = r.get('bruit', [0, 0])
    if r['images'] == 0:
        return '✅ identique, après une prise instable' if any(bruit) else '✅ identique'
    if any(bruit):
        return f"⚠️ prises instables : {pct(r['images'])} des images changent, mais aussi sans changer de version (avant {pct(bruit[0])}, après {pct(bruit[1])})"
    return f"👀 {pct(r['images'])} des images changent"


def tableau(resultats, liens=None):
    liens = liens or {}
    out = ['## Clips avant / après', '', '| Clip | À surveiller | Écart à l\'image | Voir |', '| :-- | :-- | :-- | :-- |']
    for c in CLIPS:
        voir = ' · '.join(f'[{nom}]({liens[f"{c}.{ext}"]})' for nom, ext in (('vidéo', 'mp4'), ('images', 'jpg')) if f'{c}.{ext}' in liens)
        etat = verdict(resultats[c]) if c in resultats else '❌ tournage raté, voir le journal'
        out.append(f'| {c} | {CLIPS[c][3]} | {etat} | {voir or "–"} |')
    return '\n'.join(out + ['', 'Avis seulement : ces clips ne bloquent rien. Grille d\'analyse : `docs/grille-video.md`.'])


def main():
    p = argparse.ArgumentParser()
    p.add_argument('clips', nargs='*')
    p.add_argument('--ref', default='origin/main')
    p.add_argument('--sortie', default=os.path.join(RACINE, 'build/clips'))
    p.add_argument('--tableau')
    p.add_argument('--liens', help='fichier JSON {nom de fichier: adresse}')
    a = p.parse_args()
    if a.tableau:
        r = {}
        for f in glob.glob(os.path.join(a.tableau, '**', '*.json'), recursive=True):
            c = os.path.basename(f)[:-5]
            if c in CLIPS:
                with open(f, encoding='utf-8') as h:
                    r[c] = json.load(h)
        liens = {}
        if a.liens:
            with open(a.liens, encoding='utf-8') as h:
                liens = json.load(h)
        print(tableau(r, liens))
        return 0
    inconnus = set(a.clips) - set(CLIPS)
    if inconnus:
        p.error('clip inconnu : ' + ', '.join(sorted(inconnus)))
    os.makedirs(a.sortie, exist_ok=True)
    clips = a.clips or list(CLIPS)
    ancien = subprocess.run(['git', '-C', RACINE, 'show', a.ref + ':scripts/main.gd'], check=True, capture_output=True, text=True).stdout
    rates = 0
    with tempfile.TemporaryDirectory() as d:
        avant = os.path.join(d, 'avant')
        versions = [('après', RACINE)]
        if '"--seed="' in ancien:   # sans seed fixe, la version de départ filmerait une course au hasard
            subprocess.run(['git', '-C', RACINE, 'worktree', 'add', '-q', '--detach', avant, a.ref], check=True)
            versions.insert(0, ('avant', avant))
        try:
            for _, v in versions:
                importer(v)

            def film(clip, i, prise=1):
                f = os.path.join(d, f'{clip}{i}-{prise}.avi')
                tourner(versions[i][1], clip, f)
                return f

            with ThreadPoolExecutor(2) as pool:   # le rendu sans carte graphique prend déjà plusieurs cœurs
                plans = [(c, [pool.submit(film, c, i) for i in range(len(versions))]) for c in clips]
                for clip, prises in plans:
                    try:
                        films = [t.result() for t in prises]
                        r = {'images': None}
                        if len(films) == 2:
                            r, films = comparer(films, lambda: list(pool.map(lambda i: film(clip, i, 2), (0, 1))))
                        monter(clip, [(e, f) for (e, _), f in zip(versions, films)], a.sortie)
                        with open(os.path.join(a.sortie, clip + '.json'), 'w', encoding='utf-8') as h:
                            json.dump(r, h)
                        for f in glob.glob(os.path.join(d, f'{clip}[01]-*.avi')):
                            os.remove(f)
                        print(clip, ':', verdict(r), flush=True)
                    except (RuntimeError, subprocess.SubprocessError) as e:
                        rates += 1
                        print(clip, ': ÉCHEC', e, getattr(e, 'stderr', '') or '', file=sys.stderr, flush=True)
        finally:
            if len(versions) == 2:
                subprocess.run(['git', '-C', RACINE, 'worktree', 'remove', '--force', avant])
    return 1 if rates else 0


if __name__ == '__main__':
    sys.exit(main())
