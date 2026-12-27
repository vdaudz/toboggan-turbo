"""Résume une sortie de --sim et sort avec 1 si une course manque ou si un temps est anormal.
Usage : times.py journal nombre_de_courses"""
import re
import sys

LO, HI = 34.0, 56.0   # secondes : au-delà, une piste est cassée (pas seulement déséquilibrée)
races = [l for l in open(sys.argv[1]) if l.startswith('course ')]
t = [float(x) for l in races for x in re.findall(r'\[\w+ \de (-?[\d.]+)', l)]
ok = [x for x in t if x > 0]
gone = sum(x < 0 for x in t)          # -1 : emporté par l'avalanche
n = sys.argv[1].rsplit('/', 1)[-1]
if not ok:
    sys.exit('%s : aucun temps' % n)
print('%-16s %d courses | %.1f à %.1f s, moyenne %.1f | éliminés %d/%d' % (n, len(races), min(ok), max(ok), sum(ok) / len(ok), gone, len(t)))
sys.exit(not (len(races) == int(sys.argv[2]) and len(t) == 4 * len(races) and LO < min(ok) and max(ok) < HI))
