#!/bin/sh
# Versión vertical (1080×1920, 12 s) del video de Gemini «arnez_mascotas.mp4»: sh vertical.sh
# 0–7 s: el parque (con su título) en una ventana de 1080×694 sobre fondo pastel con etiquetas.
# 7–12 s: la pantalla final vertical de index.html (mismos textos de tallas).
# Audio: el del video original sin repetir nada ni ecos; de 10 a 12 s, silencio.
set -e
LIB=${LIB:-/root/lemo-opuscar}
HERE=$(cd "$(dirname "$0")" && pwd)
O=$HERE/out; mkdir -p "$O"
SRC=$HERE/material/arnez_mascotas.mp4
N="fps=24,settb=AVTB,format=yuv420p"

node "$HERE/tools/etiquetas.cjs" 613 694 _v
"$LIB/.venv/bin/python" -I "$HERE/tools/cola.py" "$SRC" "$O/audio_v.wav"
[ -f "$O/cierre.mp4" ] || (cd "$LIB" && node core/render/events.mjs "$HERE" && \
  node core/render/video.mjs "$HERE" --fps 24 --size 1080x1920 --out "$O/cierre.mp4")

# recorte 1120×720 desde la izquierda: conserva entero el título «Paseos con mucho estilo» de la esquina
ffmpeg -v error -y -i "$SRC" -loop 1 -t 4.25 -i "$O/etiqueta_perro_v.png" -loop 1 -t 3.0 -i "$O/etiqueta_gato_v.png" \
  -i "$O/cierre.mp4" -i "$O/audio_v.wav" -filter_complex "
  [0:v]trim=0:7,setpts=PTS-STARTPTS,crop=1120:720:0:0,scale=1080:694:flags=lanczos,$N[parque];
  [1:v]$N[f1]; [2:v]$N[f2]; [f1][f2]xfade=transition=fade:duration=0.5:offset=3.75,$N[fondo];
  [fondo][parque]overlay=0:613,$N[p];
  [3:v]trim=0:5.3,setpts=PTS-STARTPTS,$N[c];
  [p][c]xfade=transition=fade:duration=0.3:offset=6.7,$N[v]" \
  -map "[v]" -map 4:a -t 12 -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 192k -movflags +faststart \
  "$HERE/arnes-vertical.mp4"
ffmpeg -y -v error -ss 9.5 -i "$HERE/arnes-vertical.mp4" -frames:v 1 -q:v 2 "$HERE/poster-vertical.jpg"
echo "listo: $HERE/arnes-vertical.mp4"
