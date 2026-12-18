#!/bin/sh
# Corta los tramos limpios de los videos de Gemini (sin texto pegado ni manos), en cámara lenta 0.6× con
# interpolación de movimiento, recortados a 840×720 y escalados a la ventana de 1080×926.
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
M=$HERE/material; O=$HERE/out/tomas; mkdir -p "$O"
toma() {   # nombre video inicio fin x_del_recorte
  ffmpeg -v error -y -ss "$3" -to "$4" -i "$M/$2" -an \
    -vf "setpts=(PTS-STARTPTS)/0.6,minterpolate=fps=24:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1,crop=840:720:$5:0,scale=1080:926:flags=lanczos,format=yuv420p" \
    -c:v libx264 -crf 14 -preset medium "$O/$1.mp4"
  echo "$1 $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$O/$1.mp4") s"
}
toma 1a_perro      video1.mp4 3.00 4.70 220   # perro azul solo, de lado
toma 1b_perro_gato video1.mp4 4.75 6.35 140   # perro de espaldas (tres cuartos trasero), con el gato
toma 2a_gato       video2.mp4 4.50 6.00 300   # gato rosa solo, olfateando flores
toma 2b_juntos     video2.mp4 6.00 7.75 220   # gato rosa con el perro
