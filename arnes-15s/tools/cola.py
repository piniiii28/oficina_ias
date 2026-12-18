# Audio de 12 s para arnes-vertical.mp4, sin repetir nada ni ecos (el audio trae la voz «mucho estilo»):
# el audio original entero (10 s) con un cierre suave, y silencio hasta los 12 s.
# uso: python cola.py entrada.mp4 salida.wav
import subprocess, sys, numpy as np
SR = 48000
raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', sys.argv[1], '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'],
                     capture_output=True, check=True).stdout
x = np.frombuffer(raw, np.float32).reshape(-1, 2).copy()
y = np.zeros((12 * SR, 2), np.float32); y[:len(x)] += x
t = np.arange(len(y)) / SR
y *= np.clip((10.0 - t) / 0.5, 0, 1)[:, None]          # cierre suave de 9.5 a 10 s; luego silencio
y /= max(1.0, np.abs(y).max() / .89)
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', sys.argv[2]],
               input=y.astype(np.float32).tobytes(), check=True)
