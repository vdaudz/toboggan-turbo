"""Agrège les sorties de --sim pour tools/balance.sh."""
import re
import sys

T = {}
SHORT = dict(zip(['TROIS', 'SOUC', 'TRAINE', 'SKEL', 'SNOWR', 'TROTT', 'TUBE', 'BOB', 'LUGE'], range(9)))
OUT = [0] * 9   # emportés par l'avalanche ; comptés 60 s dans la moyenne
for f in sys.argv[1:]:
    for l in open(f):
        if l.startswith('course '):
            for k in re.findall(r'\[(\w+) \de -1\.00', l):
                OUT[SHORT[k]] += 1
        if ' pointe ' in l and 'courses' in l:
            x = [float(v) for v in re.findall(r'[\d.]+', l[18:].replace('0-50', ''))]
            t = T.setdefault(l[:18].strip(), [0] * 7)
            for i in range(4):
                t[i] += x[i] * x[4]
            for i in range(4, 7):
                t[i] += x[i]
for i, (k, t) in enumerate(T.items()):
    n = max(t[4], 1)
    print('%-18s pointe %3d km/h | 0-50 m %.2f s | virages %.2f s | plongeons %.2f s | moyenne %.2f s | victoires %2d/%2d (%d %%)%s'
          % (k, t[0] / n, t[1] / n, t[2] / n, t[3] / n, t[5] / n, t[6], t[4], 100 * t[6] / n, ' | éliminé %d' % OUT[i] if sum(OUT) else ''))
