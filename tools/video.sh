#!/bin/sh
# Vidéo de présentation : tourne chaque plan (4 à la fois, ~7 min sans carte graphique) puis monte le tout.
# Usage : tools/video.sh sortie.mp4 [dossier de travail] ; les plans déjà tournés sont repris.
O=$(realpath -m "${1:-build/video.mp4}"); D=$(realpath -m "${2:-$(mktemp -d)}")
cd "$(dirname "$0")/.." && mkdir -p "$D" "$(dirname "$O")"
cat > "$D/plan.sh" <<'P'
#!/bin/sh
# nom scène options...
D=$1; n=$2; r=$3; sc=$4; shift 4
[ -f "$D/$n.avi" ] && exit 0
timeout 600 xvfb-run -a -s "-screen 0 1280x720x24" godot --windowed --resolution $r --fixed-fps 30 --write-movie "$D/$n.tmp.avi" $sc "$@" > "$D/$n.log" 2>&1
grep -q "SCRIPT ERROR" "$D/$n.log" && echo "erreur : $n" && exit 1
mv "$D/$n.tmp.avi" "$D/$n.avi" && echo "tourné : $n"
P
C=res://tools/clip.tscn
{
  echo "course 1280x720 --quit-after 200 -- --auto=4 --kinds=4,5,7,8"
  for k in 4 5 6 7 8; do
    echo "f$k 1280x720 $C -- --mode=trick --kind=$k"
    echo "d$k 1280x720 $C -- --mode=start --kind=$k"
  done
  for k in 0 1 2 3; do echo "d$k 640x360 $C -- --mode=start --kind=$k"; done
  echo "choix 1280x720 $C -- --mode=select --page=select"
} | xargs -P 4 -L 1 sh "$D/plan.sh" "$D"
python3 tools/video.py "$D" "$O"
