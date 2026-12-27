"""Compare deux jeux de simulations (--sim) et imprime un tableau Markdown avant / après.

Usage : telemetrie.py dossier_avant dossier_après courses_attendues [--voulu]
Sort avec 1 si un seuil bloquant est dépassé, sauf avec --voulu (changement d'équilibre assumé).
Une course non terminée ou manquante bloque toujours.
"""
import glob
import os
import re
import sys

# Bruit mesuré sur 128 courses en ne changeant que le hasard des CPU (99 % des écarts) :
# temps moyen 0,30 s ; pire bolide 1,18 s ; chutes 36 % ; bousculades 12 %.
SEUIL_TEMPS = 0.5      # s, bloque
SEUIL_BOLIDE = 1.5     # s, bloque
SEUIL_CHUTES = 0.40    # avertit
SEUIL_BOUSC = 0.25     # avertit

NOMS = {'TROIS': 'Trois-Skis', 'SOUC': 'Soucoupe', 'TRAINE': 'Traîne Sauvage', 'SKEL': 'Skeleton', 'SNOWR': 'Snowracer',
        'TROTT': 'Trottinette', 'TUBE': 'Tube', 'BOB': 'Bobsleigh', 'LUGE': 'Luge olympique'}
PILOTE = re.compile(r'\[(\w+) (\d+)e ([\d.]+) \{(.*?)\}\]')


def lire(lignes):
    """Une entrée par course : {numéro: ligne}."""
    courses = {}
    for l in lignes:
        m = re.match(r'course (\d+) : ', l)
        if m:
            courses[int(m[1])] = l.strip()
    return courses


def resumer(courses):
    r = {'courses': len(courses), 'temps': [], 'bolides': {}, 'abandons': 0, 'chutes': 0, 'bousc': 0}
    for l in courses.values():
        for nom, place, temps, ev in PILOTE.findall(l):
            b = r['bolides'].setdefault(nom, {'temps': [], 'victoires': 0, 'courses': 0})
            b['courses'] += 1
            chutes = re.search(r'\bwipeout:(\d+)', ev)
            r['chutes'] += int(chutes[1]) if chutes else 0
            if float(temps) == 0.0:   # le jeu laisse 0 à qui n'a pas franchi l'arrivée
                r['abandons'] += 1
                continue
            r['temps'].append(float(temps))
            b['temps'].append(float(temps))
            b['victoires'] += place == '1'
        m = re.search(r'bousculades (\d+)', l)
        r['bousc'] += int(m[1]) if m else 0
    return r


def moyenne(v):
    return sum(v) / len(v) if v else None


def nombre(x, d=2):
    return '–' if x is None else (f'{x:.{d}f}').replace('.', ',')


def ecart(x, unite, d=2):
    return f'{x:+.{d}f}'.replace('.', ',').replace('-', '−') + ' ' + unite


def comparer(avant, apres, attendu, voulu=False):
    """Renvoie (markdown, bloqué)."""
    a, b = resumer(avant), resumer(apres)
    lignes, casse, derive, avertis = [], False, False, False

    def ligne(nom, x, y, e, seuil, etat):
        lignes.append(f'| {nom} | {x} | {y} | {e} | {seuil} | {etat} |')

    def temps(nom, va, vb, seuil):
        nonlocal derive
        x, y = moyenne(va), moyenne(vb)
        if x is None or y is None:
            ligne(nom, nombre(x), nombre(y), 'non comparable', f'± {nombre(seuil, 1)} s', '⚠️')
            return
        trop = abs(y - x) > seuil
        derive |= trop
        ligne(nom, nombre(x) + ' s', nombre(y) + ' s', ecart(y - x, 's'), f'± {nombre(seuil, 1)} s', ('🟠 voulu' if voulu else '❌') if trop else '✅')

    def compte(nom, x, y, seuil):
        nonlocal avertis
        trop = abs(y - x) > seuil * x if x else y > 0
        avertis |= trop
        ligne(nom, x, y, ecart(100 * (y - x) / x, '%', 0) if x else '–', f'± {seuil * 100:.0f} %', '⚠️' if trop else '✅')

    manque = attendu - b['courses']
    casse = manque != 0 or b['abandons'] > 0 or a['courses'] != attendu
    ligne('Courses simulées', a['courses'], b['courses'], '', attendu, '✅' if a['courses'] == b['courses'] == attendu else '❌')
    ligne('Pilotes non arrivés', a['abandons'], b['abandons'], '', 0, '❌' if b['abandons'] else '✅')
    temps('**Temps moyen**', a['temps'], b['temps'], SEUIL_TEMPS)
    noms = [n for n in NOMS if n in a['bolides'] or n in b['bolides']] + sorted((set(a['bolides']) | set(b['bolides'])) - set(NOMS))
    vide = {'temps': [], 'victoires': 0, 'courses': 0}
    for n in noms:
        temps(NOMS.get(n, n), a['bolides'].get(n, vide)['temps'], b['bolides'].get(n, vide)['temps'], SEUIL_BOLIDE)
    compte('Chutes', a['chutes'], b['chutes'], SEUIL_CHUTES)
    compte('Bousculades', a['bousc'], b['bousc'], SEUIL_BOUSC)

    bloque = casse or (derive and not voulu)
    if casse:
        titre = '❌ Des courses manquent ou ne se terminent pas'
    elif derive:
        titre = '🟠 Équilibre modifié, assumé par l\'étiquette `equilibre-voulu`' if voulu else '❌ Le jeu a dérivé'
    elif avant == apres:
        titre = '✅ Courses identiques, à la ligne près'
    else:
        titre = '⚠️ Rien de bloquant, un point à regarder' if avertis else '✅ Dans les tolérances'
    out = ['## Télémétrie : ' + titre, '', f'{attendu} courses, mêmes seeds avant et après.', '',
           '| Mesure | Avant | Après | Écart | Seuil | |', '| :-- | --: | --: | --: | --: | :-: |'] + lignes
    if derive and not voulu:
        out += ['', 'Changement voulu ? Ajouter l\'étiquette `equilibre-voulu` à la PR et dire pourquoi dans la description.']
    out += ['', '<details><summary>Victoires par bolide (très variables, à titre indicatif)</summary>', '', '| Bolide | Avant | Après |', '| :-- | --: | --: |']
    for n in noms:
        x, y = a['bolides'].get(n, vide), b['bolides'].get(n, vide)
        out.append(f"| {NOMS.get(n, n)} | {x['victoires']}/{x['courses']} | {y['victoires']}/{y['courses']} |")
    return '\n'.join(out + ['', '</details>']), bloque


def lire_dossier(d):
    lignes = []
    for f in sorted(glob.glob(os.path.join(d, 'sim*'))):
        with open(f, encoding='utf-8') as h:
            lignes += h.readlines()
    return lire(lignes)


if __name__ == '__main__':
    texte, bloque = comparer(lire_dossier(sys.argv[1]), lire_dossier(sys.argv[2]), int(sys.argv[3]), '--voulu' in sys.argv[4:])
    print(texte)
    sys.exit(1 if bloque else 0)
