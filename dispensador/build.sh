#!/bin/sh
# Alarga a 15 s el video de Gemini del dispensador de bolsas (material/gemini_dispensador.mp4, 10 s, 720×1280): sh build.sh
# 0–10 s: el video tal cual (escalado a 1080×1920). 10–15 s: su último cuadro, con todos los textos,
# con un acercamiento lento. Audio: el original sin repetir nada y, después, la reverberación del último acorde.
set -e
HERE=$(cd "$(dirname "$0")" && pwd); O=$HERE/out; mkdir -p "$O"
SRC=$HERE/material/gemini_dispensador.mp4
/root/lemo-opuscar/.venv/bin/python -I "$HERE/tools/cola.py" "$SRC" "$O/audio.wav"
ffmpeg -v error -y -ss 9.95 -i "$SRC" -frames:v 1 -update 1 "$O/ultimo.png"
ffmpeg -v error -y -i "$SRC" -loop 1 -t 5 -i "$O/ultimo.png" -i "$O/audio.wav" -filter_complex "
  [0:v]trim=0:10,setpts=PTS-STARTPTS,scale=1080:1920:flags=lanczos,fps=24,format=yuv420p,setsar=1[a];
  [1:v]scale=4320:7680:flags=lanczos,zoompan=z='1+0.05*on/120':x='iw/2-iw/zoom/2':y='ih/2-ih/zoom/2':d=1:s=1080x1920:fps=24,format=yuv420p,setsar=1[b];
  [a][b]concat=n=2:v=1:a=0[v]" -map "[v]" -map 2:a -t 15 \
  -c:v libx264 -crf 16 -preset medium -c:a aac -b:a 192k -movflags +faststart "$HERE/dispensador-15s.mp4"
echo "listo: $HERE/dispensador-15s.mp4"
