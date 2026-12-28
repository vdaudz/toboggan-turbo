"""Plan et profil des pistes, d'après scripts/course_*.gd : tools/plan.py [sortie.png]. Requiert matplotlib.
Signale les endroits où une piste passe trop près d'elle-même."""
import math, os, re, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts")
fig, ax = plt.subplots(2, 5, figsize=(22, 9), height_ratios=[3, 1])
for n, c in enumerate(["quebec", "montreal", "charlevoix", "tremblant", "whistler"]):
    src = open(os.path.join(D, "course_%s.gd" % c)).read()
    sec = src[src.index("const SECTIONS"):]
    sec = [[float(v) for v in m.split(",")] for m in re.findall(r"^\t\[([-\d., ]+)\],", sec[:sec.index("\n]")], re.M)]
    x = z = y = a = 0.0
    P = []
    for l, deg, gr, w, dr in sec:
        for i in range(int(l)):
            P.append((x, z, y, w)); x -= math.sin(a); z -= math.cos(a); y -= gr; a += math.radians(deg) / l
    near = (999, 0, 0)
    for i in range(0, len(P), 6):
        for j in range(i + 150, len(P), 6):
            q = math.hypot(P[i][0] - P[j][0], P[i][1] - P[j][1]) - P[i][3] - P[j][3]
            if q < near[0]: near = (q, i, j)
    print("%-11s %d m, dénivelé %d m, passage le plus proche : %d m entre s=%d et s=%d" % (c, len(P), -y, near[0], near[1], near[2]))
    A = ax[0][n]
    A.scatter([p[0] for p in P], [p[1] for p in P], c=range(len(P)), s=[p[3] ** 1.5 / 3 for p in P], cmap="viridis")
    for i in range(0, len(P), 200): A.text(P[i][0], P[i][1], str(i), fontsize=8)
    A.set_aspect("equal"); A.invert_yaxis(); A.set_title(c.capitalize())
    ax[1][n].plot([p[2] for p in P]); ax[1][n].set_xlabel("m"); ax[1][n].set_ylim(-1010, 10)
plt.tight_layout(); plt.savefig(sys.argv[1] if len(sys.argv) > 1 else "/tmp/plan.png", dpi=70)
