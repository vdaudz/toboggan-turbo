#!/bin/sh
# Équilibre seul : 4 processus en parallèle, moyenne sur 4 x N courses.
cd "$(dirname "$0")/.." && D=$(mktemp -d)
timeout 25 godot --headless --import 2>&1 | grep -A1 "SCRIPT ERROR" && exit 1
for k in 0 1 2 3; do timeout 100 godot --headless -- --sim=${1:-8} --seed0=$((k*100)) > $D/s$k 2>&1 & done
wait
grep -h -A2 "SCRIPT" $D/s0 | head
cat $D/s* | grep -E "pointe" | sed 's/  */ /g' | awk -F'[|]' '{n=$1; sub(/ pointe.*/,"",n); match($1,/pointe [0-9]+/); p[n]+=substr($1,RSTART+7); split($2,a," "); d[n]+=a[4]; split($3,b," "); v[n]+=b[2]; split($4,c," "); q[n]+=c[2]; k[n]++} END {for(i in p) printf "%-18s pointe %d km/h | 0-50 m %.2f s | virages %.2f s | plongeons %.2f s\n", i, p[i]/k[i], d[i]/k[i], v[i]/k[i], q[i]/k[i]}' | sort
python3 -c "
import re,sys
A=[re.findall(r'[\d.]+',l) for f in sys.argv[1:] for l in open(f) if l.startswith('moyennes')]
A=[[float(x) for x in a] for a in A]
print('moyennes',[round(sum(a[i] for a in A)/len(A),2) for i in range(4)],'victoires',[int(sum(a[4+i] for a in A)) for i in range(4)],'(Trois-Skis, Soucoupe, Traîne, Skeleton)')" $D/s*
