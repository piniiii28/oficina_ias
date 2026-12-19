#!/bin/sh
# Segundo video del dispensador (material/gemini_dispensador2.mp4, 10 s): sh build2.sh
# Arregla la pantalla final, donde Gemini escribió dos veces «Pequeño y práctico · 9 × 8 cm»: tapa la de
# abajo (sobre el pedestal) con el pedestal limpio del cuadro de 7.95 s, antes de que aparezca la frase.
# Luego alarga a 15 s como build.sh: último cuadro con acercamiento lento y la reverberación del último acorde.
set -e
HERE=$(cd "$(dirname "$0")" && pwd); O=$HERE/out; mkdir -p "$O"
SRC=$HERE/material/gemini_dispensador2.mp4
PY=/root/lemo-opuscar/.venv/bin/python
"$PY" -I "$HERE/tools/cola.py" "$SRC" "$O/audio2.wav"
ffmpeg -v error -y -ss 7.95 -i "$SRC" -frames:v 1 -update 1 "$O/limpio2.png"
"$PY" -I - "$O" <<'PYEOF'
import sys
from PIL import Image, ImageDraw, ImageFilter
O = sys.argv[1]; x0, y0, x1, y1 = 52, 976, 660, 1094          # zona de la frase repetida (720×1280)
p = Image.open(f'{O}/limpio2.png').convert('RGB').crop((x0, y0, x1, y1)).convert('RGBA'); w, h = p.size
m = Image.new('L', (w, h), 0); ImageDraw.Draw(m).rounded_rectangle((8, 8, w - 8, h - 8), 20, fill=255)
p.putalpha(m.filter(ImageFilter.GaussianBlur(4))); p.save(f'{O}/parche2.png')
PYEOF
ffmpeg -v error -y -ss 9.95 -i "$SRC" -frames:v 1 -update 1 "$O/ultimo2.png"
ffmpeg -v error -y -i "$SRC" -loop 1 -t 5 -i "$O/ultimo2.png" -i "$O/audio2.wav" -i "$O/parche2.png" -filter_complex "
  [3:v]split[p1][p2];
  [0:v]trim=0:10,setpts=PTS-STARTPTS[s];[s][p1]overlay=52:976:enable='gte(t,8.0)'[sa];
  [sa]scale=1080:1920:flags=lanczos,fps=24,format=yuv420p,setsar=1[a];
  [1:v][p2]overlay=52:976[ub];
  [ub]scale=4320:7680:flags=lanczos,zoompan=z='1+0.05*on/120':x='iw/2-iw/zoom/2':y='ih/2-ih/zoom/2':d=1:s=1080x1920:fps=24,format=yuv420p,setsar=1[b];
  [a][b]concat=n=2:v=1:a=0[v]" -map "[v]" -map 2:a -t 15 \
  -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 192k -movflags +faststart "$HERE/dispensador2-15s.mp4"
echo "listo: $HERE/dispensador2-15s.mp4"
