"""Résume une sortie de --sim et sort avec 1 si une course manque ou si un temps est anormal.
Usage : times.py journal nombre_de_courses"""
import re
import sys

LO, HI = 34.0, 56.0   # secondes : au-delà, une piste est cassée (pas seulement déséquilibrée)


def juger(lignes, attendu):
    """Renvoie (résumé, tout va bien). Le jeu écrit -1 pour un pilote emporté par l'avalanche, 0 pour un non arrivé."""
    courses = [l for l in lignes if l.startswith('course ')]
    t = [float(x) for l in courses for x in re.findall(r'\[\w+ \de (-?[\d.]+)', l)]
    temps = [x for x in t if x >= 0]
    if not temps:
        return 'aucun temps', False
    texte = '%d courses | %.1f à %.1f s, moyenne %.1f | éliminés %d/%d' % (
        len(courses), min(temps), max(temps), sum(temps) / len(temps), len(t) - len(temps), len(t))
    return texte, len(courses) == attendu and len(t) == 4 * attendu and LO < min(temps) and max(temps) < HI


if __name__ == '__main__':
    with open(sys.argv[1], encoding='utf-8') as h:
        texte, bon = juger(h, int(sys.argv[2]))
    print('%-16s %s' % (sys.argv[1].rsplit('/', 1)[-1], texte))
    sys.exit(not bon)
