#!/bin/sh
# Anuncio vertical de 15 s del arnés de pana: sh build.sh  →  arnes-15s.mp4 y poster.jpg
set -e
LIB=${LIB:-/root/lemo-opuscar}
HERE=$(cd "$(dirname "$0")" && pwd)
export LIB
[ -f "$LIB/core/render/video.mjs" ] || { echo "define LIB con la carpeta de la biblioteca Lemo-Opuscar"; exit 1; }
O=$HERE/out; mkdir -p "$O"

# 1. Tomas limpias de los videos de Gemini, en cámara lenta (out/tomas/*.mp4, 1080×926)
sh "$HERE/tools/tomas.sh"
# 2. Etiquetas transparentes de los planos 1 y 2
node "$HERE/tools/etiquetas.cjs"
# 3. Pantalla final dibujada en código (5.4 s; los primeros 0.4 s son el fundido)
cd "$LIB"
node core/render/events.mjs "$HERE"
node core/render/video.mjs "$HERE" --fps 24 --size 1080x1920 --out "$O/cierre.mp4"

# 4. Planos 1 y 2 en vertical: fondo pastel con etiquetas (dibujado en index.html) y el video en la ventana central
T=$O/tomas; N="fps=24,settb=AVTB,format=yuv420p"
ffmpeg -v error -y -i "$T/1a_perro.mp4" -i "$T/1b_perro_gato.mp4" -i "$T/2a_gato.mp4" -i "$T/2b_juntos.mp4" \
  -loop 1 -t 5.333 -i "$O/etiqueta_perro.png" -loop 1 -t 5.167 -i "$O/etiqueta_gato.png" -filter_complex "
  [0:v][1:v]concat=n=2:v=1,$N[s1]; [2:v][3:v]concat=n=2:v=1,$N[s2];
  [s1][s2]xfade=transition=smoothleft:duration=0.5:offset=4.833,$N[ventana];
  [4:v]$N[f1]; [5:v]$N[f2]; [f1][f2]xfade=transition=fade:duration=0.5:offset=4.833,$N[fondo];
  [fondo][ventana]overlay=0:497,$N[out]" \
  -map "[out]" -t 10 -c:v libx264 -crf 16 -preset medium "$O/planos.mp4"

# 5. Fundido al cierre en 9.6 s → 15 s de imagen
ffmpeg -v error -y -i "$O/planos.mp4" -i "$O/cierre.mp4" -filter_complex \
  "[0:v]$N[a];[1:v]$N[b];[a][b]xfade=transition=fade:duration=0.4:offset=9.6,$N[v]" \
  -map "[v]" -t 15 -c:v libx264 -crf 16 -preset medium "$O/video.mp4"

# 6. Sonido y masterizado (−14 LUFS). Con ffmpeg 7+ el de la biblioteca; si no, loudnorm en dos pasadas.
"$LIB/.venv/bin/python" "$HERE/mix.py"
FFV=$(ffmpeg -version | sed -n '1s/^ffmpeg version n\{0,1\}\([0-9][0-9]*\)\..*/\1/p')
if [ -n "$FFV" ] && [ "$FFV" -ge 7 ]; then
  sh core/render/mux.sh "$O/video.mp4" "$O/mix.wav" "$HERE/arnes-15s.mp4" 24 0
else
  echo "ffmpeg $FFV < 7: masterizado propio (sin mux.sh)"
  M=$(ffmpeg -hide_banner -nostats -i "$O/mix.wav" -af loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json -f null - 2>&1 | sed -n '/^{/,/^}/p')
  v() { echo "$M" | sed -n "s/.*\"$1\" : \"\([^\"]*\)\".*/\1/p"; }
  LN="loudnorm=I=-14:TP=-1.5:LRA=11:measured_I=$(v input_i):measured_TP=$(v input_tp):measured_LRA=$(v input_lra):measured_thresh=$(v input_thresh):offset=$(v target_offset):linear=true"
  ffmpeg -y -hide_banner -loglevel error -i "$O/video.mp4" -i "$O/mix.wav" -map 0:v -map 1:a -c:v copy \
    -af "$LN,aresample=192000,alimiter=limit=0.7:level=false,aresample=48000,apad" -c:a aac -b:a 192k -t 15 \
    -movflags +faststart "$HERE/arnes-15s.mp4"
fi
ffmpeg -y -hide_banner -loglevel error -ss 12 -i "$HERE/arnes-15s.mp4" -frames:v 1 -q:v 2 "$HERE/poster.jpg"
echo "listo: $HERE/arnes-15s.mp4"
