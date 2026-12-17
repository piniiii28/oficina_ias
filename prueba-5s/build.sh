#!/bin/sh
# Construye prueba-5s.mp4 de principio a fin: sh build.sh
set -e
LIB=${LIB:-/root/lemo-opuscar}
HERE=$(cd "$(dirname "$0")" && pwd)
export LIB
[ -f "$LIB/core/render/video.mjs" ] || { echo "define LIB con la carpeta de la biblioteca"; exit 1; }
cd "$LIB"
node core/render/events.mjs "$HERE"
node core/render/video.mjs "$HERE" --fps 24 --workers 3 --out "$HERE/out/video.mp4"
"$LIB/.venv/bin/python" "$HERE/mix.py"

# Masterizado. Con ffmpeg 7+ se usa el de la biblioteca; si no, una versión mínima (loudnorm en dos pasadas a −14 LUFS).
FFV=$(ffmpeg -version | sed -n '1s/^ffmpeg version n\{0,1\}\([0-9][0-9]*\)\..*/\1/p')
if [ -n "$FFV" ] && [ "$FFV" -ge 7 ]; then
  sh core/render/mux.sh "$HERE/out/video.mp4" "$HERE/out/mix.wav" "$HERE/prueba-5s.mp4" 24 0
else
  echo "ffmpeg $FFV < 7: masterizado propio (sin mux.sh)"
  M=$(ffmpeg -hide_banner -nostats -i "$HERE/out/mix.wav" -af loudnorm=I=-14:TP=-1.5:LRA=11:print_format=json -f null - 2>&1 | sed -n '/^{/,/^}/p')
  v() { echo "$M" | sed -n "s/.*\"$1\" : \"\([^\"]*\)\".*/\1/p"; }
  LN="loudnorm=I=-14:TP=-1.5:LRA=11:measured_I=$(v input_i):measured_TP=$(v input_tp):measured_LRA=$(v input_lra):measured_thresh=$(v input_thresh):offset=$(v target_offset):linear=true"
  ffmpeg -y -hide_banner -loglevel error -i "$HERE/out/video.mp4" -i "$HERE/out/mix.wav" \
    -map 0:v -map 1:a -c:v copy -af "$LN,aresample=192000,alimiter=limit=0.8:level=false,aresample=48000,apad" -c:a aac -b:a 192k -t 5 -movflags +faststart "$HERE/prueba-5s.mp4"
fi
ffmpeg -y -hide_banner -loglevel error -ss 3.5 -i "$HERE/prueba-5s.mp4" -frames:v 1 -q:v 2 "$HERE/poster.jpg"
echo "listo: $HERE/prueba-5s.mp4"
