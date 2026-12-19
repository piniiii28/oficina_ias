# Audio de 15 s para dispensador-15s.mp4 sin repetir nada: el audio de Gemini entero (10 s) y después
# la reverberación de su último acorde, que se apaga sola hasta los 15 s.
# uso: python cola.py entrada.mp4 salida.wav
import subprocess, sys, numpy as np
SR = 48000
raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', sys.argv[1], '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'],
                     capture_output=True, check=True).stdout
x = np.frombuffer(raw, np.float32).reshape(-1, 2).copy()
n = len(x); T = 15 * SR
rng = np.random.default_rng(7)
L = int(5.5 * SR); tt = np.arange(L) / SR
ir = rng.standard_normal((L, 2)) * np.exp(-6.9 * tt / 7.0)[:, None]       # sala grande, 7 s (RT60): se oye hasta el final
ir[:int(.01 * SR)] *= np.linspace(0, 1, int(.01 * SR))[:, None]
seg = x[n - int(.6 * SR):]                                                 # los últimos 0.6 s (el acorde final)
wet = np.stack([np.convolve(seg[:, c], ir[:, c]) for c in range(2)], 1)
y = np.zeros((T, 2), np.float32); y[:n] = x
a = n - int(.6 * SR); w = wet[:T - a]
rms = lambda s: np.sqrt((s ** 2).mean()) + 1e-9
w *= rms(x[n - int(.3 * SR):]) / rms(w[int(.6 * SR):int(.9 * SR)]) * .9   # nivel continuo en el empalme
t = (np.arange(len(w)) + a) / SR
ramp = np.clip((t - (n / SR - .25)) / .25, 0, 1)                           # entra la cola mientras sale el seco
y[a:a + len(w)] += (w * ramp[:, None]).astype(np.float32)
y[n - int(.25 * SR):n] *= np.linspace(1, 0, int(.25 * SR))[:, None]   # el seco sale en 0.25 s
tt = np.arange(T) / SR
y *= np.clip((15.0 - tt) / 1.5, 0, 1)[:, None]
y /= max(1.0, np.abs(y).max() / .89)
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', sys.argv[2]],
               input=y.astype(np.float32).tobytes(), check=True)
